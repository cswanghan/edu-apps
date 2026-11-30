import XCTest

final class ThoraxStudyUITests: XCTestCase {
    @MainActor
    func testProjectionDetailsAndReviewReveal() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        app.buttons["Find a structure"].tap()
        let search = app.textFields["anatomiaIndexSearch"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("TA2-1058")
        let result = app.staticTexts["Thoracic vertebrae"].firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        result.tap()
        XCTAssertTrue(app.buttons["Posterior"].isSelected)
        let details = app.buttons["anatomiaStructureDetails"]
        XCTAssertTrue(details.waitForExistence(timeout: 5))
        details.tap()
        XCTAssertTrue(app.staticTexts["Thoracic vertebrae"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        app.buttons["Right lateral"].tap()
        XCTAssertTrue(app.buttons["Right lateral"].isSelected)
        app.buttons["Anterior"].tap()
        details.tap()
        XCTAssertTrue(app.staticTexts["Sternum"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["Add to review"].tap()
        app.buttons["Done"].tap()

        app.buttons["Study and settings"].tap()
        app.buttons["Review"].tap()
        let reveal = app.buttons["Reveal name"]
        XCTAssertTrue(reveal.waitForExistence(timeout: 5))
        reveal.tap()
        XCTAssertTrue(app.staticTexts["Sternum"].firstMatch.exists)
        XCTAssertTrue(app.buttons["Good"].exists)
        app.buttons["Done"].tap()

        app.buttons["Study and settings"].tap()
        app.buttons["Structure quiz"].tap()
        app.buttons["Start quiz"].tap()
        XCTAssertTrue(app.staticTexts["Which structure is highlighted?"].waitForExistence(timeout: 5))
    }
}
