import EduStore
import StoreKitTest
import SwiftUI
import UIKit
import XCTest
@testable import Chrono

final class ChronoMembershipTests: XCTestCase {
    @MainActor
    func testMembershipDisplaysAvailablePricesAndUnlocksFromStoreKit() async throws {
        let config = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Chrono", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: config)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        defer {
            session.clearTransactions()
            session.resetToDefaultState()
        }

        let store = EntitlementManager(catalog: ChronoMembershipView.catalog, cacheURL: nil)
        try await store.loadProducts()
        XCTAssertEqual(store.products.map(\.id), ChronoMembershipView.catalog.map(\.id))
        XCTAssertTrue(store.products.allSatisfy { !$0.displayPrice.isEmpty })
        XCTAssertFalse(store.snapshot.isPro)

        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let mainWindow = scene.keyWindow
        let host = UIHostingController(rootView: NavigationStack {
            ChronoMembershipView(store: store)
        }
        .tint(ChronoPalette.bronze)
        .environment(\.locale, Locale(identifier: "en_US"))
        .preferredColorScheme(.dark))
        let window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.makeKeyAndVisible()
        defer {
            window.isHidden = true
            mainWindow?.makeKey()
        }
        try await Task.sleep(for: .milliseconds(600))
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let attachment = XCTAttachment(image: image)
        attachment.name = "Chrono-pro-storekit-prices"
        attachment.lifetime = .keepAlways
        add(attachment)

        let lifetime = "com.hanwang.chrono.pro.lifetime"
        let result = try await store.purchase(lifetime)
        guard case .purchased(let entitlement) = result else {
            XCTFail("The local StoreKit purchase did not grant lifetime access.")
            return
        }
        XCTAssertEqual(entitlement.productID, lifetime)
        XCTAssertTrue(store.snapshot.isPro)
        try await store.restorePurchases()
        XCTAssertTrue(store.snapshot.isPro)
    }
}
