import Foundation

public enum EquationError: Error, Equatable, Sendable {
    case missingArrow
    case emptySide
    case invalidFormula(String)
    case unknownElement(String)
    case invalidCount
    case tooComplex
    case noPositiveSolution
    case multipleFreeVariables
    case arithmeticOverflow
}

public struct ReactionSpecies: Equatable, Sendable {
    public enum Phase: String, Sendable {
        case aqueous = "(aq)"
        case solid = "(s)"
        case liquid = "(l)"
        case gas = "(g)"
        case precipitate = "↓"
        case gasEvolution = "↑"
    }

    public static func parse(_ input: String) throws -> Self {
        guard input.count <= 512 else { throw EquationError.tooComplex }
        return try FormulaParser.species(FormulaParser.normalize(input))
    }

    public let formula: String
    public let atoms: [String: Int64]
    public let charge: Int64
    public let phase: Phase?
}

struct ParsedEquation {
    let reactants: [ReactionSpecies]
    let products: [ReactionSpecies]
}

enum FormulaParser {
    private static let subscripts = Array("₀₁₂₃₄₅₆₇₈₉")
    private static let superscripts = Array("⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻")
    private static let phases = ["(aq)", "(s)", "(l)", "(g)", "↓", "↑"]

    static func equation(_ input: String) throws -> ParsedEquation {
        guard input.count <= 512 else { throw EquationError.tooComplex }
        var expression = input
        for arrow in ["<=>", "-->", "===", "->", "==", "⇌", "="] {
            expression = expression.replacingOccurrences(of: arrow, with: "→")
        }
        let sides = normalize(expression).split(separator: "→", omittingEmptySubsequences: false)
        guard sides.count == 2 else { throw EquationError.missingArrow }
        let reactants = try terms(sides[0])
        let products = try terms(sides[1])
        guard reactants.count + products.count <= 16 else { throw EquationError.tooComplex }
        return ParsedEquation(reactants: reactants, products: products)
    }

    static func normalize(_ input: String) -> String {
        let asciiCharge = Array("0123456789+-")
        var result = ""
        var inSuperscript = false
        for character in input where !character.isWhitespace {
            if let index = superscripts.firstIndex(of: character) {
                if !inSuperscript { result.append("^") }
                result.append(asciiCharge[index])
                inSuperscript = true
            } else {
                result.append(subscripts.firstIndex(of: character).map { Character(String($0)) } ?? character)
                inSuperscript = false
            }
        }
        return result
    }

    private static func terms(_ side: Substring) throws -> [ReactionSpecies] {
        let characters = Array(side)
        guard !characters.isEmpty else { throw EquationError.emptySide }
        var pending = ""
        var result: [ReactionSpecies] = []
        for (index, character) in characters.enumerated() {
            if character == "+" {
                let followsCharge = pending.last(where: { !$0.isASCIIDigit }) == "^"
                let lastOnSide = index == characters.count - 1
                let nextIsPlus = !lastOnSide && characters[index + 1] == "+"
                let remaining = characters.dropFirst(index + 1)
                let beforePhase = phases.contains { remaining.starts(with: $0) }
                if !followsCharge && !lastOnSide && !nextIsPlus && !beforePhase {
                    result.append(try species(pending))
                    pending = ""
                    continue
                }
            }
            pending.append(character)
        }
        result.append(try species(pending))
        return result
    }

    static func species(_ term: String) throws -> ReactionSpecies {
        var source = term[...]
        _ = try consumeNumber(in: &source)
        let phase = phases.first { source.hasSuffix($0) } ?? ""
        source = source.dropLast(phase.count)
        let state = ReactionSpecies.Phase(rawValue: phase)
        guard !source.isEmpty else { throw EquationError.invalidFormula(term) }

        let charge = try consumeCharge(in: &source)
        let formula = displayFormula(source) + displayCharge(charge) + phase
        if source == "e", charge == -1 {
            return ReactionSpecies(formula: formula, atoms: [:], charge: charge, phase: state)
        }

        var total: [String: Int64] = [:]
        for (index, component) in source.split(omittingEmptySubsequences: false, whereSeparator: {
            $0 == "·" || $0 == "." || $0 == "*"
        }).enumerated() {
            var fragment = component
            let multiplier = index == 0 ? 1 : try consumeNumber(in: &fragment)
            let atoms = try group(in: &fragment)
            guard fragment.isEmpty, !atoms.isEmpty else { throw EquationError.invalidFormula(term) }
            try add(atoms, multipliedBy: multiplier, to: &total)
        }
        return ReactionSpecies(formula: formula, atoms: total, charge: charge, phase: state)
    }

