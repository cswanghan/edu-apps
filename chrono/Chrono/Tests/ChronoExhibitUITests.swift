import XCTest

final class ChronoExhibitUITests: XCTestCase {
    @MainActor
    func testIndexedSearchOpensSourcedCausalConnection() {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let search = app.buttons["Search events"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["chrono.read-event"].exists)
        search.tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Q1134342")

        let bull = app.staticTexts["Inter caetera issued"]
        XCTAssertTrue(bull.waitForExistence(timeout: 5))
        bull.tap()
        let treaty = app.buttons["Treaty of Tordesillas"]
        XCTAssertTrue(treaty.waitForExistence(timeout: 5))
        if !treaty.isHittable { app.swipeUp() }
        treaty.tap()
        XCTAssertTrue(app.staticTexts["1494 · Tordesillas"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testOrderingQuizChecksSequenceAndAdvances() {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let quiz = app.buttons["Exhibit quiz"]
        XCTAssertTrue(quiz.waitForExistence(timeout: 10))
        quiz.tap()
        let check = app.buttons["Check answer"]
        XCTAssertTrue(check.waitForExistence(timeout: 5))
        XCTAssertFalse(check.isEnabled)
        app.buttons["Forbidden City completed"].tap()
        app.buttons["Fall of Constantinople"].tap()
        app.buttons["Columbus crosses the Atlantic"].tap()
        XCTAssertTrue(check.isEnabled)
        check.tap()
        XCTAssertTrue(app.staticTexts["Correct"].waitForExistence(timeout: 5))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["Question 2 of 3"].waitForExistence(timeout: 5))
    }
}
