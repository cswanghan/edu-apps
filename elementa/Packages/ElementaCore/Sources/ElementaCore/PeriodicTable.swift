import Foundation

public struct ChemicalElement: Codable, Identifiable, Equatable, Sendable {
    public let atomicNumber: Int
    public let symbol: String
    public let name: String
    public let chineseName: String?
    public let atomicWeight: String
    public let family: String
    public let row: Int
    public let column: Int

    public var id: Int { atomicNumber }
}

public enum PeriodicTable {
    public static let elements: [ChemicalElement] = {
        guard let url = Bundle.module.url(forResource: "elements_118", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let elements = try? JSONDecoder().decode([ChemicalElement].self, from: data)
        else { return [] }
        return elements
    }()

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
