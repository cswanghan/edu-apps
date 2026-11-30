import Foundation

public enum EquationError: Error, Equatable, Sendable {
    case missingArrow
    case emptySide
    case invalidFormula(String)
    case unknownElement(String)
    case invalidCount
    case tooComplex
    case noPositiveSolution
    case minimumSearchLimit
    case arithmeticOverflow
}

public struct EquationInputError: Error, Equatable, Sendable {
    public let reason: EquationError
    /// Zero-based offset in the original input's Swift Characters. The end offset marks a missing token.
    public let position: Int

    public init(reason: EquationError, position: Int) {
        self.reason = reason
        self.position = position
    }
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
        do {
            return try parseWithDiagnostics(input)
        } catch let error as EquationInputError {
            throw error.reason
        }
    }

    public static func parseWithDiagnostics(_ input: String) throws -> Self {
        try FormulaParser.singleSpecies(input)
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
    private struct Token {
        let value: Character
        let sourceOffset: Int
    }

    private typealias Tokens = ArraySlice<Token>
    private static let subscripts = Array("₀₁₂₃₄₅₆₇₈₉")
    private static let superscripts = Array("⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻")
    private static let asciiCharge = Array("0123456789+-")
    private static let phases = ["(aq)", "(s)", "(l)", "(g)", "↓", "↑"]
    private static let arrows = ["<=>", "-->", "===", "->", "==", "⇌", "="].map(Array.init)
    private static let brackets: [Character: Character] = ["(": ")", "[": "]", "{": "}"]
    private static let inputLimit = 512
    private static let speciesLimit = 16

    static func equation(_ input: String) throws -> ParsedEquation {
        let (tokens, inputEnd) = try tokenize(input, normalizeArrows: true)
        let arrowIndices = tokens.indices.filter { tokens[$0].value == "→" }
        guard let arrow = arrowIndices.first else { throw diagnostic(.missingArrow, inputEnd) }
        if arrowIndices.count > 1 { throw diagnostic(.missingArrow, tokens[arrowIndices[1]].sourceOffset) }
        guard arrow > 0 else { throw diagnostic(.emptySide, tokens[arrow].sourceOffset) }
        guard arrow + 1 < tokens.count else { throw diagnostic(.emptySide, inputEnd) }

        let reactants = try terms(tokens[..<arrow], maximum: speciesLimit)
        let products = try terms(tokens[(arrow + 1)...], maximum: speciesLimit - reactants.count)
        return ParsedEquation(reactants: reactants, products: products)
    }

    static func singleSpecies(_ input: String) throws -> ReactionSpecies {
        let (tokens, inputEnd) = try tokenize(input, normalizeArrows: false)
        return try species(tokens[...], endFallback: inputEnd)
    }

    private static func tokenize(_ input: String, normalizeArrows: Bool) throws -> ([Token], Int) {
        let characters = Array(input.prefix(inputLimit + 1))
        guard characters.count <= inputLimit else { throw diagnostic(.tooComplex, inputLimit) }
        var tokens: [Token] = []
        var inSuperscript = false
        var index = 0
        while index < characters.count {
            let character = characters[index]
            if normalizeArrows, let arrow = arrows.first(where: { characters[index...].starts(with: $0) }) {
                tokens.append(Token(value: "→", sourceOffset: index))
                inSuperscript = false
                index += arrow.count
                continue
            }
            if let superscript = superscripts.firstIndex(of: character) {
                if !inSuperscript { tokens.append(Token(value: "^", sourceOffset: index)) }
                tokens.append(Token(value: asciiCharge[superscript], sourceOffset: index))
                inSuperscript = true
            } else if !character.isWhitespace {
                let value = subscripts.firstIndex(of: character).map { Character(String($0)) } ?? character
                tokens.append(Token(value: value, sourceOffset: index))
                inSuperscript = false
            }
            index += 1
        }
        return (tokens, characters.count)
    }

    private static func terms(_ side: Tokens, maximum: Int) throws -> [ReactionSpecies] {
        var start = side.startIndex
        var result: [ReactionSpecies] = []

        func append(until end: Int, boundary: Int) throws {
            let term = side[start..<end]
            guard result.count < maximum else { throw diagnostic(.tooComplex, term.first?.sourceOffset ?? boundary) }
            result.append(try species(term, endFallback: boundary))
        }

        for index in side.indices where side[index].value == "+" {
            let pending = side[start..<index]
            let followsCharge = pending.last(where: { !$0.value.isASCIIDigit })?.value == "^"
            let remaining = side[(index + 1)...]
            let nextIsPlus = remaining.first?.value == "+"
            let beforePhase = phases.contains { phase in remaining.prefix(phase.count).map(\.value).elementsEqual(phase) }
            if !followsCharge && !remaining.isEmpty && !nextIsPlus && !beforePhase {
                try append(until: index, boundary: side[index].sourceOffset)
                start = index + 1
            }
        }
        try append(until: side.endIndex, boundary: side.last.map { $0.sourceOffset + 1 } ?? 0)
        return result
    }

    private static func species(_ term: Tokens, endFallback: Int) throws -> ReactionSpecies {
        var source = term
        _ = try consumeNumber(in: &source)
        let formulaStart = source.first?.sourceOffset ?? term.last.map { $0.sourceOffset + 1 } ?? endFallback
        let phase = phases.first { phase in source.suffix(phase.count).map(\.value).elementsEqual(phase) } ?? ""
        source = source.dropLast(phase.count)
        let state = ReactionSpecies.Phase(rawValue: phase)
        let charge = try consumeCharge(in: &source)
        guard let last = source.last else {
            throw diagnostic(.invalidFormula(String(term.map(\.value))), formulaStart)
        }

        let formula = displayFormula(source) + displayCharge(charge) + phase
        if source.map(\.value).elementsEqual("e"), charge == -1 {
            return ReactionSpecies(formula: formula, atoms: [:], charge: charge, phase: state)
        }

        var total: [String: Int64] = [:]
        var start = source.startIndex
        let separators = source.indices.filter { isHydrateSeparator(source[$0].value) } + [source.endIndex]
        for end in separators {
            var fragment = source[start..<end]
            let expectedEnd = fragment.last.map { $0.sourceOffset + 1 }
                ?? (end < source.endIndex ? source[end].sourceOffset : last.sourceOffset + 1)
            let componentStart = fragment.first?.sourceOffset ?? expectedEnd
            let multiplier = start == source.startIndex ? 1 : try consumeNumber(in: &fragment)
            let atoms = try group(in: &fragment, expectedEnd: expectedEnd)
            guard !atoms.isEmpty else {
                throw diagnostic(.invalidFormula(String(term.map(\.value))), expectedEnd)
            }
            try add(atoms, multipliedBy: multiplier, to: &total, at: componentStart)
            start = end + 1
        }
        return ReactionSpecies(formula: formula, atoms: total, charge: charge, phase: state)
    }

    private static func consumeCharge(in formula: inout Tokens) throws -> Int64 {
        guard let sign = formula.last?.value, sign == "+" || sign == "-" else { return 0 }
        formula = formula.dropLast()
        var magnitude: Int64 = 1
        if let caret = formula.lastIndex(where: { $0.value == "^" }) {
            var explicit = formula[(caret + 1)...]
            magnitude = try consumeNumber(in: &explicit)
            if let unexpected = explicit.first {
                throw diagnostic(.invalidFormula(String(unexpected.value)), unexpected.sourceOffset)
            }
            formula = formula[..<caret]
        } else {
            let digits = formula.reversed().prefix(while: { $0.value.isASCIIDigit })
            let proposedElement = formula.dropLast(digits.count)
            if !digits.isEmpty, PeriodicTable.symbols.contains(String(proposedElement.map(\.value))) {
                var explicit = formula.suffix(digits.count)
                magnitude = try consumeNumber(in: &explicit)
                formula = proposedElement
            }
        }
        return sign == "+" ? magnitude : -magnitude
    }

    private static func group(
        in formula: inout Tokens,
        expectedEnd: Int,
        closing: Character? = nil,
        depth: Int = 0
    ) throws -> [String: Int64] {
        var atoms: [String: Int64] = [:]
        while let token = formula.popFirst() {
            if token.value == closing { return atoms }
            let unit: [String: Int64]
            if let bracket = brackets[token.value] {
                guard depth < 16 else { throw diagnostic(.tooComplex, token.sourceOffset) }
                unit = try group(in: &formula, expectedEnd: expectedEnd, closing: bracket, depth: depth + 1)
                guard !unit.isEmpty else { throw diagnostic(.invalidFormula(String(token.value)), token.sourceOffset) }
            } else {
                guard ("A"..."Z").contains(token.value) else {
                    throw diagnostic(.invalidFormula(String(token.value)), token.sourceOffset)
                }
                var symbol = String(token.value)
                if let lowercase = formula.first?.value, ("a"..."z").contains(lowercase) {
                    symbol.append(lowercase)
                    formula = formula.dropFirst()
                }
                guard PeriodicTable.symbols.contains(symbol) else {
                    throw diagnostic(.unknownElement(symbol), token.sourceOffset)
                }
                unit = [symbol: 1]
            }
            let countPosition = formula.first.flatMap { $0.value.isASCIIDigit ? $0.sourceOffset : nil } ?? token.sourceOffset
            let count = try consumeNumber(in: &formula)
            try add(unit, multipliedBy: count, to: &atoms, at: countPosition)
        }
        if let closing { throw diagnostic(.invalidFormula(String(closing)), expectedEnd) }
        return atoms
    }

    private static func consumeNumber(in formula: inout Tokens) throws -> Int64 {
        let digits = formula.prefix(while: { $0.value.isASCIIDigit })
        guard let first = digits.first else { return 1 }
        guard let count = Int64(String(digits.map(\.value))), (1...10_000).contains(count) else {
            throw diagnostic(.invalidCount, first.sourceOffset)
        }
        formula = formula.dropFirst(digits.count)
        return count
    }

    private static func add(
        _ source: [String: Int64],
        multipliedBy count: Int64,
        to result: inout [String: Int64],
        at position: Int
    ) throws {
        do {
            for (symbol, value) in source {
                let expanded = try CheckedInteger.multiply(value, count)
                result[symbol] = try CheckedInteger.add(result[symbol, default: 0], expanded)
            }
        } catch let reason as EquationError {
            throw diagnostic(reason, position)
        }
    }

    private static func displayFormula(_ formula: Tokens) -> String {
        var output = ""
        var followsPoint = false
        for token in formula {
            let character = token.value
            if isHydrateSeparator(character) {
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
        let digits = abs(charge) == 1 ? "" : String(String(abs(charge)).compactMap {
            $0.wholeNumberValue.map { superscripts[$0] }
        })
        return digits + (charge > 0 ? "⁺" : "⁻")
    }

    private static func diagnostic(_ reason: EquationError, _ position: Int) -> EquationInputError {
        EquationInputError(reason: reason, position: position)
    }

    private static func isHydrateSeparator(_ character: Character) -> Bool {
        character == "·" || character == "." || character == "*"
    }
}

private extension Character {
    var isASCIIDigit: Bool { asciiValue.map { (48...57).contains($0) } ?? false }
}
