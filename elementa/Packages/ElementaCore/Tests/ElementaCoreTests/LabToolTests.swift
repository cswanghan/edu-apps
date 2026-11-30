import Foundation
import Testing
@testable import ElementaCore

struct LabToolTests {
    @Test func manifestAndAllDataFilesAreAvailable() throws {
        let manifest = try ElementaContent.manifest()
        #expect(manifest.schemaVersion == 1)
        #expect(manifest.entries.map(\.itemCount) == [118, 154, 118])
        let table = try #require(SolubilityMatrix.standard)
        #expect(table.cations.count == 14)
        #expect(table.anions.count == 11)
        #expect(ElementaContent.reactionTemplates.count == 118)
        #expect(Set(ElementaContent.reactionTemplates.map(\.category)).count == 5)
    }

    @Test func usesStandardAtomicWeightsAndBreaksDownHydrates() throws {
        let water = try MolarMassCalculator.calculate("H₂O")
        #expect(abs(water.gramsPerMole - 18.015) < 0.002)
        let hydrate = try MolarMassCalculator.calculate("CuSO4·5H2O")
        #expect(abs(hydrate.gramsPerMole - 249.677) < 0.002)
        #expect(abs(hydrate.contributions.map(\.massFraction).reduce(0, +) - 1) < 1e-12)
        #expect(try hydrate.convert(hydrate.gramsPerMole, from: .grams) == 1)
        #expect(try hydrate.convert(2, from: .moles) == 2 * hydrate.gramsPerMole)
        #expect(throws: ChemicalCalculationError.invalidQuantity) {
            try hydrate.convert(.greatestFiniteMagnitude, from: .moles)
        }
        #expect(throws: ChemicalCalculationError.notMolecularMatter) {
            try MolarMassCalculator.calculate("e⁻")
        }
        #expect(throws: ChemicalCalculationError.missingStandardWeight("Og")) {
            try MolarMassCalculator.calculate("Og")
        }
    }

    @Test func computesConcentrationDilutionAndWaterCorrectedAcidity() throws {
        #expect(try SolutionCalculator.molarity(moles: 0.5, volume: 250, unit: .milliliter) == 2)
        #expect(try SolutionCalculator.molarity(moles: 0.5, volume: 1, unit: .liter) == 0.5)
        #expect(try SolutionCalculator.dilution(
            solving: .finalVolume, initialConcentration: 1, initialVolume: 50,
            finalConcentration: 0.1, finalVolume: .nan
        ) == 500)
        #expect(try SolutionCalculator.dilution(
            solving: .finalConcentration, initialConcentration: 1, initialVolume: 50,
            finalConcentration: .nan, finalVolume: 500
        ) == 0.1)
        #expect(try SolutionCalculator.dilution(
            solving: .initialVolume, initialConcentration: 1, initialVolume: .nan,
            finalConcentration: 0.1, finalVolume: 500
        ) == 50)
        #expect(try SolutionCalculator.dilution(
            solving: .initialConcentration, initialConcentration: .nan, initialVolume: 50,
            finalConcentration: 0.1, finalVolume: 500
        ) == 1)
        #expect(abs(try SolutionCalculator.strongPH(concentration: 1e-8, isAcid: true) - 6.978) < 0.01)
        #expect(abs(try SolutionCalculator.strongPH(concentration: 1e-8, isAcid: false) - 7.022) < 0.01)
        #expect(abs(try SolutionCalculator.weakPH(concentration: 0.1, dissociationConstant: 1.75e-5, isAcid: true) - 2.88) < 0.01)
        #expect(abs(try SolutionCalculator.weakPH(concentration: 0.1, dissociationConstant: 1.75e-5, isAcid: false) - 11.12) < 0.01)
        #expect(abs(try SolutionCalculator.weakPH(concentration: 1e-12, dissociationConstant: 1e-5, isAcid: true) - 7) < 0.001)
        #expect(throws: ChemicalCalculationError.invalidQuantity) {
            try SolutionCalculator.molarity(moles: 1, volume: 0, unit: .liter)
        }
        #expect(throws: ChemicalCalculationError.invalidQuantity) {
            try SolutionCalculator.weakPH(concentration: .nan, dissociationConstant: 1e-5, isAcid: true)
        }
    }

    @Test func detectsObservedProductsWithoutAnnotatingAqueousReactants() throws {
        let matrix = try #require(SolubilityMatrix.standard)
        #expect(matrix.compound(cation: 3, anion: 0)?.formula == "AgCl")
        #expect(matrix.compound(cation: 3, anion: 0)?.rating == .insoluble)
        #expect(matrix.compound(cation: 4, anion: 2)?.rating == .sparinglySoluble)
        #expect(matrix.compound(cation: 10, anion: 10)?.formula == "Fe(CH₃COO)₂")
        #expect(matrix.compound(cation: -1, anion: 0) == nil)
        let precipitate = try EquationBalancer.balance("AgNO3 + KBr -> AgBr↓ + KNO3(aq)")
        let observed = PhenomenonDetector.observe(precipitate.products)
        #expect(observed.map(\.formula) == ["AgBr"])
        #expect(observed.first?.colorKey == "cream")
        let gas = try EquationBalancer.balance("NaHCO3 -> Na2CO3 + CO2(g) + H2O")
        #expect(PhenomenonDetector.observe(gas.products).map(\.formula) == ["CO₂"])
        let aqueous = try EquationBalancer.balance("BaCl2 + Na2SO4 -> BaSO4(aq) + NaCl")
        #expect(PhenomenonDetector.observe(aqueous.products).isEmpty)
    }

    @Test func generatesDistinctQuestionsAndPersistsMistakeSchedule() async throws {
        let url = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString).appending(path: "mistakes.json")
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let store = MistakeQueueStore(file: url)
        #expect(try await store.all().isEmpty)

        for template in ElementaContent.reactionTemplates {
            let result = try EquationBalancer.balance(template.equation)
            let questions = VariantQuizGenerator.questions(for: result, seed: 19)
            #expect(questions.count == 3)
            #expect(questions == VariantQuizGenerator.questions(for: result, seed: 19))
            for question in questions {
                #expect(question.choices.count == 4, "\(template.equation)")
                #expect(question.choices.indices.contains(question.correctIndex))
                #expect(Set(question.choices.map { $0.quantity.map(String.init(describing:)) ?? $0.display }).count == 4)
            }
        }

        let now = Date(timeIntervalSince1970: 10_000)
        let water = try EquationBalancer.balance("H2 + O2 -> H2O")
        let question = VariantQuizGenerator.questions(for: water, seed: 12)[0]
        try await store.record(question, at: now)
        try await store.record(question, at: now)
        let fresh = try #require(try await MistakeQueueStore(file: url).all().first)
        #expect(fresh.dueAt == now.addingTimeInterval(600))
        #expect(try await store.all().count == 1)
        try await store.grade(fresh.id, correct: true, at: now)
        #expect(try await store.all().first?.dueAt == now.addingTimeInterval(86_400))
        try await store.grade(fresh.id, correct: false, at: now)
        #expect(try await store.all().first?.attempts == 0)
        for _ in 0..<4 {
            try await store.grade(fresh.id, correct: true, at: now)
        }
        #expect(try await store.all().isEmpty)
    }
}
