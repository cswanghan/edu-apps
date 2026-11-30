import Foundation

public enum ChemicalCalculationError: Error, Equatable, Sendable {
    case invalidQuantity
    case missingStandardWeight(String)
    case notMolecularMatter
}

public enum MolarMassCalculator {
    public enum QuantityUnit: String, CaseIterable, Sendable {
        case grams = "g"
        case moles = "mol"
    }

    public struct Contribution: Equatable, Identifiable, Sendable {
        public let symbol: String
        public let atomCount: Int64
        public let gramsPerMole: Double
        public let massFraction: Double
        public var id: String { symbol }
    }

    public struct Result: Equatable, Sendable {
        public let formula: String
        public let gramsPerMole: Double
        public let contributions: [Contribution]

        public func convert(_ quantity: Double, from unit: QuantityUnit) throws -> Double {
            let value = unit == .grams ? quantity / gramsPerMole : quantity * gramsPerMole
            guard quantity >= 0, value.isFinite else { throw ChemicalCalculationError.invalidQuantity }
            return value
        }
    }

    private static let weights = Dictionary(uniqueKeysWithValues: PeriodicTable.elements.compactMap { element -> (String, Double)? in
        guard let text = element.standardAtomicWeight, let value = Double(text) else { return nil }
        return (element.symbol, value)
    })

    public static func calculate(_ formula: String) throws -> Result {
        let species = try ReactionSpecies.parse(formula)
        guard !species.atoms.isEmpty else { throw ChemicalCalculationError.notMolecularMatter }
        let masses = try species.atoms.sorted { $0.key < $1.key }.map { symbol, count in
            guard let weight = weights[symbol] else {
                throw ChemicalCalculationError.missingStandardWeight(symbol)
            }
            return (symbol: symbol, count: count, mass: weight * Double(count))
        }
        let sum = masses.reduce(0) { $0 + $1.mass }
        return Result(formula: species.formula, gramsPerMole: sum, contributions: masses.map {
            Contribution(symbol: $0.symbol, atomCount: $0.count, gramsPerMole: $0.mass, massFraction: $0.mass / sum)
        })
    }
}

public enum SolutionCalculator {
    public enum VolumeUnit: String, CaseIterable, Sendable {
        case liter = "L"
        case milliliter = "mL"

        public func liters(_ quantity: Double) -> Double {
            self == .liter ? quantity : quantity / 1_000
        }
    }

    public enum DilutionField: String, CaseIterable, Sendable {
        case initialConcentration
        case initialVolume
        case finalConcentration
        case finalVolume
    }

    public static func molarity(moles: Double, volume: Double, unit: VolumeUnit) throws -> Double {
        try ratio(moles, unit.liters(volume))
    }

    /// Solve c₁V₁ = c₂V₂. Both volumes must use the same unit.
    public static func dilution(
        solving field: DilutionField,
        initialConcentration: Double,
        initialVolume: Double,
        finalConcentration: Double,
        finalVolume: Double
    ) throws -> Double {
        switch field {
        case .initialConcentration:
            try ratio(product(finalConcentration, finalVolume), initialVolume)
        case .initialVolume:
            try ratio(product(finalConcentration, finalVolume), initialConcentration)
        case .finalConcentration:
            try ratio(product(initialConcentration, initialVolume), finalVolume)
        case .finalVolume:
            try ratio(product(initialConcentration, initialVolume), finalConcentration)
        }
    }

    /// Ideal aqueous solutions at 25 °C. A strong electrolyte is assumed fully dissociated.
    public static func strongPH(concentration: Double, isAcid: Bool, equivalents: Int = 1) throws -> Double {
        guard (1...3).contains(equivalents) else { throw ChemicalCalculationError.invalidQuantity }
        let ionic = try product(concentration, Double(equivalents))
        let ion = ionic / 2 + hypot(ionic / 2, 1e-7)
        let value = -log10(ion)
        return isAcid ? value : 14 - value
    }

    /// Resolve the monoprotic mass-balance and charge-balance equations with water autoionization.
    public static func weakPH(concentration: Double, dissociationConstant: Double, isAcid: Bool) throws -> Double {
        guard concentration.isFinite, concentration >= 0,
              dissociationConstant.isFinite, dissociationConstant > 0
        else { throw ChemicalCalculationError.invalidQuantity }

        var lower = -7.0
        var upper = max(lower, log10(concentration + 1e-7))
        for _ in 0..<72 {
            let midpoint = (lower + upper) / 2
            let ion = pow(10, midpoint)
            let dissociated = concentration / (1 + ion / dissociationConstant)
            if ion - 1e-14 / ion > dissociated {
                upper = midpoint
            } else {
                lower = midpoint
            }
        }
        let value = -(lower + upper) / 2
        return isAcid ? value : 14 - value
    }

    private static func product(_ lhs: Double, _ rhs: Double) throws -> Double {
        let value = lhs * rhs
        guard lhs >= 0, rhs >= 0, value.isFinite else { throw ChemicalCalculationError.invalidQuantity }
        return value
    }

    private static func ratio(_ numerator: Double, _ denominator: Double) throws -> Double {
        let value = numerator / denominator
        guard numerator >= 0, denominator > 0, denominator.isFinite, value.isFinite else {
            throw ChemicalCalculationError.invalidQuantity
        }
        return value
    }
}
