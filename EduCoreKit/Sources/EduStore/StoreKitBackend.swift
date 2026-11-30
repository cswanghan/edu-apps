import StoreKit

public struct StoreKitBackend: StoreBackendProtocol {
    public init() {}

    public func products(for identifiers: [String]) async throws -> [StoreProductInfo] {
        try await Product.products(for: identifiers).map {
            StoreProductInfo(id: $0.id, name: $0.displayName, description: $0.description, displayPrice: $0.displayPrice)
        }
    }

    public func currentEntitlements() async throws -> [StoreEntitlement] {
        var result: [StoreEntitlement] = []
        for await verification in Transaction.currentEntitlements {
            switch verification {
            case .verified(let transaction) where Self.hasEntitlement(transaction):
                result.append(await Self.entitlement(for: transaction))
            case .unverified(let transaction, _) where Self.hasEntitlement(transaction):
                throw StoreError.verificationFailed
            default:
                break
            }
        }
        return result
    }

    public func purchase(_ productID: String) async throws -> StorePurchaseResult {
        guard let product = try await Product.products(for: [productID]).first else {
            throw StoreError.unavailableProduct
        }
        guard product.type == .nonConsumable || product.type == .autoRenewable else {
            throw StoreError.unsupportedPurchase
        }
        switch try await product.purchase() {
        case .success(.verified(let transaction)):
            let entitlement = await Self.entitlement(for: transaction)
            await transaction.finish()
            return .purchased(entitlement)
        case .success(.unverified):
            throw StoreError.verificationFailed
        case .pending:
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            throw StoreError.unsupportedPurchase
        }
    }

    public func synchronize() async throws {
        try await AppStore.sync()
    }

    public func updates() -> AsyncStream<StoreEntitlement> {
        AsyncStream { continuation in
            let listener = Task {
                for await verification in Transaction.updates {
                    guard !Task.isCancelled else { break }
                    guard case .verified(let transaction) = verification,
                          Self.hasEntitlement(transaction)
                    else { continue }
                    continuation.yield(await Self.entitlement(for: transaction))
                    await transaction.finish()
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in listener.cancel() }
        }
    }

    private static func hasEntitlement(_ transaction: Transaction) -> Bool {
        transaction.productType == .nonConsumable || transaction.productType == .autoRenewable
    }

    private static func entitlement(for transaction: Transaction) async -> StoreEntitlement {
        var expiry = transaction.expirationDate
        if let expiration = expiry,
           expiration <= .now,
           let status = await transaction.subscriptionStatus,
           status.state == .inGracePeriod,
           case .verified(let renewal) = status.renewalInfo,
           let graceEnd = renewal.gracePeriodExpirationDate {
            expiry = max(expiration, graceEnd)
        }
        return StoreEntitlement(
            productID: transaction.productID,
            expiresAt: expiry,
            isRevoked: transaction.revocationDate != nil || transaction.isUpgraded
        )
    }
}
