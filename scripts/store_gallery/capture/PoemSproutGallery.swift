import XCTest

final class PoemSproutGallery: GalleryCase {
    @MainActor func testChinese() { gallery("zh-Hans") }
    @MainActor func testEnglish() { gallery("en-US") }

    @MainActor private func tapReaderControl(_ chinese: String, _ english: String) {
        let control = app.buttons[label(chinese, english)].firstMatch
        for _ in 0..<5 {
            if control.exists && control.isHittable && control.frame.midY < app.frame.maxY - 105 {
                control.tap()
                return
            }
            app.scrollViews.firstMatch.swipeUp()
        }
        tap(control)
    }

    @MainActor private func gallery(_ language: String) {
        start(language)
        let library = app.buttons[label("诗库","Poems")].firstMatch
        XCTAssertTrue(library.waitForExistence(timeout: 12))
        shot("01-paper")
        tap(library)
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 5))
        shot("02-library")
        let poem = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "静夜思")).firstMatch
        tap(poem)
        tap("横排注音","Horizontal")
        shot("03-pinyin")
        tapReaderControl("接续诗句","Finish the verse")
        XCTAssertTrue(app.navigationBars[label("接续诗句","Finish the verse")].waitForExistence(timeout: 5))
        shot("04-completion")
        tap("完成","Done")
        tapReaderControl("听背","Recite")
        for line in ["床前明月光", "疑是地上霜"] {
            let mark = app.switches[line].firstMatch
            XCTAssertTrue(mark.waitForExistence(timeout: 5))
            mark.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        }
        shot("05-recitation")
        tap("保存本次听背","Save this practice")
        tap("完成","Done")
        tap("成长周报","Weekly report")
        shot("06-report")
        tap("完成","Done")
        tap("飞花令","Verse Relay")
        tap("书童对答","Play the app")
        tap("选一句","Find a line")
        tap("春风吹又生","春风吹又生")
        tap("接令","Play line")
        shot("07-relay")
        tap("完成","Done")
        tapReaderControl("白话小译","Meaning")
        shot("08-meaning")
    }
}
