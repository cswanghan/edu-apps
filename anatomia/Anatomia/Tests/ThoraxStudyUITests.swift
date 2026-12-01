import XCTest

final class ThoraxStudyUITests: XCTestCase {
    @MainActor
    func testProjectionDetailsAndReviewReveal() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let introduction = app.alerts["Educational use"]
        if introduction.waitForExistence(timeout: 3) { introduction.buttons["Continue"].tap() }
        let atlasMenu = app.buttons["anatomia.system-menu"]
        if atlasMenu.waitForExistence(timeout: 3) {
            app.buttons["Study and settings"].tap()
            let thorax = app.buttons["Thorax illustration"]
            XCTAssertTrue(thorax.waitForExistence(timeout: 6))
            thorax.tap()
        }

        app.buttons["anatomia.thoraxSearch"].tap()
        let search = app.textFields["anatomiaIndexSearch"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("TA2-1058")
        let result = app.staticTexts["Thoracic vertebrae"].firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        result.tap()
        let projections = try XCTUnwrap(app.segmentedControls.allElementsBoundByIndex.last(where: { $0.isHittable }))
        XCTAssertTrue(projections.buttons["Posterior"].isSelected)
        let details = app.buttons["anatomiaStructureDetails"]
        XCTAssertTrue(details.waitForExistence(timeout: 5))
        details.tap()
        XCTAssertTrue(app.staticTexts["Thoracic vertebrae"].firstMatch.waitForExistence(timeout: 5))
        app.buttons.matching(identifier: "Done").allElementsBoundByIndex.last(where: { $0.isHittable })?.tap()

        projections.buttons["Right lateral"].tap()
        XCTAssertTrue(projections.buttons["Right lateral"].isSelected)
        projections.buttons["Anterior"].tap()
        details.tap()
        XCTAssertTrue(app.staticTexts["Sternum"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["Add to review"].tap()
        app.buttons.matching(identifier: "Done").allElementsBoundByIndex.last(where: { $0.isHittable })?.tap()

        app.buttons["anatomia.thoraxMenu"].tap()
        app.buttons["Review"].tap()
        let reveal = app.buttons["Reveal name"]
        XCTAssertTrue(reveal.waitForExistence(timeout: 5))
        reveal.tap()
        XCTAssertTrue(app.staticTexts["Sternum"].firstMatch.exists)
        XCTAssertTrue(app.buttons["Good"].exists)
        app.buttons.matching(identifier: "Done").allElementsBoundByIndex.last(where: { $0.isHittable })?.tap()

        app.buttons["anatomia.thoraxMenu"].tap()
        app.buttons["Structure quiz"].tap()
        app.buttons["Start quiz"].tap()
        XCTAssertTrue(app.staticTexts["Which structure is highlighted?"].waitForExistence(timeout: 5))
    }
}
