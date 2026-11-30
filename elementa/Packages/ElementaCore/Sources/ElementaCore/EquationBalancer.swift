public struct BalancedEquation: Equatable, Sendable {
    public struct Term: Equatable, Sendable {
        public let species: ReactionSpecies
        public let coefficient: Int64
    }

    public struct Conservation: Equatable, Identifiable, Sendable {
        public let symbol: String
        public let reactants: Int64
        public let products: Int64
        public var id: String { symbol }
    }

    public let reactants: [Term]
    public let products: [Term]
    public let conservation: [Conservation]
}

public enum EquationBalancer {
    public static func balance(_ input: String) throws -> BalancedEquation {
        let equation = try FormulaParser.equation(input)
        let species = equation.reactants + equation.products
        let symbols = Set(species.flatMap { $0.atoms.keys }).sorted()
        var quantities = symbols.map { symbol in species.map { $0.atoms[symbol, default: 0] } }
        var labels = symbols
        if species.contains(where: { $0.charge != 0 }) {
            quantities.append(species.map(\.charge))
            labels.append("q")
        }
        let pivotBoundary = equation.reactants.count
        let matrix = try quantities.map { row in
            try row.enumerated().map { index, count in
                try Rational(index < pivotBoundary ? count : -count)
            }
        }
        let coefficients = try positiveNullVector(matrix, columnCount: species.count)
        let terms = zip(species, coefficients).map { BalancedEquation.Term(species: $0, coefficient: $1) }
        let conservation = try zip(labels, quantities).map { symbol, row in
            let weighted = try zip(row, coefficients).map(CheckedInteger.multiply)
            let left = try weighted.prefix(pivotBoundary).reduce(0, CheckedInteger.add)
            let right = try weighted.dropFirst(pivotBoundary).reduce(0, CheckedInteger.add)
            guard left == right else { throw EquationError.noPositiveSolution }
            return BalancedEquation.Conservation(symbol: symbol, reactants: left, products: right)
        }
        return BalancedEquation(
            reactants: Array(terms.prefix(pivotBoundary)),
            products: Array(terms.dropFirst(pivotBoundary)),
            conservation: conservation
        )
    }

    private static func positiveNullVector(_ input: [[Rational]], columnCount: Int) throws -> [Int64] {
        var matrix = input
        var pivots: [Int] = []
        for column in 0..<columnCount {
            let pivotRow = pivots.count
            guard let pivot = (pivotRow..<matrix.count).first(where: { !matrix[$0][column].isZero }) else {
                continue
            }
            matrix.swapAt(pivotRow, pivot)
            let divisor = matrix[pivotRow][column]
            for entry in column..<columnCount {
                matrix[pivotRow][entry] = try matrix[pivotRow][entry].divided(by: divisor)
            }
            for row in matrix.indices where row != pivotRow && !matrix[row][column].isZero {
                let factor = matrix[row][column]
                for entry in column..<columnCount {
                    let product = try factor.multiplied(by: matrix[pivotRow][entry])
                    matrix[row][entry] = try matrix[row][entry].subtracting(product)
                }
            }
            pivots.append(column)
        }

        let freeColumns = (0..<columnCount).filter { !pivots.contains($0) }
        guard let free = freeColumns.first else { throw EquationError.noPositiveSolution }
        guard freeColumns.count == 1 else { throw EquationError.multipleFreeVariables }
        var ratios = Array(repeating: Rational.one, count: columnCount)
        for (row, column) in pivots.enumerated() {
            let value = matrix[row][free]
            guard value.numerator < 0 else { throw EquationError.noPositiveSolution }
            ratios[column] = try Rational(-value.numerator, value.denominator)
        }
        let denominator = try ratios.reduce(Int64(1)) { result, fraction in
            try CheckedInteger.multiply(
                result / CheckedInteger.gcd(result, fraction.denominator),
                fraction.denominator
            )
        }
        return try ratios.map {
            try CheckedInteger.multiply($0.numerator, denominator / $0.denominator)
        }
    }
}

private struct Rational {
    let numerator: Int64
    let denominator: Int64
    var isZero: Bool { numerator == 0 }

    static let one = Rational(reducedNumerator: 1, denominator: 1)

    init(_ numerator: Int64, _ denominator: Int64 = 1) throws {
        guard denominator != 0, numerator != .min, denominator != .min else {
            throw EquationError.arithmeticOverflow
        }
        let gcd = CheckedInteger.gcd(abs(numerator), abs(denominator))
        self.numerator = (numerator / gcd) * (denominator < 0 ? -1 : 1)
        self.denominator = abs(denominator) / gcd
    }

    private init(reducedNumerator: Int64, denominator: Int64) {
        self.numerator = reducedNumerator
        self.denominator = denominator
    }

    func multiplied(by other: Self) throws -> Self {
        let first = CheckedInteger.gcd(abs(numerator), other.denominator)
        let second = CheckedInteger.gcd(abs(other.numerator), denominator)
        return try Self(
            CheckedInteger.multiply(numerator / first, other.numerator / second),
            CheckedInteger.multiply(denominator / second, other.denominator / first)
        )
    }

    func divided(by other: Self) throws -> Self {
        try multiplied(by: Self(other.denominator, other.numerator))
    }

    func subtracting(_ other: Self) throws -> Self {
        let shared = CheckedInteger.gcd(denominator, other.denominator)
        let left = try CheckedInteger.multiply(numerator, other.denominator / shared)
        let right = try CheckedInteger.multiply(-other.numerator, denominator / shared)
        return try Self(
            CheckedInteger.add(left, right),
            CheckedInteger.multiply(denominator / shared, other.denominator)
        )
    }
}

enum CheckedInteger {
    static func gcd(_ a: Int64, _ b: Int64) -> Int64 {
        var first = a
        var second = b
        while second != 0 {
            (first, second) = (second, first % second)
        }
        return first
    }

    static func multiply(_ first: Int64, _ second: Int64) throws -> Int64 {
        let (value, overflow) = first.multipliedReportingOverflow(by: second)
        guard !overflow else { throw EquationError.arithmeticOverflow }
        return value
    }

    static func add(_ first: Int64, _ second: Int64) throws -> Int64 {
        let (value, overflow) = first.addingReportingOverflow(second)
        guard !overflow else { throw EquationError.arithmeticOverflow }
        return value
    }
}
