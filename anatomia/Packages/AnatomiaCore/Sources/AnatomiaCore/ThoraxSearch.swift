import Foundation

public struct ThoraxSearchResult: Identifiable, Sendable {
    public let structure: ThoraxStructure
    public let projection: ThoraxProjection

    public var id: Int { structure.id }
}

public enum ThoraxSearch {
    public static func results(_ query: String, preferring projection: ThoraxProjection) -> [ThoraxSearchResult] {
        let query = folded(query.trimmingCharacters(in: .whitespacesAndNewlines))
        let codeQuery = query.filter { $0.isLetter || $0.isNumber }
        let views = [projection] + ThoraxProjection.allCases.filter { $0 != projection }
        var seen = Set<Int>()
        let results = views.flatMap { view in
            ThoraxAtlas.view(view).structures.compactMap { structure in
                seen.insert(structure.id).inserted ? ThoraxSearchResult(structure: structure, projection: view) : nil
            }
        }
        guard !query.isEmpty else { return results }

        return results.compactMap { result -> (result: ThoraxSearchResult, rank: Int)? in
            let number = String(result.id)
            if codeQuery == number || codeQuery == "ta2" + number { return (result, 0) }
            let names = [result.structure.chinese, result.structure.english, result.structure.latin].map(folded)
            if names.contains(query) { return (result, 1) }
            if names.contains(where: { $0.hasPrefix(query) }) { return (result, 2) }
            if names.contains(where: { $0.contains(query) }) { return (result, 3) }
            return nil
        }
        .sorted { ($0.rank, $0.result.id) < ($1.rank, $1.result.id) }
        .map(\.result)
    }

    private static func folded(_ name: String) -> String {
        name.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }
}
