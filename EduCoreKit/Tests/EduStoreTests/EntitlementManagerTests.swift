import Foundation
import Testing
@testable import EduStore

@MainActor
struct EntitlementManagerTests {
    private static let lifetime = "example.edu.pro.lifetime"
    private static let monthly = "example.edu.pro.monthly"
    private static let pack = "example.edu.pack"
    private static let referenceDate = Date(timeIntervalSince1970: 1_800_000_000)

    private let catalog = [
        StoreProductDescriptor(id: lifetime, kind: .lifetime, grantsPro: true),
        StoreProductDescriptor(id: monthly, kind: .subscriptionMonthly, grantsPro: true),
        StoreProductDescriptor(id: pack, kind: .nonConsumablePack, grantsPro: false)
    ]

    @Test func verifiesCatalogAndDoesNotUnlockPendingOrCancelledTransactions() async throws {
        let backend = TestStore()
        let manager = makeManager(backend)

        try await manager.loadProducts()
        #expect(manager.products.map(\.id) == catalog.map(\.id))
        #expect(manager.products.allSatisfy { $0.displayPrice == "$1.99" })

        await backend.setResult(.pending)
        #expect(try await manager.purchase(Self.lifetime) == .pending)
        #expect(!manager.snapshot.isPro)
        #expect(!manager.isBusy)

        await backend.setResult(.cancelled)
        #expect(try await manager.purchase(Self.lifetime) == .cancelled)
        #expect(manager.snapshot.activeProductIDs.isEmpty)
        await #expect(throws: StoreError.unavailableProduct) {
            try await manager.purchase("unavailable")
        }

        await backend.setResult(.purchased(StoreEntitlement(productID: Self.pack)))
        await #expect(throws: StoreError.verificationFailed) {
            try await manager.purchase(Self.lifetime)
        }
        #expect(!manager.isBusy)
        #expect(manager.lastVerifiedAt == nil)
    }

    @Test func purchaseIsCachedAndSurvivesAnOfflineRefresh() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let cache = directory.appending(path: "entitlements.json")
        defer { try? FileManager.default.removeItem(at: directory) }

        let backend = TestStore()
        let manager = makeManager(backend, cache: cache)
        await backend.setResult(.purchased(StoreEntitlement(productID: Self.lifetime)))
        _ = try await manager.purchase(Self.lifetime)

        let restarted = makeManager(backend, cache: cache)
        await backend.setFailure(true)
        await #expect(throws: StoreError.verificationFailed) {
            try await restarted.refresh()
        }
        #expect(restarted.snapshot.isPro)
        #expect(restarted.snapshot.activeProductIDs == [Self.lifetime])
        #expect(restarted.snapshot.lastVerifiedAt == Self.referenceDate)
    }

    @Test func restoringDropsRevokedExpiredAndUnknownProducts() async throws {
        let backend = TestStore()
        let manager = makeManager(backend)
        await backend.setEntitlements([
            StoreEntitlement(productID: Self.lifetime, isRevoked: true),
            StoreEntitlement(productID: Self.monthly, expiresAt: Self.referenceDate),
            StoreEntitlement(productID: Self.pack),
            StoreEntitlement(productID: "unrelated")
        ])
        try await manager.restorePurchases()
        #expect(await backend.synchronizations == 1)
        let snapshot = manager.snapshot
        #expect(snapshot.activeProductIDs == [Self.pack])
        #expect(!snapshot.isPro)
        #expect(!QuotaGate.allowsUse(usage: 10, freeLimit: 10, entitlement: snapshot))
        #expect(QuotaGate.allowsUse(usage: 9, freeLimit: 10, entitlement: snapshot))
        #expect(QuotaGate.allowsItem("paid", freeItems: ["free"], packProductID: Self.pack, entitlement: snapshot))
        #expect(!QuotaGate.allowsItem("paid", freeItems: ["free"], entitlement: snapshot))
        #expect(QuotaGate.allowsItem("free", freeItems: ["free"], entitlement: snapshot))
    }

    @Test func downloadedSubscriptionExpiresAcrossOfflineRestarts() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let cache = directory.appending(path: "entitlements.json")
        defer { try? FileManager.default.removeItem(at: directory) }

        let backend = TestStore()
        let expiry = Self.referenceDate.addingTimeInterval(60)
        await backend.setEntitlements([StoreEntitlement(productID: Self.monthly, expiresAt: expiry)])
        let initial = makeManager(backend, cache: cache)
        try await initial.refresh()
        #expect(initial.snapshot.isPro)
        let offline = EntitlementManager(catalog: catalog, backend: backend, cacheURL: cache, clock: { expiry })
        #expect(!offline.snapshot.isPro)
        #expect(offline.snapshot.activeProductIDs.isEmpty)
    }

    @Test func anEarlierRefreshCannotOverwriteAPurchase() async throws {
        let backend = TestStore()
        let manager = makeManager(backend)
        await backend.pauseReads()
        let refresh = Task { try await manager.refresh() }
        for await _ in backend.readStarted { break }

        await backend.setResult(.purchased(StoreEntitlement(productID: Self.lifetime)))
        _ = try await manager.purchase(Self.lifetime)
        await backend.resumeRead(with: [])
        try await refresh.value
        #expect(manager.snapshot.isPro)
    }

    @Test func liveRefundRemovesCachedAccess() async throws {
        let backend = TestStore()
        let manager = makeManager(backend)
        await backend.setEntitlements([StoreEntitlement(productID: Self.lifetime)])
        try await manager.refresh()
        let watcher = Task { await manager.watchTransactions() }
        backend.send(StoreEntitlement(productID: Self.lifetime, isRevoked: true))

        for _ in 0..<50 where manager.snapshot.isPro {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(!manager.snapshot.isPro)
        watcher.cancel()
        await watcher.value
    }

    private func makeManager(_ backend: TestStore, cache: URL? = nil) -> EntitlementManager {
        let date = Self.referenceDate
        return EntitlementManager(catalog: catalog, backend: backend, cacheURL: cache, clock: { date })
    }
}

