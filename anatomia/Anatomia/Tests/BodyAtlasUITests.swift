import AnatomiaCore
import XCTest

final class BodyAtlasUITests: XCTestCase {
    @MainActor
    func testEightSystemsSearchLocalizationAndStudyAreAvailable() throws {
        let app = launch(allSystems: true)
        let menu = app.buttons["anatomia.system-menu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        for system in ["muscular", "circulatory", "nervous", "respiratory", "digestive", "urinary", "endocrine", "skeletal"] {
            menu.tap()
            let button = app.buttons["anatomia.system." + system]
            XCTAssertTrue(button.waitForExistence(timeout: 6), system)
            button.tap()
            XCTAssertTrue(app.descendants(matching: .any)["anatomia.bodyDiagram"].firstMatch.exists)
        }

        app.buttons["anatomia.bodySearch"].tap()
        let search = app.searchFields.firstMatch
        if !search.waitForExistence(timeout: 2) {
            let revealSearch = app.buttons["Search"]
            XCTAssertTrue(revealSearch.waitForExistence(timeout: 5))
            revealSearch.tap()
        }
        XCTAssertTrue(search.waitForExistence(timeout: 8))
        search.tap()
        search.typeText("FMA52748")
        let result = app.buttons["anatomia.bodyIndex.52748"]
        XCTAssertTrue(result.waitForExistence(timeout: 8))
        result.tap()
        let details = app.buttons["anatomia.bodyStructure"]
        XCTAssertTrue(details.waitForExistence(timeout: 5))
        if !details.isHittable { app.swipeUp() }
        XCTAssertTrue(details.label.contains("Mandible"))
        details.tap()
        let code = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@ OR value == %@", "TA2-835", "TA2-835")).firstMatch
        XCTAssertTrue(code.waitForExistence(timeout: 5))
        app.buttons["Add to review"].tap()

        if !app.buttons["Study and settings"].isHittable { app.swipeDown() }
        app.buttons["Study and settings"].tap()
        app.buttons["Review"].tap()
        let reveal = app.buttons["Reveal name"]
        XCTAssertTrue(reveal.waitForExistence(timeout: 8))
        reveal.tap()
        XCTAssertTrue(app.buttons["Good"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        app.buttons["Study and settings"].tap()
        app.buttons["Structure quiz"].tap()
        app.buttons["Start quiz"].tap()
        XCTAssertTrue(app.staticTexts["Which structure is highlighted?"].waitForExistence(timeout: 8))
        let answers = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "anatomia.bodyAnswer."))
        XCTAssertEqual(answers.count, 4)
        if !answers.firstMatch.isHittable { app.swipeUp() }
        answers.firstMatch.tap()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testOptionalSkullModelLoadsAndReturnsToTheAtlas() {
        let app = launch(allSystems: false)
        let study = app.buttons["Study and settings"]
        XCTAssertTrue(study.waitForExistence(timeout: 8))
        study.tap()
        let models = app.buttons["Local 3D models"]
        XCTAssertTrue(models.waitForExistence(timeout: 5))
        models.tap()
        let skull = app.buttons.matching(NSPredicate(
            format: "identifier == %@ OR label == %@", "anatomia.model.skull", "Skull · 3D"
        )).firstMatch
        XCTAssertTrue(skull.waitForExistence(timeout: 5))
        skull.tap()
        let loaded = app.descendants(matching: .any)["anatomia.model.ready"].firstMatch
        XCTAssertTrue(loaded.waitForExistence(timeout: 18))
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "anatomia-body-atlas-skull-3d"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.buttons["Return to the 2D atlas"].tap()
        XCTAssertTrue(study.waitForExistence(timeout: 8))
    }

    @MainActor
    func testPinQuizGradesTapOnTheSourcedSternum() throws {
        let app = launch(allSystems: false, firstTarget: 7485)
        app.buttons["Study and settings"].tap()
        app.buttons["Structure quiz"].tap()
        let mode = app.pickerWheels.firstMatch
        XCTAssertTrue(mode.waitForExistence(timeout: 5))
        mode.adjust(toPickerWheelValue: "Find the structure")
        app.buttons["Start quiz"].tap()
        XCTAssertTrue(app.staticTexts["Find Sternum"].waitForExistence(timeout: 8))
        let map = app.descendants(matching: .any)["anatomia.bodyDiagram"].firstMatch
        XCTAssertTrue(map.waitForExistence(timeout: 8))

        let atlas = try XCTUnwrap(BodyAtlas.bundled)
        let viewport = try XCTUnwrap(atlas.viewport(projection: .anterior, systems: [.skeletal]))
        let target = try XCTUnwrap(viewport.structures.first { $0.id == 7485 })
        let choices = Set(viewport.quizChoices(for: target.id))
        let enclosure = viewport.structures.reduce(target.shape.bounds) { bounds, item in
            choices.contains(item.id) ? bounds.union(item.shape.bounds) : bounds
        }
        let size = map.frame.size
        XCTAssertGreaterThan(size.width, 0)
        XCTAssertGreaterThan(size.height, 0)
        let margin = max(26, max(enclosure.height, enclosure.width) * 0.25)
        let touching = enclosure.fitted(to: size.width / size.height, padding: margin).project(target.shape.anchor)
        map.coordinate(withNormalizedOffset: .init(dx: touching.x, dy: touching.y)).tap()
        let correct = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "Correct")).firstMatch
        XCTAssertTrue(correct.waitForExistence(timeout: 5))
    }

    @MainActor
    func testFreeAtlasOffersUpgradeBeforeOpeningPaidSystems() {
        let app = launch(allSystems: false)
        let menu = app.buttons["anatomia.system-menu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 8))
        menu.tap()
        let paid = app.buttons["anatomia.system.circulatory"]
        XCTAssertTrue(paid.waitForExistence(timeout: 5))
        paid.tap()
        XCTAssertTrue(app.navigationBars["Anatomia Pro"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Restore purchases"].exists)
    }

    @MainActor
    private func launch(allSystems: Bool, firstTarget: Int? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        if allSystems { app.launchEnvironment["ANATOMIA_TEST_ATLAS_ACCESS"] = "1" }
        if let firstTarget { app.launchEnvironment["ANATOMIA_TEST_FIRST_FMA"] = String(firstTarget) }
        app.launch()
        let disclaimer = app.alerts["Educational use"]
        if disclaimer.waitForExistence(timeout: 5) { disclaimer.buttons["Continue"].tap() }
        return app
    }
}
