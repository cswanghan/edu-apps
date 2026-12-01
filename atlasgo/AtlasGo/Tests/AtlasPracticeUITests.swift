import XCTest

final class AtlasPracticeUITests: XCTestCase {
    @MainActor
    func testFlagChoiceAndNativeProvinceRoundCanBeOpened() {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let modes = app.buttons["Practice modes"]
        XCTAssertTrue(modes.waitForExistence(timeout: 10))
        modes.tap()
        let flags = app.buttons["atlas.mode.flags"]
        XCTAssertTrue(flags.waitForExistence(timeout: 5))
        flags.tap()

        let choices = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "atlas.flag.choice."))
        XCTAssertTrue(choices.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(choices.count, 4)
        choices.firstMatch.tap()
        let next = app.buttons["Next question"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.tap()
        XCTAssertTrue(app.staticTexts["Question 2 of 5"].exists)
        app.buttons["Done"].tap()

        modes.tap()
        let provinces = app.buttons["atlas.mode.chinaProvinces"]
        XCTAssertTrue(provinces.waitForExistence(timeout: 5))
        provinces.tap()
        XCTAssertTrue(app.staticTexts["Tap a numbered administrative center on the map."].waitForExistence(timeout: 5))
        let marker = app.buttons["atlas.answer.1"]
        XCTAssertTrue(marker.exists)
        marker.tap()
        let feedback = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", "Correct", "Try another marker"))
        XCTAssertTrue(feedback.firstMatch.waitForExistence(timeout: 5))
    }
}

extension AtlasPracticeUITests {
    @MainActor
    func testUnitedStatesOfflineCountryMapGradesActualTapsAndContinues() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchEnvironment = ["ATLAS_TEST_STOREFRONT": "USA", "ATLAS_TEST_COUNTRY": "US"]
        app.launch()

        let mode = app.buttons["Practice modes"]
        XCTAssertTrue(mode.waitForExistence(timeout: 10))
        mode.tap()
        let world = app.buttons["atlas.mode.worldCountries"]
        XCTAssertTrue(world.waitForExistence(timeout: 5))
        world.tap()

        let prompt = app.staticTexts["Find United States of America"]
        let map = app.descendants(matching: .any).matching(identifier: "atlas.offline-map").firstMatch
        XCTAssertTrue(map.waitForExistence(timeout: 10))
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Find United States")).firstMatch
        XCTAssertTrue(prompt.exists || title.exists)
        let attribution = app.staticTexts["Natural Earth"]
        func tap(longitude: Double, latitude: Double) {
            let windowFrame = map.frame
            let width = windowFrame.width
            // Canvas exposes the whole window to accessibility. The question and attribution
            // bound the actual viewport, with the panel and attribution insets on either side.
            let top = (prompt.exists ? prompt : title).frame.maxY + 15
            let bottom = attribution.frame.maxY + 14
            let x = (longitude + 180) / 360 * width
            let y = (top + bottom) / 2 - windowFrame.minY + (12 - latitude) / 360 * width
            map.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
        }

        tap(longitude: -120, latitude: -10)
        XCTAssertTrue(app.staticTexts["No land at this point. Zoom in and tap again."].waitForExistence(timeout: 5))
        tap(longitude: -111, latitude: 55)
        let hint = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Try another country")).firstMatch
        let distance = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", " km")).firstMatch
        XCTAssertTrue(hint.waitForExistence(timeout: 6))
        XCTAssertTrue(distance.waitForExistence(timeout: 6))
        XCTAssertFalse(app.buttons["Next question"].exists)
        tap(longitude: -105, latitude: 39)
        let next = app.buttons["Next question"]
        XCTAssertTrue(next.waitForExistence(timeout: 6))
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "atlasgo-world-country-correct"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        next.tap()
        XCTAssertTrue(app.staticTexts["Question 2 of 12"].exists)
    }

    @MainActor
    func testMainlandChinaKeepsNativeMapWhenWorldBordersAreRequested() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchEnvironment = ["ATLAS_TEST_STOREFRONT": "CHN"]
        app.launch()

        let modes = app.buttons["Practice modes"]
        XCTAssertTrue(modes.waitForExistence(timeout: 10))
        modes.tap()
        let world = app.buttons["atlas.mode.worldCountries"]
        XCTAssertTrue(world.waitForExistence(timeout: 5))
        world.tap()

        let warning = app.alerts["Offline country map unavailable"]
        XCTAssertTrue(warning.waitForExistence(timeout: 5))
        warning.buttons["OK"].tap()
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "atlas.offline-map").firstMatch.exists)
        app.buttons["Reference"].tap()
        XCTAssertTrue(app.navigationBars["Geography reference"].waitForExistence(timeout: 5))
    }
}
