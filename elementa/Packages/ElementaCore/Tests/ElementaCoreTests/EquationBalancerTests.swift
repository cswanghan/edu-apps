import Testing
@testable import ElementaCore

struct EquationBalancerTests {
    struct Example: Sendable {
        let expression: String
        let coefficients: [Int64]

        init(_ expression: String, _ coefficients: [Int64]) {
            self.expression = expression
            self.coefficients = coefficients
        }
    }

    @Test(arguments: [
        Example("H2 + O2 → H2O", [2, 1, 2]),
        Example("Fe2O3 + CO -> Fe + CO2", [1, 3, 2, 3]),
        Example("Al + O2 = Al2O3", [4, 3, 2]),
        Example("CO2 + H2O ⇌ C6H12O6 + O2", [6, 6, 1, 6]),
        Example("FeS2 + O2 --> Fe2O3 + SO2", [4, 11, 2, 8]),
        Example("CH4 + O2 == CO2 + H2O", [1, 2, 1, 2]),
        Example("C2H6 + O2 === CO2 + H2O", [2, 7, 4, 6]),
        Example("N2 + H2 <=> NH3", [1, 3, 2]),
        Example("CuSO4·5H2O → CuSO4 + H2O", [1, 1, 5]),
        Example("KAl(SO4)2.12H2O(s) -> KAl(SO4)2(s) + H2O(g)", [1, 1, 12]),
        Example("Ca(OH)2 + H3PO4 -> Ca3(PO4)2 + H2O", [3, 2, 1, 6]),
        Example("K4[Fe(CN)6] -> K+ + [Fe(CN)6]^4-", [1, 4, 1]),
        Example("Cl2 + I⁻ -> Cl⁻ + I2", [1, 2, 2, 1]),
        Example("Fe3+(aq) + e- -> Fe²⁺(aq)", [1, 1, 1]),
        Example("MnO₄⁻ + H⁺ + e⁻ -> Mn²⁺ + H₂O", [1, 8, 5, 1, 4]),
        Example("NH4+ + OH- -> NH3 + H2O", [1, 1, 1, 1]),
        Example("9H2 + 3O2 -> 6H2O", [2, 1, 2]),
        Example("Co + O2 -> CoO", [2, 1, 2]),
        Example("KClO3 -> KCl + O2↑", [2, 2, 3]),
        Example("CuSO4*5H2O -> CuSO4 + H2O", [1, 1, 5]),
    ])
    func balancesExactly(_ example: Example) throws {
        let equation = try EquationBalancer.balance(example.expression)
        let coefficients = (equation.reactants + equation.products).map(\.coefficient)
        #expect(coefficients == example.coefficients)
        #expect(equation.conservation.allSatisfy { $0.reactants == $0.products })
    }

    @Test func reportsFormattingAndCharge() throws {
        let hydrate = try EquationBalancer.balance("CuSO4.5H2O -> CuSO4 + H2O")
        #expect(hydrate.reactants[0].species.formula == "CuSO₄·5H₂O")
        #expect(hydrate.reactants[0].species.atoms == ["Cu": 1, "S": 1, "O": 9, "H": 10])
        let ion = try EquationBalancer.balance("Fe3+ + e^- -> Fe2+")
        #expect(ion.reactants[0].species.formula == "Fe³⁺")
        #expect(ion.conservation.last?.symbol == "q")
        #expect(ion.conservation.last?.reactants == 2)
    }

