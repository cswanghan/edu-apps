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

        app.buttons["Examples"].tap()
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
    }
}
