import EduContent
import Foundation

public struct HistoricalEra: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let title: ExhibitText
    public let startYear: Int
    public let endYear: Int
    public let isFreeTier: Bool

    public var years: ClosedRange<Int> { startYear...endYear }

    public static let catalog = (
        try? BundleContentLoader.load([HistoricalEra].self, resource: "eras_v1", bundle: .module)
    ) ?? []

    public static func containing(_ year: Int) -> HistoricalEra? {
        catalog.first { $0.years.contains(year) }
    }
}

public struct HistoryReference: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let title: ExhibitText
    public let url: URL

    static let byID: [String: HistoryReference] = {
        let sources = (
            try? BundleContentLoader.load([HistoryReference].self, resource: "references_v1", bundle: .module)
        ) ?? []
        return Dictionary(sources.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }()
}
