import XCTest

final class BookshelfTests: XCTestCase {
    @MainActor
    func testChineseBookSearchAndTimedComprehension() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let chinese = app.segmentedControls.buttons["Chinese"]
        XCTAssertTrue(chinese.waitForExistence(timeout: 12))
        chinese.tap()
        XCTAssertTrue(app.staticTexts["朝花夕拾"].exists)
        XCTAssertFalse(app.staticTexts["Pride and Prejudice"].exists)
        attachScreenshot("Chinese bookshelf")

        let search = app.searchFields.firstMatch
        if !search.exists, app.buttons["Search"].exists { app.buttons["Search"].tap() }
        if !search.exists { app.swipeDown() }
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Lu")
        XCTAssertTrue(app.staticTexts["No books found"].waitForExistence(timeout: 5))
        let cancel = app.buttons["Cancel"]
        if cancel.exists { cancel.tap() } else { search.buttons["Clear text"].tap() }

        app.staticTexts["朝花夕拾"].tap()
        XCTAssertTrue(app.staticTexts["小引"].waitForExistence(timeout: 6))
        attachScreenshot("Selected chapters")
        app.staticTexts["小引"].tap()
        XCTAssertTrue(app.buttons["Full passage"].waitForExistence(timeout: 8))
        app.buttons["Full passage"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "舊事重提")).firstMatch.exists)
        app.buttons["Done"].tap()

        let speedUp = app.buttons["Speed up"]
        for _ in 0..<8 where speedUp.isEnabled { speedUp.tap() }
        attachScreenshot("RSVP reader")
        app.buttons.matching(identifier: "Play").firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Comprehension check"].waitForExistence(timeout: 145))
        attachScreenshot("Comprehension check")

        choose("旧事重提", in: app)
        choose("先后有停顿和变动。", in: app)
        choose("回忆中的旧事受眼前境况影响。", in: app)
        let results = app.buttons["View results"]
        if !results.isHittable { app.swipeUp() }
        results.tap()
        XCTAssertTrue(app.staticTexts["Chapter results"].waitForExistence(timeout: 5))
        let effectiveSpeed = app.staticTexts["zipp.reading.effectiveWPM"]
        if !effectiveSpeed.isHittable { app.swipeUp() }
        XCTAssertTrue(effectiveSpeed.waitForExistence(timeout: 6))
        XCTAssertTrue(effectiveSpeed.label.hasPrefix("Effective "))
        XCTAssertTrue(app.staticTexts["Understood 100%"].exists)
        attachScreenshot("Chapter results")
    }

    @MainActor
    private func choose(_ label: String, in app: XCUIApplication) {
        let answer = app.buttons[label]
        for _ in 0..<4 where !answer.isHittable { app.swipeUp() }
        XCTAssertTrue(answer.isHittable, label)
        answer.tap()
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