    private static func consumeCharge(in formula: inout Substring) throws -> Int64 {
        guard let sign = formula.last, sign == "+" || sign == "-" else { return 0 }
        formula = formula.dropLast()
        var magnitude: Int64 = 1
        if let caret = formula.lastIndex(of: "^") {
            var explicit = formula[formula.index(after: caret)...]
            magnitude = try consumeNumber(in: &explicit)
            guard explicit.isEmpty else { throw EquationError.invalidFormula(String(formula)) }
            formula = formula[..<caret]
        } else {
            let digits = formula.reversed().prefix(while: \.isASCIIDigit)
            let proposedElement = formula.dropLast(digits.count)
            if !digits.isEmpty, PeriodicTable.symbols.contains(String(proposedElement)) {
                var explicit = formula.suffix(digits.count)
                magnitude = try consumeNumber(in: &explicit)
                formula = proposedElement
            }
        }
        return sign == "+" ? magnitude : -magnitude
    }

    private static func group(
        in formula: inout Substring,
        closing: Character? = nil,
        depth: Int = 0
    ) throws -> [String: Int64] {
        guard depth <= 16 else { throw EquationError.tooComplex }
        var atoms: [String: Int64] = [:]
        let brackets: [Character: Character] = ["(": ")", "[": "]", "{": "}"]
        while let token = formula.first {
            if token == closing {
                formula = formula.dropFirst()
                return atoms
            }
            let unit: [String: Int64]
            formula = formula.dropFirst()
            if let bracket = brackets[token] {
                unit = try group(in: &formula, closing: bracket, depth: depth + 1)
                guard !unit.isEmpty else { throw EquationError.invalidFormula(String(token)) }
            } else {
                guard ("A"..."Z").contains(token) else {
                    throw EquationError.invalidFormula(String(token))
                }
                var symbol = String(token)
                if let lowercase = formula.first, ("a"..."z").contains(lowercase) {
                    symbol.append(lowercase)
                    formula = formula.dropFirst()
                }
                guard PeriodicTable.symbols.contains(symbol) else { throw EquationError.unknownElement(symbol) }
                unit = [symbol: 1]
            }
            let count = try consumeNumber(in: &formula)
            try add(unit, multipliedBy: count, to: &atoms)
        }
        if let closing { throw EquationError.invalidFormula(String(closing)) }
        return atoms
    }

    private static func consumeNumber(in formula: inout Substring) throws -> Int64 {
        let digits = formula.prefix(while: \.isASCIIDigit)
        guard !digits.isEmpty else { return 1 }
        guard let count = Int64(digits), (1...10_000).contains(count) else { throw EquationError.invalidCount }
        formula = formula.dropFirst(digits.count)
        return count
    }

    private static func add(
        _ source: [String: Int64],
        multipliedBy count: Int64,
        to result: inout [String: Int64]
    ) throws {
        for (symbol, value) in source {
            let expanded = try CheckedInteger.multiply(value, count)
            result[symbol] = try CheckedInteger.add(result[symbol, default: 0], expanded)
        }
    }

    private static func displayFormula(_ formula: Substring) -> String {
        var output = ""
        var followsPoint = false
        for character in formula {
            if character == "·" || character == "." || character == "*" {
                output.append("·")
                followsPoint = true
            } else if character.isASCIIDigit, let digit = character.wholeNumberValue {
                output.append(followsPoint ? character : subscripts[digit])
            } else {
                output.append(character)
                followsPoint = false
            }
        }
        return output
    }

    private static func displayCharge(_ charge: Int64) -> String {
        guard charge != 0 else { return "" }
        let magnitude = abs(charge)
        let digits = magnitude == 1 ? "" : String(String(magnitude).compactMap {
            $0.wholeNumberValue.map { superscripts[$0] }
        })
        return digits + (charge > 0 ? "⁺" : "⁻")
    }
}

private extension Character {
    var isASCIIDigit: Bool { asciiValue.map { (48...57).contains($0) } ?? false }
}
