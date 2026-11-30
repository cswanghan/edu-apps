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
