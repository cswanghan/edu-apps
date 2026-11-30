import Foundation

public struct SolubilityMatrix: Decodable, Equatable, Sendable {
    public struct Ion: Decodable, Equatable, Identifiable, Sendable {
        public let display: String
        public let formula: String
        public let magnitude: Int
        public var id: String { display }
    }

    public enum Rating: String, Codable, Equatable, Sendable {
        case soluble
        case sparinglySoluble
        case insoluble
        case decomposes
        case unknown
    }

    public struct Compound: Equatable, Sendable {
        public let formula: String
        public let rating: Rating
    }

    public let cations: [Ion]
    public let anions: [Ion]
    private let rows: [[Rating]]

    public static let standard = try? ElementaContent.load(Self.self, resource: "solubility_v1")

    public func compound(cation: Int, anion: Int) -> Compound? {
        guard cations.indices.contains(cation), anions.indices.contains(anion),
              rows.indices.contains(cation), rows[cation].indices.contains(anion)
        else { return nil }

        let positive = cations[cation]
        let negative = anions[anion]
        let gcd = Int(CheckedInteger.gcd(Int64(positive.magnitude), Int64(negative.magnitude)))
        let positiveCount = negative.magnitude / gcd
        let negativeCount = positive.magnitude / gcd
        let formula = group(positive.formula, count: positiveCount) + group(negative.formula, count: negativeCount)
        let display = (try? ReactionSpecies.parse(formula).formula) ?? formula
        return Compound(formula: display, rating: rows[cation][anion])
    }

    private func group(_ formula: String, count: Int) -> String {
        guard count > 1 else { return formula }
        let parsed = try? ReactionSpecies.parse(formula)
        let singleElement = parsed?.atoms.count == 1 && parsed?.atoms.values.first == 1
        return singleElement ? formula + String(count) : "(" + formula + ")" + String(count)
    }
}

public enum PhenomenonDetector {
    public enum State: String, Equatable, Sendable {
        case likelySolid
        case gas
    }

    public struct Observation: Equatable, Identifiable, Sendable {
        public let formula: String
        public let state: State
        public let colorKey: String?
        public var id: String { formula }
    }

    private static let gas = Set(["H₂", "O₂", "N₂", "CO₂", "CO", "NH₃", "SO₂", "Cl₂", "H₂S"])
    private static let colors = [
        "AgCl": "white", "AgBr": "cream", "AgI": "yellow", "BaSO₄": "white", "CaCO₃": "white",
        "Fe(OH)₃": "brown", "Cu(OH)₂": "blue", "Mg(OH)₂": "white", "Al(OH)₃": "white",
        "PbI₂": "yellow", "SrSO₄": "white",
    ]
    private static let insoluble: Set<String> = {
        guard let matrix = SolubilityMatrix.standard else { return [] }
        return Set(matrix.cations.indices.flatMap { cation in
            matrix.anions.indices.compactMap { anion -> String? in
                guard let compound = matrix.compound(cation: cation, anion: anion), compound.rating == .insoluble
                else { return nil }
                return compound.formula
            }
        })
    }()

    public static func observe(_ products: [BalancedEquation.Term]) -> [Observation] {
        var seen: Set<String> = []
        return products.compactMap { term in
            let species = term.species
            let suffix = species.phase?.rawValue ?? ""
            let formula = String(species.formula.dropLast(suffix.count))
            guard species.charge == 0, seen.insert(formula).inserted else { return nil }
            switch species.phase {
            case .gas, .gasEvolution:
                return Observation(formula: formula, state: .gas, colorKey: nil)
            case .precipitate:
                return Observation(formula: formula, state: .likelySolid, colorKey: colors[formula])
            case .aqueous, .liquid:
                return nil
            case .solid, nil:
                if insoluble.contains(formula) {
                    return Observation(formula: formula, state: .likelySolid, colorKey: colors[formula])
                }
                if species.phase == nil && gas.contains(formula) {
                    return Observation(formula: formula, state: .gas, colorKey: nil)
                }
                return nil
            }
        }
    }
}
