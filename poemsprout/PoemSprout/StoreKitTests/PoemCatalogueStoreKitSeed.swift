import StoreKit
import StoreKitTest
import XCTest

final class PoemCatalogueStoreKitSeed: XCTestCase {
    @MainActor
    func testPrepareLocalCatalogueForUITest() async throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "PoemSprout", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        let bundle = "com.hanwang.poemsprout.pro."
        let identifiers = Set([bundle + "monthly", bundle + "yearly", bundle + "lifetime"])
        let products = try await Product.products(for: identifiers)
        XCTAssertEqual(Set(products.map(\.id)), identifiers)
    }
}
