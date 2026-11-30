import Foundation

public enum StoreProductKind: String, Codable, Sendable {
    case lifetime
    case subscriptionMonthly
    case subscriptionYearly
    case nonConsumablePack
}

public struct StoreProductDescriptor: Hashable, Sendable {
    public let id: String
    public let kind: StoreProductKind
    public let grantsPro: Bool

    public init(id: String, kind: StoreProductKind, grantsPro: Bool) {
        self.id = id
        self.kind = kind
        self.grantsPro = grantsPro
    }
}

public struct StoreProductInfo: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let description: String
    public let displayPrice: String

    public init(id: String, name: String, description: String, displayPrice: String) {
        self.id = id
        self.name = name
        self.description = description
        self.displayPrice = displayPrice
    }
}

public struct StoreEntitlement: Codable, Equatable, Sendable {
    public let productID: String
    public let expiresAt: Date?
    public let isRevoked: Bool

    public init(productID: String, expiresAt: Date? = nil, isRevoked: Bool = false) {
        self.productID = productID
        self.expiresAt = expiresAt
        self.isRevoked = isRevoked
    }

    func isActive(at date: Date) -> Bool {
        !isRevoked && (expiresAt.map { $0 > date } ?? true)
    }
}

public struct EntitlementSnapshot: Codable, Equatable, Sendable {
    public let isPro: Bool
    public let activeProductIDs: Set<String>
    public let lastVerifiedAt: Date?

    public init(isPro: Bool = false, activeProductIDs: Set<String> = [], lastVerifiedAt: Date? = nil) {
        self.isPro = isPro
        self.activeProductIDs = activeProductIDs
        self.lastVerifiedAt = lastVerifiedAt
    }
}

public enum StorePurchaseResult: Equatable, Sendable {
    case purchased(StoreEntitlement)
    case pending
    case cancelled
}

public enum StoreError: Error, Equatable, Sendable {
    case unavailableProduct
    case verificationFailed
    case operationInProgress
    case unsupportedPurchase
}

public protocol StoreBackendProtocol: Sendable {
    func products(for identifiers: [String]) async throws -> [StoreProductInfo]
    func currentEntitlements() async throws -> [StoreEntitlement]
    func purchase(_ productID: String) async throws -> StorePurchaseResult
    func synchronize() async throws
    func updates() -> AsyncStream<StoreEntitlement>
}