private actor TestStore: StoreBackendProtocol {
    private let transactionStream = AsyncStream<StoreEntitlement>.makeStream()
    private let readSignals = AsyncStream<Void>.makeStream()
    private var entitlements: [StoreEntitlement] = []
    private var result = StorePurchaseResult.cancelled
    private var failing = false
    private var paused = false
    private var pendingRead: CheckedContinuation<[StoreEntitlement], Never>?
    private(set) var synchronizations = 0

    nonisolated var readStarted: AsyncStream<Void> { readSignals.stream }

    func products(for identifiers: [String]) -> [StoreProductInfo] {
        identifiers.reversed().map {
            StoreProductInfo(id: $0, name: $0, description: "", displayPrice: "$1.99")
        }
    }

    func currentEntitlements() async throws -> [StoreEntitlement] {
        if failing { throw StoreError.verificationFailed }
        if paused {
            return await withCheckedContinuation { continuation in
                pendingRead = continuation
                readSignals.continuation.yield(())
            }
        }
        return entitlements
    }

    func purchase(_ productID: String) -> StorePurchaseResult { result }

    func synchronize() { synchronizations += 1 }

    nonisolated func updates() -> AsyncStream<StoreEntitlement> { transactionStream.stream }

    nonisolated func send(_ entitlement: StoreEntitlement) { transactionStream.continuation.yield(entitlement) }

    func setResult(_ result: StorePurchaseResult) { self.result = result }

    func setEntitlements(_ entitlements: [StoreEntitlement]) { self.entitlements = entitlements }

    func setFailure(_ failing: Bool) { self.failing = failing }

    func pauseReads() { paused = true }

    func resumeRead(with entitlements: [StoreEntitlement]) {
        paused = false
        pendingRead?.resume(returning: entitlements)
        pendingRead = nil
    }
}
