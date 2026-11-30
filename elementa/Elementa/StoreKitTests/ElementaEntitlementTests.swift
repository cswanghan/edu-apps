import EduStore
import StoreKitTest
import XCTest

final class ElementaEntitlementTests: XCTestCase {
    @MainActor
    func testProductionBackendLoadsPurchaseCachesAndRevokesAccess() async throws {
        let id = "com.hanwang.elementa.pro.lifetime"
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Elementa", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        defer {
            session.clearTransactions()
            session.resetToDefaultState()
        }

        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let cache = folder.appending(path: "entitlements.json")
        let catalog: [StoreProductDescriptor] = [.init(id: id, kind: .lifetime, grantsPro: true)]
        let store = EntitlementManager(catalog: catalog, cacheURL: cache)
        try await store.loadProducts()
        XCTAssertEqual(store.products.map(\.id), [id])
        XCTAssertFalse(store.snapshot.isPro)

        let purchase = try await session.buyProduct(identifier: id)
        XCTAssertEqual(purchase.environment, .xcode)
        try await waitForAccess(true, store: store)
        XCTAssertEqual(store.snapshot.activeProductIDs, [id])
        XCTAssertTrue(EntitlementManager(catalog: catalog, cacheURL: cache).snapshot.isPro)

        try session.refundTransaction(identifier: UInt(purchase.id))
        try await waitForAccess(false, store: store)
        XCTAssertFalse(EntitlementManager(catalog: catalog, cacheURL: cache).snapshot.isPro)
    }

    @MainActor
    private func waitForAccess(_ expected: Bool, store: EntitlementManager) async throws {
        for _ in 0..<30 {
            try await store.refresh()
            if store.snapshot.isPro == expected { return }
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTFail("StoreKit did not publish the expected entitlement state.")
    }
}
