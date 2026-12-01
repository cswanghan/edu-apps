import EduContent
import Foundation

public struct ExhibitText: Codable, Equatable, Sendable {
    public let english: String
    public let chinese: String

    public init(_ english: String, _ chinese: String) {
        self.english = english
        self.chinese = chinese
    }
}

public struct ExhibitPoint: Equatable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public init(longitude: Double, latitude: Double) {
        x = (longitude + 180) / 360
        y = (70 - latitude) / 130
    }
}

public enum HistoricalTrack: String, Codable, CaseIterable, Sendable {
    case world, china
}

public struct HistoricalEvent: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public let year: Int
    public let track: HistoricalTrack
    public let title: ExhibitText
    public let place: ExhibitText
    public let longitude: Double
    public let latitude: Double
    public let context: ExhibitText
    public let event: ExhibitText
    public let consequence: ExhibitText
    public var approximate: Bool? = nil
    public var referenceIDs: [String]? = nil

    public var references: [HistoryReference] {
        (referenceIDs ?? []).compactMap { HistoryReference.byID[$0] }
    }

    public var point: ExhibitPoint { ExhibitPoint(longitude: longitude, latitude: latitude) }
    public var source: URL? { URL(string: "https://www.wikidata.org/wiki/\(id)") }
}

public enum HistoricalExhibit {
    public static let events: [HistoricalEvent] = (
        try? BundleContentLoader.load([HistoricalEvent].self, resource: "events_v1", bundle: .module)
    ) ?? []

    public static func search(_ query: String) -> [HistoricalEvent] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return events }
        return (try? searchIndexed(trimmed)) ?? []
    }

    public static func searchIndexed(_ query: String) throws -> [HistoricalEvent] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let exactYear = Int(query).flatMap { (-3500...1991).contains($0) ? $0 : nil }
        let tokens = SearchTerms.make(query)
        guard !tokens.isEmpty else { return [] }
        guard let url = Bundle.module.url(forResource: "chrono", withExtension: "sqlite") else {
            throw ContentError.resourceMissing("chrono.sqlite")
        }
        let statement = exactYear != nil
            ? "SELECT event_id FROM events_fts WHERE year_label = ? ORDER BY event_id"
            : "SELECT event_id FROM events_fts WHERE events_fts MATCH ? ORDER BY bm25(events_fts) LIMIT 80"
        let rows = try ReadOnlySQLite.query(
            statement,
            parameters: [exactYear.map(String.init) ?? tokens.joined(separator: " AND ")],
            at: url
        )
        let eventsByID = Dictionary(uniqueKeysWithValues: events.map { ($0.id, $0) })
        return rows.compactMap { $0.first.flatMap { $0 }.flatMap { eventsByID[$0] } }
    }

    public static func nearbyEvents(at point: ExhibitPoint, maxDistance: Double) -> [HistoricalEvent] {
        events
            .map { event in (event, hypot(event.point.x - point.x, event.point.y - point.y)) }
            .filter { $0.1 <= maxDistance }
            .sorted(by: { $0.1 < $1.1 })
            .map(\.0)
    }
}
