import EduContent
import Foundation

public struct VariantQuestion: Codable, Equatable, Identifiable, Sendable {
    public enum Prompt: Codable, Equatable, Sendable {
        case coefficient(formula: String)
        case amount(reactant: String, givenMoles: Double, product: String)
        case product
        case solid
    }

    public struct Choice: Codable, Equatable, Sendable {
        public let display: String
        public let quantity: Double?
    }

    public let id: Int
    public let equation: String
    public let prompt: Prompt
    public let choices: [Choice]
    public let correctIndex: Int
}

public enum VariantQuizGenerator {
    public static func questions(for equation: BalancedEquation, seed: UInt64) -> [VariantQuestion] {
        var random = SeededRandom(state: seed)
        let terms = equation.reactants + equation.products
        let display = equation.reactants.map(rendered).joined(separator: " + ")
            + " → " + equation.products.map(rendered).joined(separator: " + ")
        let coefficientIndex = Int.random(in: terms.indices, using: &random)
        let term = terms[coefficientIndex]
        let coefficient = term.coefficient
        let nearby = [-1, 1, 2, -2, 3].compactMap { offset -> Int64? in
            let (value, overflow) = coefficient.addingReportingOverflow(Int64(offset))
            return !overflow && value > 0 ? value : nil
        }
        let numbers = [coefficient] + nearby.prefix(3)
        let unsolved = terms.enumerated().map { index, item in index == coefficientIndex ? "□" + item.species.formula : rendered(item) }
        let partlyHidden = unsolved.prefix(equation.reactants.count).joined(separator: " + ")
            + " → " + unsolved.dropFirst(equation.reactants.count).joined(separator: " + ")

        let reactant = equation.reactants[0]
        let product = equation.products[0]
        let samples: [Double] = [0.25, 0.5, 1, 2]
        let given = samples.randomElement(using: &random) ?? 1
        let amount = given * Double(product.coefficient) / Double(reactant.coefficient)
        let amountChoices = [amount, amount * 2, amount / 2, amount * 3]

        let solids = PhenomenonDetector.observe(equation.products).filter { $0.state == .likelySolid }
        let qualitativeFormula = solids.first?.formula ?? product.species.formula
        let qualitativePrompt: VariantQuestion.Prompt = solids.isEmpty ? .product : .solid
        let qualitativeEquation = solids.isEmpty
            ? equation.reactants.map(rendered).joined(separator: " + ") + " → "
                + (["□"] + equation.products.dropFirst().map(rendered)).joined(separator: " + ")
            : display
        let presentProducts = Set(equation.products.map(\.species.formula))
        let distractors = (equation.reactants.map(\.species.formula) + ["H₂O", "NaCl", "NH₃", "N₂", "He", "LiCl", "ZnO"])
            .filter { !presentProducts.contains($0) && $0 != qualitativeFormula }
        var textChoices = [qualitativeFormula]
        for option in distractors where !textChoices.contains(option) {
            textChoices.append(option)
            if textChoices.count == 4 { break }
        }

        return [
            question(
                0, partlyHidden, .coefficient(formula: term.species.formula),
                numbers.map { .init(display: String($0), quantity: nil) }, &random
            ),
            question(
                1, display, .amount(reactant: reactant.species.formula, givenMoles: given, product: product.species.formula),
                amountChoices.map { .init(display: "", quantity: $0) }, &random
            ),
            question(2, qualitativeEquation, qualitativePrompt, textChoices.map { .init(display: $0, quantity: nil) }, &random),
        ]
    }

    private static func rendered(_ term: BalancedEquation.Term) -> String {
        (term.coefficient == 1 ? "" : String(term.coefficient)) + term.species.formula
    }

    private static func question(
        _ index: Int,
        _ equation: String,
        _ prompt: VariantQuestion.Prompt,
        _ options: [VariantQuestion.Choice],
        _ random: inout SeededRandom
    ) -> VariantQuestion {
        let options = options.enumerated().shuffled(using: &random)
        return .init(
            id: index, equation: equation, prompt: prompt,
            choices: options.map(\.element), correctIndex: options.firstIndex { $0.offset == 0 } ?? 0
        )
    }

    private struct SeededRandom: RandomNumberGenerator {
        var state: UInt64

        mutating func next() -> UInt64 {
            state &+= 0x9E3779B97F4A7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            return z ^ (z >> 31)
        }
    }
}

public struct QuizMistake: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let question: VariantQuestion
    public var attempts: Int
    public var dueAt: Date
}

public struct MistakeQueueStore: Sendable {
    private let store: AtomicJSONStore<[QuizMistake]>
    private static let delays: [TimeInterval] = [10 * 60, 86_400, 3 * 86_400, 7 * 86_400]

    public init(file: URL) {
        store = AtomicJSONStore(url: file)
    }

    public func all() async throws -> [QuizMistake] {
        try await store.load(default: []).sorted { $0.dueAt < $1.dueAt }
    }

    public func record(_ question: VariantQuestion, at date: Date = .now) async throws {
        try await store.update(default: []) { entries in
            let due = date.addingTimeInterval(Self.delays[0])
            if let index = entries.firstIndex(where: { $0.question == question }) {
                entries[index].dueAt = due
                entries[index].attempts = 0
            } else {
                entries.append(QuizMistake(id: UUID(), question: question, attempts: 0, dueAt: due))
            }
        }
    }

    public func grade(_ id: UUID, correct: Bool, at date: Date = .now) async throws {
        try await store.update(default: []) { entries in
            guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
            let stage = correct ? entries[index].attempts + 1 : 0
            if stage >= Self.delays.count {
                entries.remove(at: index)
            } else {
                entries[index].attempts = stage
                entries[index].dueAt = date.addingTimeInterval(Self.delays[stage])
            }
        }
    }
}

public protocol EquationOCRProvider: Sendable {}
