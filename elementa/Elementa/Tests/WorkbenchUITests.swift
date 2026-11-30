import XCTest

final class WorkbenchUITests: XCTestCase {
    @MainActor
    func testBalanceEquationAndLookUpElement() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        let result = app.staticTexts["balancedEquation"]
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        XCTAssertEqual(result.label, "2H₂ + O₂ → 2H₂O")

        app.buttons["equationSamples"].tap()
        app.buttons["Fe2O3 + CO → Fe + CO2"].tap()
        app.buttons["balanceEquation"].tap()
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        XCTAssertEqual(result.label, "Fe₂O₃ + 3CO → 2Fe + 3CO₂")

        app.buttons["Periodic table"].tap()
        let search = app.textFields["elementSearch"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("26")

        let iron = app.buttons["element-Fe"]
        XCTAssertTrue(iron.waitForExistence(timeout: 5))
        iron.tap()
        XCTAssertTrue(app.staticTexts["Iron"].waitForExistence(timeout: 5))
        let atomicNumber = app.descendants(matching: .any)["elementAtomicNumber"]
        XCTAssertTrue(atomicNumber.exists)
        app.buttons["Done"].tap()

        app.buttons["Equations"].tap()
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        XCTAssertEqual(result.label, "Fe₂O₃ + 3CO → 2Fe + 3CO₂")

        app.terminate()
        app.launch()
        let recent = app.buttons["equationSamples"]
        XCTAssertTrue(recent.waitForExistence(timeout: 5))
        XCTAssertTrue(recent.label.contains("Recent equations"))
        recent.tap()
        app.buttons["Fe2O3 + CO → Fe + CO2"].tap()
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        XCTAssertEqual(result.label, "Fe₂O₃ + 3CO → 2Fe + 3CO₂")
    }

    @MainActor
    func testPrivacyAndSupportAreAvailableFromSettings() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        app.buttons["Settings"].tap()
        for title in ["Privacy policy", "Technical support"] {
            let control = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", title)).firstMatch
            XCTAssertTrue(control.waitForExistence(timeout: 5), title)
            XCTAssertTrue(control.isHittable, title)
        }
    }

    @MainActor
    func testCalculatorsMatrixAndQuizOpenFromWorkspace() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-elementa.dailyQuizTime", "0"]
        app.launch()

        let calculators = app.buttons["Calculators"]
        XCTAssertTrue(calculators.waitForExistence(timeout: 5))
        calculators.tap()
        XCTAssertTrue(app.staticTexts["g/mol"].waitForExistence(timeout: 5))
        let amountUnit = app.buttons["Amount (mol)"]
        if !amountUnit.isHittable { app.swipeUp() }
        amountUnit.tap()
        XCTAssertTrue(app.textFields["Amount (mol)"].exists)
        app.swipeDown()
        app.buttons["Dilution"].tap()
        XCTAssertTrue(app.staticTexts["500"].waitForExistence(timeout: 4))
        app.buttons["Done"].tap()

        let solubility = app.buttons["Solubility"]
        XCTAssertTrue(solubility.waitForExistence(timeout: 5))
        solubility.tap()
        let silverChloride = app.buttons["AgCl"]
        XCTAssertTrue(silverChloride.waitForExistence(timeout: 4))
        silverChloride.tap()
        XCTAssertTrue(app.staticTexts["Insoluble"].waitForExistence(timeout: 4))
        app.buttons["Done"].tap()

        let quiz = app.buttons["dockQuiz"]
        XCTAssertTrue(quiz.waitForExistence(timeout: 5))
        quiz.tap()
        XCTAssertTrue(app.staticTexts["Question 1 of 3"].waitForExistence(timeout: 5))
    }
}