    @Test func diagnosesUnsupportedOrMalformedEquations() {
        #expect(throws: EquationError.missingArrow) { try EquationBalancer.balance("H2 + O2") }
        #expect(throws: EquationError.missingArrow) { try EquationBalancer.balance("A -> B -> C") }
        #expect(throws: EquationError.emptySide) { try EquationBalancer.balance("H2 ->") }
        #expect(throws: EquationError.unknownElement("Xx")) { try EquationBalancer.balance("Xx -> Xx") }
        #expect(throws: EquationError.invalidCount) { try EquationBalancer.balance("H0 -> H2") }
        #expect(throws: EquationError.invalidCount) { try EquationBalancer.balance("H10001 -> H2") }
        #expect(throws: EquationError.invalidFormula(")")) { try EquationBalancer.balance("Ca(OH2 -> CaO") }
        #expect(throws: EquationError.invalidFormula("Ⅹ")) { try EquationBalancer.balance("HⅩ -> H") }
        #expect(throws: EquationError.noPositiveSolution) { try EquationBalancer.balance("H2 + O2 -> CO2") }
        #expect(throws: EquationError.noPositiveSolution) { try EquationBalancer.balance("H2O + O2 -> H2") }
        #expect(throws: EquationError.tooComplex) { try EquationBalancer.balance(String(repeating: "H", count: 513)) }
        #expect(throws: EquationError.arithmeticOverflow) {
            try EquationBalancer.balance("(((((H)10000)10000)10000)10000)10000 -> H")
        }
    }

    @Test func diagnosesOriginalCharacterPositionsThroughNormalization() {
        let cases: [(input: String, reason: EquationError, offset: Int)] = [
            (" 2 Fe³⁺ <=>  Ca(OH₂ ", .invalidFormula(")"), 19),
            (" Fe²⁺ + e⁻  -->  Xx⁺", .unknownElement("Xx"), 17),
            ("CuSO₄ · 0H₂O → H₂O", .invalidCount, 8),
            ("H₂ -> H👩‍🔬", .invalidFormula("👩‍🔬"), 7),
            ("H  -> H  === H", .missingArrow, 9),
            (" H₂ + O₂  ", .missingArrow, 10),
            ("H2 -> + Xx", .invalidFormula(""), 6),
            ("   -> H₂O", .emptySide, 3),
            ("H₂ ->   ", .emptySide, 8),
            (" H O [ O H ) H ] -> H", .invalidFormula(")"), 11),
        ]
        for sample in cases {
            #expect(throws: EquationInputError(reason: sample.reason, position: sample.offset)) {
                try EquationBalancer.balanceWithDiagnostics(sample.input)
            }
        }
        #expect(throws: EquationInputError(reason: .invalidCount, position: 4)) {
            try ReactionSpecies.parseWithDiagnostics("  Fe⁰⁺ (aq)")
        }
        let overflow = "(((((H)10000)10000)10000)10000)10000 -> H"
        #expect(throws: EquationInputError(reason: .arithmeticOverflow, position: 31)) {
            try EquationBalancer.balanceWithDiagnostics(overflow)
        }
    }

    @Test func reportsMinimumAndExactReductionForMultipleFreeVariables() throws {
        let result = try EquationBalancer.balance("C + O2 -> CO + CO2")
        let terms = result.reactants + result.products
        #expect(terms.map(\.coefficient) == [3, 2, 2, 1])
        #expect(result.trace.freeColumns == [2, 3])
        #expect(result.trace.initial == [["1", "0", "-1", "-1"], ["0", "2", "-1", "-2"]])
        #expect(result.trace.reduced == [["1", "0", "-1", "-1"], ["0", "1", "-1/2", "-1"]])
        #expect(result.trace.steps.count == 1)
        #expect(result.conservation.allSatisfy { $0.reactants == $0.products })
    }

    @Test func minimizesTotalCoefficientsAcrossIntegerFreeVariables() throws {
        // Test an integral optimum beyond the old per-variable sample grid.
        let balance = try EquationBalancer.balance("C20 + O2 -> CO + CO2")
        let coefficients = (balance.reactants + balance.products).map(\.coefficient)
        #expect(coefficients == [1, 11, 18, 2])
        #expect(balance.trace.freeColumns.count == 2)

        // Independently enumerate full coefficient vectors up to the reported objective.
        let sum = coefficients.reduce(0, +)
        var competing: [[Int64]] = []
        for carbon in 1...sum {
            for oxygen in 1...sum {
                for monoxide in 1...sum {
                    let dioxide = 20 * carbon - monoxide
                    if dioxide > 0, monoxide + 2 * dioxide == 2 * oxygen,
                       carbon + oxygen + monoxide + dioxide <= sum {
                        competing.append([carbon, oxygen, monoxide, dioxide])
                    }
                }
            }
        }
        #expect(competing == [coefficients])

        let tie = try EquationBalancer.balance("H + H -> H3 + H")
        #expect((tie.reactants + tie.products).map(\.coefficient) == [1, 3, 1, 1])
    }

    @Test func multivariableSearchLimitNeverReturnsAnUnprovenCandidate() {
        #expect(throws: EquationError.minimumSearchLimit) {
            try EquationBalancer.balance("C10000 + O2 -> CO + CO2")
        }
        // [3, 10001, 2, 1] conserves the test equation, but that alone proves no minimum.
        #expect(throws: EquationError.minimumSearchLimit) {
            try EquationBalancer.balance("C + O2 -> CO + CO10000")
        }
        #expect(throws: EquationError.noPositiveSolution) {
            try EquationBalancer.balance("H2O + O2 -> H2 + H")
        }
    }

    @Test func shipsAndSearchesEveryElement() {
        let elements = PeriodicTable.elements
        #expect(elements.map(\.atomicNumber) == Array(1...118))
        #expect(PeriodicTable.symbols.count == 118)
        #expect(elements.allSatisfy { (1...9).contains($0.row) && (1...18).contains($0.column) })
        #expect(Set(elements.map { $0.row * 18 + $0.column }).count == 118)
        #expect(PeriodicTable.search(" 26 ").map(\.symbol) == ["Fe"])
        #expect(PeriodicTable.search("oxygen").map(\.symbol) == ["O"])
        #expect(PeriodicTable.search("氮").map(\.symbol) == ["N"])
        #expect(PeriodicTable.search("Xxy").isEmpty)
    }
}
