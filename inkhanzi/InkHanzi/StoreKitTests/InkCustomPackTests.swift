import EduStore
@testable import InkHanzi
import InkHanziCore
import StoreKitTest
import XCTest

final class InkCustomPackTests: XCTestCase {
    @MainActor
    func testNamePackUnlocksOnlyNamePracticeAndPersistsOffline() async throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "InkHanzi", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        defer {
            session.clearTransactions()
            session.resetToDefaultState()
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let cache = folder.appending(path: "entitlements.json")
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = EntitlementManager(catalog: InkProducts.catalog, cacheURL: cache)
        XCTAssertFalse(InkProducts.allowsNames(store.snapshot))
        _ = try await session.buyProduct(identifier: InkProducts.customNameID)
        for _ in 0..<30 {
            try await store.refresh()
            if InkProducts.allowsNames(store.snapshot) { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTAssertEqual(store.snapshot.activeProductIDs, [InkProducts.customNameID])
        XCTAssertFalse(store.snapshot.isPro)
        let offline = EntitlementManager(catalog: InkProducts.catalog, cacheURL: cache)
        XCTAssertTrue(InkProducts.allowsNames(offline.snapshot))
        XCTAssertTrue(InkProducts.allowsNames(.init(isPro: true)))
    }
}

final class InkCurriculumPackTests: XCTestCase {
    @MainActor
    func testPurchasedHSKPackUnlocksItsCurriculumAndKeepsOtherPacksLocked() async throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "InkHanzi", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        defer {
            session.clearTransactions()
            session.resetToDefaultState()
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let cache = folder.appending(path: "entitlements.json")
        let store = EntitlementManager(catalog: InkProducts.catalog, cacheURL: cache)
        let pack = InkCurriculumSeries.hsk
        XCTAssertTrue(InkProducts.catalog.contains { $0.id == pack.productID && $0.kind == .nonConsumablePack })
        XCTAssertFalse(pack.isUnlocked(by: store.snapshot))
        _ = try await session.buyProduct(identifier: pack.productID)
        for _ in 0..<30 {
            try await store.refresh()
            if pack.isUnlocked(by: store.snapshot) { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTAssertEqual(store.snapshot.activeProductIDs, [pack.productID])
        XCTAssertFalse(InkProducts.allowsNames(store.snapshot))
        XCTAssertFalse(InkCurriculumSeries.primary.isUnlocked(by: store.snapshot))
        XCTAssertNotEqual(InkCurriculum.hsk.characters.count, InkCurriculum.hsk.trialCharacters.count)

        let offline = EntitlementManager(catalog: InkProducts.catalog, cacheURL: cache)
        XCTAssertTrue(pack.isUnlocked(by: offline.snapshot))
        XCTAssertTrue(InkProducts.allowsArchivePractice("吧", access: offline.snapshot))
        XCTAssertFalse(offline.snapshot.isPro)
        XCTAssertTrue(pack.isUnlocked(by: .init(isPro: true)))
    }
}
