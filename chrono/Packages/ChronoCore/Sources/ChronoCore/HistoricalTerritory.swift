import EduContent
import EduGeo
import Foundation

public struct HistoricalTerritory: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: ExhibitText
    public let startYear: Int
    public let exclusiveEndYear: Int
    public let referenceYear: Int
    public let wikidataID: String?
    public let feature: GeoFeature

    public var years: Range<Int> { startYear..<exclusiveEndYear }

    public var wikidataURL: URL? {
        wikidataID.flatMap { URL(string: "https://www.wikidata.org/wiki/\($0)") }
    }
}

public enum HistoricalTerritories {
    private struct Edition: Decodable, Sendable {
        let licenseURL: URL
        let snapshots: [Record]
    }

    private struct Record: Decodable, Sendable {
        let id: String
        let name: ExhibitText
        let wikidataID: String?
        let startYear: Int
        let exclusiveEndYear: Int
        let referenceYear: Int
        let rings: [[[Double]]]
    }

    private static let edition = try? BundleContentLoader.load(
        Edition.self, resource: "territories_v1", bundle: .module
    )

    public static var sourceURL: URL? { edition?.licenseURL }

    public static let snapshots: [HistoricalTerritory] = (edition?.snapshots ?? []).compactMap { entry in
        guard entry.startYear < entry.exclusiveEndYear,
              (entry.startYear..<entry.exclusiveEndYear).contains(entry.referenceYear) else { return nil }
        let polygons = entry.rings.compactMap { ring -> GeoPolygon? in
            let coordinates = ring.compactMap { point -> GeoCoordinate? in
                guard point.count == 2 else { return nil }
                let coordinate = GeoCoordinate(longitude: point[0], latitude: point[1])
                return coordinate.isValid ? coordinate : nil
            }
            guard coordinates.count == ring.count, let outer = try? GeoRing(points: coordinates) else { return nil }
            return GeoPolygon(outer: outer)
        }
        guard !polygons.isEmpty, polygons.count == entry.rings.count else { return nil }
        return HistoricalTerritory(
            id: entry.id, name: entry.name, startYear: entry.startYear, exclusiveEndYear: entry.exclusiveEndYear,
            referenceYear: entry.referenceYear, wikidataID: entry.wikidataID,
            feature: GeoFeature(id: entry.id, polygons: polygons)
        )
    }

    public static func active(at year: Int) -> [HistoricalTerritory] {
        snapshots.filter { $0.years.contains(year) }
    }

    public static func hit(at point: ExhibitPoint, year: Int) -> [HistoricalTerritory] {
        let coordinate = GeoCoordinate(longitude: point.x * 360 - 180, latitude: 70 - point.y * 130)
        let available = active(at: year)
        let ids = Set(GeoHitTester.hitTest(coordinate, features: available.map(\.feature)))
        return available.filter { ids.contains($0.id) }
    }
}
