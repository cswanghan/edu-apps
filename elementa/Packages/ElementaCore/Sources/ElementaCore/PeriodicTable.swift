import Foundation

public struct ChemicalElement: Codable, Identifiable, Equatable, Sendable {
    public let atomicNumber: Int
    public let symbol: String
    public let name: String
    public let chineseName: String?
    public let atomicWeight: String
    public let family: String
    public let standardAtomicWeight: String?
    public let standardState: String?
    public let electronConfiguration: String?
    public let oxidationStates: String?
    public let electronegativity: Double?
    public let atomicRadius: Double?
    public let ionizationEnergy: Double?
    public let meltingPoint: Double?
    public let boilingPoint: Double?
    public let row: Int
    public let column: Int

    public var id: Int { atomicNumber }
}

public enum PeriodicTable {
    public static let elements = (try? ElementaContent.load([ChemicalElement].self, resource: "elements_118")) ?? []

    public static let symbols = Set(elements.map(\.symbol))

    public static func search(_ query: String) -> [ChemicalElement] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return elements }
        if let atomicNumber = Int(query) {
            return elements.filter { $0.atomicNumber == atomicNumber }
        }
        return elements.filter {
            $0.symbol.localizedCaseInsensitiveContains(query)
                || $0.name.localizedCaseInsensitiveContains(query)
                || $0.chineseName?.contains(query) == true
        }
    }
}
