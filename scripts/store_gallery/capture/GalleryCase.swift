import XCTest

@MainActor
class GalleryCase: XCTestCase {
    let app = XCUIApplication()
    var locale = "zh-Hans"

    func start(_ language: String) {
        continueAfterFailure = false
        locale = language
        let chinese = language == "zh-Hans"
        XCUIDevice.shared.orientation = .portrait
        app.launchArguments = ["-AppleLanguages", chinese ? "(zh-Hans)" : "(en)", "-AppleLocale", chinese ? "zh_CN" : "en_US"]
        app.launch()
    }

    func label(_ chinese: String, _ english: String) -> String { locale == "zh-Hans" ? chinese : english }

    func tap(_ chinese: String, _ english: String) {
        tap(app.buttons[label(chinese, english)].firstMatch)
    }

    func tap(_ target: XCUIElement) {
        for _ in 0..<4 {
            if target.exists && target.isHittable { target.tap(); return }
            app.swipeUp()
        }
        XCTAssertTrue(target.waitForExistence(timeout: 4) && target.isHittable, app.debugDescription)
        target.tap()
    }

    func shot(_ scene: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = locale + "_" + scene
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
