import StoreKit
import StoreKitTest
import XCTest

final class StoreKitConfigurationTests: XCTestCase {
    @MainActor
    func testConfiguredProductsLoadAndLifetimePurchaseGrantsEntitlement() async throws {
        let configURL = try XCTUnwrap(
            Bundle(for: Self.self).urls(forResourcesWithExtension: "storekit", subdirectory: nil)?.first
        )
        let config = try JSONDecoder().decode(Configuration.self, from: Data(contentsOf: configURL))
        let bundleID = try XCTUnwrap(Bundle.main.bundleIdentifier)
        let lifetimeID = "\(bundleID).pro.lifetime"
        let purchaseIDs = Set(config.products.map(\.productID))
        let subscriptionIDs = Set(config.subscriptionGroups.flatMap(\.subscriptions).map(\.productID))
        let expectedIDs = purchaseIDs.union(subscriptionIDs)
        XCTAssertTrue(purchaseIDs.contains(lifetimeID))
        XCTAssertTrue(expectedIDs.allSatisfy { $0.hasPrefix("\(bundleID).") })

        let session = try SKTestSession(contentsOf: configURL)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        defer {
            session.clearTransactions()
            session.resetToDefaultState()
        }

        let products = try await Product.products(for: expectedIDs)
        XCTAssertEqual(Set(products.map(\.id)), expectedIDs)
        XCTAssertEqual(Set(products.filter { $0.type == .nonConsumable }.map(\.id)), purchaseIDs)
        XCTAssertEqual(Set(products.filter { $0.type == .autoRenewable }.map(\.id)), subscriptionIDs)

        let purchase = try await session.buyProduct(identifier: lifetimeID)
        XCTAssertEqual(purchase.productID, lifetimeID)
        XCTAssertEqual(purchase.environment, .xcode)

        // The simulator may publish the entitlement after the test purchase returns.
        for _ in 0..<30 {
            if case .verified(let entitlement) = await Transaction.currentEntitlement(for: lifetimeID),
               entitlement.id == purchase.id {
                await entitlement.finish()
                return
            }
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTFail("Expected the purchased lifetime entitlement to be available.")
    }

    private struct Configuration: Decodable {
        let products: [ProductEntry]
        let subscriptionGroups: [SubscriptionGroup]

        struct ProductEntry: Decodable {
            let productID: String
        }

        struct SubscriptionGroup: Decodable {
            let subscriptions: [ProductEntry]
        }
    }
}
