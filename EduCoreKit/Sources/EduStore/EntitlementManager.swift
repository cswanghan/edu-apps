import Foundation
import Observation

@MainActor
@Observable
public final class EntitlementManager {
    public private(set) var products: [StoreProductInfo] = []
    public private(set) var isBusy = false
    public private(set) var lastVerifiedAt: Date?

    private let catalog: [StoreProductDescriptor]
    private let allowedIDs: Set<String>
    private let backend: any StoreBackendProtocol
    private let cacheURL: URL?
    private let clock: @Sendable () -> Date
    private var records: [StoreEntitlement]
    private var revision = 0
    private var isWatching = false

    public init(
        catalog: [StoreProductDescriptor],
        backend: any StoreBackendProtocol = StoreKitBackend(),
        cacheURL: URL? = URL.applicationSupportDirectory
            .appending(path: "EduStore", directoryHint: .isDirectory)
            .appending(path: "entitlements-v1.json", directoryHint: .notDirectory),
        clock: @escaping @Sendable () -> Date = Date.init
    ) {
        self.catalog = catalog
        let allowedIDs = Set(catalog.map(\.id))
        self.allowedIDs = allowedIDs
        self.backend = backend
        self.cacheURL = cacheURL
        self.clock = clock
        let cache = cacheURL.flatMap(Self.readCache)
        self.records = cache?.records.filter { allowedIDs.contains($0.productID) } ?? []
        self.lastVerifiedAt = cache?.verifiedAt
    }

    public var snapshot: EntitlementSnapshot {
        let now = clock()
        let activeIDs = Set(records.filter { $0.isActive(at: now) }.map(\.productID))
        return EntitlementSnapshot(
            isPro: catalog.contains { $0.grantsPro && activeIDs.contains($0.id) },
            activeProductIDs: activeIDs,
            lastVerifiedAt: lastVerifiedAt
        )
    }

    public func loadProducts() async throws {
        let loaded = try await backend.products(for: catalog.map(\.id))
        products = catalog.compactMap { descriptor in loaded.first { $0.id == descriptor.id } }
    }

    public func refresh() async throws {
        revision += 1
        let startedAt = revision
        let verified = try await backend.currentEntitlements()
        // A transaction delivered during the query carries more recent information.
        guard revision == startedAt else { return }
        replaceRecords(with: verified)
    }

    @discardableResult
    public func purchase(_ productID: String) async throws -> StorePurchaseResult {
        guard allowedIDs.contains(productID) else { throw StoreError.unavailableProduct }
        guard !isBusy else { throw StoreError.operationInProgress }
        isBusy = true
        defer { isBusy = false }

        let result = try await backend.purchase(productID)
        if case .purchased(let entitlement) = result {
            guard entitlement.productID == productID else { throw StoreError.verificationFailed }
            apply(entitlement)
        }
        return result
    }

    public func restorePurchases() async throws {
        guard !isBusy else { throw StoreError.operationInProgress }
        isBusy = true
        defer { isBusy = false }
        try await backend.synchronize()
        try await refresh()
    }

    public func watchTransactions() async {
        guard !isWatching else { return }
        isWatching = true
        defer { isWatching = false }
        let updates = backend.updates()
        for await entitlement in updates {
            guard !Task.isCancelled else { break }
            guard allowedIDs.contains(entitlement.productID) else { continue }
            apply(entitlement)
        }
    }

    private func apply(_ entitlement: StoreEntitlement) {
        let remaining = records.filter { $0.productID != entitlement.productID }
        replaceRecords(with: remaining + [entitlement])
    }

    private func replaceRecords(with verified: [StoreEntitlement]) {
        let now = clock()
        revision += 1
        records = verified.filter { allowedIDs.contains($0.productID) && $0.isActive(at: now) }
        lastVerifiedAt = now
        guard let cacheURL else { return }

        let cache = Cache(verifiedAt: now, records: records)
        do {
            try FileManager.default.createDirectory(at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(cache).write(to: cacheURL, options: .atomic)
        } catch {
            // A cache write failure does not revoke the entitlement for this session.
        }
    }

    private struct Cache: Codable {
        let verifiedAt: Date
        let records: [StoreEntitlement]
    }

    private static func readCache(at url: URL) -> Cache? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Cache.self, from: data)
    }
}
