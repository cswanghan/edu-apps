import Foundation
import Testing
@testable import EduGeo

struct GeoGeometryTests {
    private func coordinate(_ lon: Double, _ lat: Double) -> GeoCoordinate {
        GeoCoordinate(longitude: lon, latitude: lat)
    }

    @Test func projectsAndInvertsBothSystems() {
        let location = coordinate(120, 30)
        for projection in [GeoProjection.equirectangular, .mercator] {
            let restored = projection.unproject(projection.project(location))
            #expect(abs(restored.longitude - location.longitude) < 1e-8)
            #expect(abs(restored.latitude - location.latitude) < 1e-8)
        }
        #expect(GeoProjection.mercator.project(coordinate(0, 90)).y == 0)
    }

    @Test func excludesHolesAndFindsConcaveEdges() throws {
        let outer = try GeoRing(points: [
            coordinate(0, 0), coordinate(10, 0), coordinate(10, 10),
            coordinate(6, 10), coordinate(6, 5), coordinate(4, 5), coordinate(4, 10), coordinate(0, 10),
        ])
        let hole = try GeoRing(points: [coordinate(1, 1), coordinate(2, 1), coordinate(2, 2), coordinate(1, 2)])
        let feature = GeoFeature(id: "test", polygons: [GeoPolygon(outer: outer, holes: [hole])])
        #expect(GeoHitTester.hitTest(coordinate(3, 5), features: [feature]) == ["test"])
        #expect(GeoHitTester.hitTest(coordinate(5, 8), features: [feature]).isEmpty)
        #expect(GeoHitTester.hitTest(coordinate(1.5, 1.5), features: [feature]).isEmpty)
        #expect(GeoHitTester.hitTest(coordinate(-0.1, 5), features: [feature], toleranceDegrees: 0.2) == ["test"])
        #expect(GeoHitTester.hitTest(coordinate(-1, 5), features: [feature], toleranceDegrees: 0.2).isEmpty)
    }

    @Test func handlesBothSidesOfAntimeridian() throws {
        let ring = try GeoRing(points: [
            coordinate(179, -3), coordinate(-179, -3), coordinate(-179, 3), coordinate(179, 3), coordinate(179, -3),
        ])
        #expect(ring.contains(coordinate(179.7, 0)))
        #expect(ring.contains(coordinate(-179.7, 0)))
        #expect(!ring.contains(coordinate(0, 0)))
        #expect(!ring.contains(coordinate(178.7, 0)))
        #expect(abs((ring.edgeDistance(to: coordinate(178.7, 0), maxDistance: 0.4) ?? 0) - 0.3) < 1e-8)
    }

    @Test func decodesIdentifiersAndMultiPolygonFromGeoJSON() throws {
        let sample = Data("""
        {"type":"FeatureCollection","features":[
            {"type":"Feature","id":1,"geometry":{"type":"Polygon","coordinates":[[[0,0],[0,1],[1,1],[0,0]]]}},
            {"type":"Feature","properties":{"code":"HI","population":34},"geometry":{"type":"MultiPolygon",
            "coordinates":[[[[2,0],[2,1],[3,1],[2,0]]],[[[4,0],[4,1],[5,1],[4,0]]]]}}]}
        """.utf8)
        let features = try GeoJSON.features(from: sample, identifierProperty: "code")
        #expect(features.map(\.id) == ["1", "HI"])
        #expect(features[1].polygons.count == 2)
        #expect(GeoHitTester.hitTest(coordinate(4.1, 0.5), features: features) == ["HI"])
    }
}
