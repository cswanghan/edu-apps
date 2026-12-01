import XCTest

final class InkHanziGallery: GalleryCase {
    @MainActor func testChinese() { gallery("zh-Hans") }
    @MainActor func testEnglish() { gallery("en-US") }

    @MainActor private func gallery(_ language: String) {
        start(language)
        let startButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label("练习「","Practise "))).firstMatch
        XCTAssertTrue(startButton.waitForExistence(timeout: 12))
        shot("01-today")
        tap(startButton)
        tap("播放笔顺","Show stroke order")
        shot("02-strokes")
        tap("关闭练字","Close practice")
        tap("预览今日字帖","Preview today's copybook")
        XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 6))
        shot("03-copybook")
        tap("关闭练字","Close practice")
        tap("查字帖","Copybook")
        let levels = app.buttons[label("HSK 一至六级","HSK levels 1–6")].firstMatch
        XCTAssertTrue(levels.waitForExistence(timeout: 6))
        shot("04-library")
        tap(levels)
        let level = app.staticTexts[label("第 1 级","Level 1")].firstMatch
        XCTAssertTrue(level.waitForExistence(timeout: 6))
        shot("05-levels")
        tap(level)
        XCTAssertTrue(app.buttons["爱"].waitForExistence(timeout: 6))
        shot("06-level-one")
        tap("爱","爱")
        let play = app.buttons[label("播放笔顺","Show stroke order")].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 6))
        shot("07-guided-practice")
        app.terminate()
        start(language)
        tap("查字帖","Copybook")
        let search = app.textFields[label("汉字、拼音或部首","Character, pinyin or radical")].firstMatch
        tap(search)
        search.typeText("shan")
        if app.keyboards.buttons["Return"].exists { app.keyboards.buttons["Return"].tap() }
        else if app.keyboards.buttons["换行"].exists { app.keyboards.buttons["换行"].tap() }
        shot("08-search")
    }
}
