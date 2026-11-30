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
    public let trace: BalanceTrace
}


public struct BalanceTrace: Equatable, Sendable {
    public enum RowOperation: Equatable, Sendable {
        case swap(first: Int, second: Int)
        case divide(row: Int, divisor: String)
        case subtract(target: Int, source: Int, multiplier: String)
    }

    public struct Step: Equatable, Sendable {
        public let operation: RowOperation
        public let affectedRow: [String]
    }

    public let labels: [String]
    public let initial: [[String]]
    public let reduced: [[String]]
    public let steps: [Step]
    public let freeColumns: [Int]
}

public enum EquationBalancer {
    public static func balance(_ input: String) throws -> BalancedEquation {
        do {
            return try balanceWithDiagnostics(input)
        } catch let error as EquationInputError {
            throw error.reason
        }
    }

    public static func balanceWithDiagnostics(_ input: String) throws -> BalancedEquation {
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
        let reduction = try reduce(matrix, columnCount: species.count, labels: labels)
        let coefficients = try positiveNullVector(reduction, columnCount: species.count)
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
            conservation: conservation,
            trace: reduction.trace
        )
    }

    private struct Reduction {
        let matrix: [[Rational]]
        let pivots: [Int]
        let trace: BalanceTrace
    }

    private static func reduce(
        _ input: [[Rational]],
        columnCount: Int,
        labels: [String]
    ) throws -> Reduction {
        var matrix = input
        var pivots: [Int] = []
        var steps: [BalanceTrace.Step] = []
        for column in 0..<columnCount {
            let pivotRow = pivots.count
            guard let pivot = (pivotRow..<matrix.count).first(where: { !matrix[$0][column].isZero }) else {
                continue
            }
            if pivot != pivotRow {
                matrix.swapAt(pivotRow, pivot)
                steps.append(.init(
                    operation: .swap(first: pivotRow, second: pivot),
                    affectedRow: matrix[pivotRow].map(\.description)
                ))
            }
            let divisor = matrix[pivotRow][column]
            if divisor != .one {
                for entry in column..<columnCount {
                    matrix[pivotRow][entry] = try matrix[pivotRow][entry].divided(by: divisor)
                }
                steps.append(.init(
                    operation: .divide(row: pivotRow, divisor: divisor.description),
                    affectedRow: matrix[pivotRow].map(\.description)
                ))
            }
            for row in matrix.indices where row != pivotRow && !matrix[row][column].isZero {
                let factor = matrix[row][column]
                for entry in column..<columnCount {
                    let product = try factor.multiplied(by: matrix[pivotRow][entry])
                    matrix[row][entry] = try matrix[row][entry].subtracting(product)
                }
                steps.append(.init(
                    operation: .subtract(target: row, source: pivotRow, multiplier: factor.description),
                    affectedRow: matrix[row].map(\.description)
                ))
            }
            pivots.append(column)
        }

        let trace = BalanceTrace(
            labels: labels,
            initial: input.map { $0.map(\.description) },
            reduced: matrix.map { $0.map(\.description) },
            steps: steps,
            freeColumns: (0..<columnCount).filter { !pivots.contains($0) }
        )
        return Reduction(matrix: matrix, pivots: pivots, trace: trace)
    }

    private static func positiveNullVector(_ reduction: Reduction, columnCount: Int) throws -> [Int64] {
        let free = reduction.trace.freeColumns
        guard !free.isEmpty else { throw EquationError.noPositiveSolution }
        let pivotRows = reduction.pivots.indices.map { row in
            free.enumerated().compactMap { index, column in
                let entry = reduction.matrix[row][column]
                return entry.isZero ? nil : (index, entry)
            }
        }
        guard !pivotRows.contains(where: { $0.allSatisfy { $0.1.numerator >= 0 } }) else {
            throw EquationError.noPositiveSolution
        }

        func ratios(_ values: [Int64]) throws -> [Rational] {
            let parameters = try values.map { try Rational($0) }
            var result = Array(repeating: Rational.one, count: columnCount)
            for (column, parameter) in zip(free, parameters) {
                result[column] = parameter
            }
            for (row, column) in reduction.pivots.enumerated() {
                var ratio = try Rational(0)
                for (index, entry) in pivotRows[row] {
                    ratio = try ratio.subtracting(entry.multiplied(by: parameters[index]))
                }
                result[column] = ratio
            }
            return result
        }

        if free.count == 1 {
            let result = try ratios([1])
            guard result.allSatisfy({ $0.numerator > 0 }) else { throw EquationError.noPositiveSolution }
            return try primitiveIntegers(result)
        }

        // Every integer solution has integer free coefficients. Enumerate their positive
        // compositions by sum. Each pivot adds at least one to the final coefficient sum.
        let maximumFreeSum: Int64 = 512
        let pivotMinimum = Int64(reduction.pivots.count)
        var remainingNodes = 24_000
        var candidate = Array(repeating: Int64(1), count: free.count)
        var best: (coefficients: [Int64], total: Int64)?

        func visit(index: Int, remaining: Int64) throws {
            guard remainingNodes > 0 else { throw EquationError.minimumSearchLimit }
            remainingNodes -= 1
            let subsequent = candidate.count - index - 1
            if subsequent > 0 {
                for value in 1...(remaining - Int64(subsequent)) {
                    candidate[index] = value
                    try visit(index: index + 1, remaining: remaining - value)
                }
                return
            }
            candidate[index] = remaining
            let result = try ratios(candidate)
            guard result.allSatisfy({ $0.numerator > 0 && $0.denominator == 1 }) else { return }
            let coefficients = result.map(\.numerator)
            let total = try coefficients.reduce(0, CheckedInteger.add)
            if let current = best,
               total > current.total || (total == current.total && !coefficients.lexicographicallyPrecedes(current.coefficients)) {
                return
            }
            best = (coefficients, total)
        }

        for sum in Int64(free.count)...maximumFreeSum {
            try visit(index: 0, remaining: sum)
            if let best, sum >= best.total - pivotMinimum {
                return best.coefficients
            }
        }
        throw EquationError.minimumSearchLimit
    }

    private static func primitiveIntegers(_ ratios: [Rational]) throws -> [Int64] {
        let denominator = try ratios.reduce(Int64(1)) { result, fraction in
            try CheckedInteger.multiply(
                result / CheckedInteger.gcd(result, fraction.denominator),
                fraction.denominator
            )
        }
        let integers = try ratios.map {
            try CheckedInteger.multiply($0.numerator, denominator / $0.denominator)
        }
        let gcd = integers.reduce(Int64(0), CheckedInteger.gcd)
        return integers.map { $0 / gcd }
    }
}

private struct Rational: Equatable, CustomStringConvertible {
    let numerator: Int64
    let denominator: Int64
    var isZero: Bool { numerator == 0 }
    var description: String { denominator == 1 ? String(numerator) : "\(numerator)/\(denominator)" }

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
