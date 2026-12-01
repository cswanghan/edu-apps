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
        app.buttons["The Ming emperor is captured in the Tumu Crisis"].tap()
        XCTAssertTrue(check.isEnabled)
        check.tap()
        XCTAssertTrue(app.staticTexts["Correct"].waitForExistence(timeout: 5))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["Question 2 of 3"].waitForExistence(timeout: 5))
        app.buttons["Inter caetera issued"].tap()
        check.tap()
        XCTAssertTrue(app.staticTexts["Correct"].waitForExistence(timeout: 5))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["Question 3 of 3"].waitForExistence(timeout: 5))
        app.buttons["Forbidden City completed"].tap()
        app.buttons["Fall of Constantinople"].tap()
        app.buttons["Columbus crosses the Atlantic"].tap()
        check.tap()
        XCTAssertTrue(app.staticTexts["Correct"].waitForExistence(timeout: 5))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["3 of 3 correct"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testEraCatalogOpensFreeEraAndOffersProForLockedEra() {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let browse = app.buttons["Browse eras"]
        XCTAssertTrue(browse.waitForExistence(timeout: 10))
        browse.tap()
        let free = app.buttons["chrono.practice.axial-age"]
        XCTAssertTrue(free.waitForExistence(timeout: 5))
        if !free.isHittable { app.swipeUp() }
        free.tap()
        XCTAssertTrue(app.staticTexts["Question 1 of 3"].waitForExistence(timeout: 5))

        app.buttons["Done"].tap()
        browse.tap()
        let locked = app.buttons["chrono.explore.river-civilizations"]
        XCTAssertTrue(locked.waitForExistence(timeout: 5))
        locked.tap()
        XCTAssertTrue(app.staticTexts["Chrono Pro"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Restore purchases"].exists)
    }

    @MainActor
    func testOpenAReferencedHistoricalMapOutlineInTheFreeEra() {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let atlas = app.buttons["Historical outlines"]
        XCTAssertTrue(atlas.waitForExistence(timeout: 10))
        atlas.tap()
        let gallery = app.navigationBars["Historical outlines"]
        XCTAssertTrue(gallery.waitForExistence(timeout: 5))
        let list = app.collectionViews.firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        let ming = list.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Great Ming")).firstMatch
        for _ in 0..<4 where !ming.isHittable {
            let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
            let end = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(ming.isHittable)
        ming.tap()
        XCTAssertTrue(atlas.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label == %@", "1453")).firstMatch.exists)
    }

}
