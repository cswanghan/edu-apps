import XCTest

final class PoemCatalogueUITests: XCTestCase {
    @MainActor
    func testFreeReadingThenGuardianGateAndRealStoreKitUnlock() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        app.buttons["Poems"].tap()
        XCTAssertTrue(app.buttons["20 free"].waitForExistence(timeout: 5))
        app.buttons["20 free"].tap()
        app.buttons["poem.catalogue.mountain-path"].tap()
        XCTAssertTrue(app.buttons["远上寒山石径斜"].waitForExistence(timeout: 5))
        app.buttons["Finish the verse"].tap()
        let freeAnswer = app.buttons["poem.quiz.option.霜叶红于二月花"]
        XCTAssertTrue(freeAnswer.waitForExistence(timeout: 5))
        freeAnswer.tap()
        XCTAssertTrue(app.staticTexts["That’s the next line."].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        app.buttons["Poems"].tap()
        let curriculum = app.buttons["Curriculum list"]
        XCTAssertTrue(curriculum.waitForExistence(timeout: 5))
        curriculum.tap()
        XCTAssertTrue(curriculum.isSelected)
        let locked = app.buttons["poem.catalogue.long-song"]
        for _ in 0..<8 where !locked.exists || !locked.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(locked.isHittable)
        locked.tap()
        XCTAssertTrue(app.navigationBars["For parents"].waitForExistence(timeout: 7))
        let purchase = app.buttons["poem.purchase.com.hanwang.poemsprout.pro.lifetime"]
        XCTAssertFalse(purchase.exists)
        XCTAssertFalse(app.buttons["青青园中葵"].exists)

        let field = app.textFields["poem.guardian.answer"]
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        field.tap()
        field.typeText("1")
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["Please try this question."].waitForExistence(timeout: 5))
        XCTAssertFalse(purchase.exists)
        let prompt = try XCTUnwrap(field.placeholderValue)
        let operands = prompt.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        XCTAssertEqual(operands.count, 2)
        field.tap()
        field.typeText(String(operands.reduce(1, *)))
        app.buttons["Continue"].tap()
        XCTAssertTrue(purchase.waitForExistence(timeout: 15))
        XCTAssertTrue(purchase.label.contains("$29.99"))
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "poemsprout-155-membership-usd-review"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        purchase.tap()

        let line = app.buttons["青青园中葵"]
        XCTAssertTrue(line.waitForExistence(timeout: 20))
        app.buttons["Horizontal"].tap()
        XCTAssertTrue(line.isHittable)
        XCTAssertTrue(app.buttons["老大徒伤悲"].exists)
        app.swipeUp()
        let exercise = app.buttons["Finish the verse"]
        if !exercise.isHittable { app.swipeUp() }
        XCTAssertTrue(exercise.isHittable)
        exercise.tap()
        let question = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", "下一句是？")).firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 5))
        let verses = ["青青园中葵", "朝露待日晞", "阳春布德泽", "万物生光辉", "常恐秋节至", "焜黄华叶衰", "百川东到海", "何时复西归", "少壮不努力", "老大徒伤悲"]
        let firstIndex = try XCTUnwrap(verses.firstIndex { question.label.hasPrefix($0) })
        app.buttons["poem.quiz.option." + verses[firstIndex + 1]].tap()
        XCTAssertTrue(app.staticTexts["That’s the next line."].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        app.buttons["Poems"].tap()
        app.buttons["Practised"].tap()
        XCTAssertTrue(app.buttons["poem.catalogue.long-song"].waitForExistence(timeout: 7))
        app.buttons["poem.catalogue.long-song"].tap()
        XCTAssertTrue(line.waitForExistence(timeout: 12))
        XCTAssertFalse(app.navigationBars["For parents"].exists)
    }
}
