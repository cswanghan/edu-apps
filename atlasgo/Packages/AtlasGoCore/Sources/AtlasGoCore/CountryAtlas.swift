import EduContent
import EduGeo
import Foundation

public struct CountryAtlas: Sendable {
    public enum Selection: Equatable, Sendable {
        case country(String)
        case water
        case ungraded
    }

    private struct Location: Decodable, Sendable {
        let id: String
        let longitude: Double
        let latitude: Double
        let isSmall: Bool

        var coordinate: AtlasCoordinate { .init(latitude: latitude, longitude: longitude) }
    }

    public static let offline = CountryAtlas()

    public let borders: [GeoFeature]
    public let context: [GeoFeature]
    public let disputed: [GeoFeature]
    public let places: [AtlasPlace]
    public let smallPlaces: [AtlasPlace]

    public var isAvailable: Bool {
        borders.count == AtlasCatalog.countries.count && !context.isEmpty && !disputed.isEmpty
            && places.count == AtlasCatalog.countries.count && !places.isEmpty
    }

    private init() {
        let countries = Dictionary(uniqueKeysWithValues: AtlasCatalog.countries.map { ($0.id, $0.english) })
        let locations = (try? BundleContentLoader.load(
            [Location].self, resource: "world_50m_locations", bundle: .module
        )) ?? []
        borders = AtlasCatalog.worldFeatures
        context = AtlasCatalog.geometry(named: "world_50m_context")
        disputed = AtlasCatalog.geometry(named: "world_50m_disputed")
        places = locations.compactMap { row in
            countries[row.id].map { AtlasPlace(id: row.id, city: $0, coordinate: row.coordinate) }
        }
        let smallIDs = Set(locations.filter(\.isSmall).map(\.id))
        smallPlaces = places.filter { smallIDs.contains($0.id) }
    }

    public func select(_ point: AtlasCoordinate, markerTolerance: Double = 0) -> Selection {
        let coordinate = GeoCoordinate(longitude: point.longitude, latitude: point.latitude)
        guard coordinate.isValid else { return .water }
        guard GeoHitTester.hitTest(coordinate, features: disputed).isEmpty else { return .ungraded }
        let matches = GeoHitTester.hitTest(coordinate, features: borders)
        if matches.count > 1 { return .ungraded }

        if markerTolerance > 0, markerTolerance.isFinite {
            let nearest = smallPlaces.map { place in
                let longitude = abs(point.longitude - place.coordinate.longitude)
                let distance = hypot(min(longitude, 360 - longitude), point.latitude - place.coordinate.latitude)
                return (place.id, distance)
            }.min { $0.1 < $1.1 }
            if let nearest, nearest.1 <= markerTolerance { return .country(nearest.0) }
        }
        if let identifier = matches.first { return .country(identifier) }
        return GeoHitTester.hitTest(coordinate, features: context).isEmpty ? .water : .ungraded
    }
}
