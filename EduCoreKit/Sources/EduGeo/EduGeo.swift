import Foundation

public struct GeoCoordinate: Codable, Equatable, Sendable {
    public let longitude: Double
    public let latitude: Double

    public init(longitude: Double, latitude: Double) {
        self.longitude = longitude
        self.latitude = latitude
    }

    public var isValid: Bool {
        (-180...180).contains(longitude) && (-90...90).contains(latitude)
    }
}

public struct GeoPoint: Equatable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public enum GeoProjection: Sendable {
    case equirectangular
    case mercator

    public func project(_ coordinate: GeoCoordinate) -> GeoPoint {
        let x = (coordinate.longitude + 180) / 360
        switch self {
        case .equirectangular:
            return GeoPoint(x: x, y: (90 - coordinate.latitude) / 180)
        case .mercator:
            let latitude = min(85.05112878, max(-85.05112878, coordinate.latitude)) * .pi / 180
            let y = (1 - asinh(tan(latitude)) / .pi) / 2
            return GeoPoint(x: x, y: min(1, max(0, y)))
        }
    }

    public func unproject(_ point: GeoPoint) -> GeoCoordinate {
        let latitude: Double = switch self {
        case .equirectangular: 90 - 180 * point.y
        case .mercator: atan(sinh(.pi * (1 - 2 * point.y))) * 180 / .pi
        }
        return GeoCoordinate(longitude: point.x * 360 - 180, latitude: latitude)
    }
}

public enum GeoJSONError: Error, Equatable, Sendable {
    case unsupportedGeometry(String)
    case missingIdentifier
    case invalidRing
}

public struct GeoRing: Equatable, Sendable {
    public let points: [GeoCoordinate]
    private let unwrapped: [GeoPoint]
    private let xRange: ClosedRange<Double>
    private let yRange: ClosedRange<Double>

    public init(points: [GeoCoordinate]) throws {
        guard points.count >= 3, points.allSatisfy(\.isValid) else { throw GeoJSONError.invalidRing }
        var open = points
        if open.first == open.last { open.removeLast() }
        guard open.count >= 3 else { throw GeoJSONError.invalidRing }

        self.points = open
        var minimumX = open[0].longitude
        var maximumX = minimumX
        var minimumY = open[0].latitude
        var maximumY = minimumY
        var lastX = open[0].longitude
        unwrapped = open.map { coordinate in
            let x = coordinate.longitude + ((lastX - coordinate.longitude) / 360).rounded() * 360
            lastX = x
            minimumX = min(minimumX, x)
            maximumX = max(maximumX, x)
            minimumY = min(minimumY, coordinate.latitude)
            maximumY = max(maximumY, coordinate.latitude)
            return GeoPoint(x: x, y: coordinate.latitude)
        }
        xRange = minimumX...maximumX
        yRange = minimumY...maximumY
    }

    public func contains(_ coordinate: GeoCoordinate) -> Bool {
        guard coordinate.isValid, yRange.contains(coordinate.latitude) else { return false }
        let point = unwrap(coordinate)
        guard xRange.contains(point.x) else { return false }
        var contained = false
        for index in unwrapped.indices {
            let a = unwrapped[index]
            let b = unwrapped[(index + 1) % unwrapped.count]
            if segmentDistance(point, a, b) <= 1e-10 { return true }
            guard (a.y > point.y) != (b.y > point.y) else { continue }
            let crossing = a.x + (point.y - a.y) * (b.x - a.x) / (b.y - a.y)
            if point.x < crossing { contained.toggle() }
        }
        return contained
    }

    public func edgeDistance(to coordinate: GeoCoordinate, maxDistance: Double) -> Double? {
        guard coordinate.isValid, maxDistance.isFinite, maxDistance >= 0,
              (yRange.lowerBound - maxDistance...yRange.upperBound + maxDistance).contains(coordinate.latitude)
        else { return nil }
        let point = unwrap(coordinate)
        guard (xRange.lowerBound - maxDistance...xRange.upperBound + maxDistance).contains(point.x) else { return nil }
        let closest = unwrapped.indices.map { index in
            segmentDistance(point, unwrapped[index], unwrapped[(index + 1) % unwrapped.count])
        }.min()
        guard let closest, closest <= maxDistance else { return nil }
        return closest
    }

    private func unwrap(_ coordinate: GeoCoordinate) -> GeoPoint {
        let center = (xRange.lowerBound + xRange.upperBound) / 2
        let x = coordinate.longitude + ((center - coordinate.longitude) / 360).rounded() * 360
        return GeoPoint(x: x, y: coordinate.latitude)
    }

    private func segmentDistance(_ point: GeoPoint, _ a: GeoPoint, _ b: GeoPoint) -> Double {
        let x = b.x - a.x
        let y = b.y - a.y
        let length = x * x + y * y
        let ratio = length == 0 ? 0 : ((point.x - a.x) * x + (point.y - a.y) * y) / length
        let t = min(1, max(0, ratio))
        return hypot(point.x - a.x - t * x, point.y - a.y - t * y)
    }
}

public struct GeoPolygon: Equatable, Sendable {
    public let outer: GeoRing
    public let holes: [GeoRing]

    public init(outer: GeoRing, holes: [GeoRing] = []) {
        self.outer = outer
        self.holes = holes
    }

    public func contains(_ coordinate: GeoCoordinate) -> Bool {
        outer.contains(coordinate) && !holes.contains { $0.contains(coordinate) }
    }
}

public struct GeoFeature: Equatable, Sendable {
    public let id: String
    public let polygons: [GeoPolygon]

    public init(id: String, polygons: [GeoPolygon]) {
        self.id = id
        self.polygons = polygons
    }
}

public enum GeoHitTester {
    public static func hitTest(
        _ coordinate: GeoCoordinate,
        features: [GeoFeature],
        toleranceDegrees: Double = 0
    ) -> [String] {
        let exact = features.filter { feature in feature.polygons.contains { $0.contains(coordinate) } }
        if !exact.isEmpty { return exact.map(\.id) }
        guard toleranceDegrees > 0 else { return [] }

        return features.compactMap { feature -> (String, Double)? in
            let distance = feature.polygons.compactMap {
                $0.outer.edgeDistance(to: coordinate, maxDistance: toleranceDegrees)
            }.min()
            return distance.map { (feature.id, $0) }
        }.sorted {
            $0.1 == $1.1 ? $0.0 < $1.0 : $0.1 < $1.1
        }.map(\.0)
    }
}

public enum GeoJSON {
    public static func features(from data: Data, identifierProperty: String = "id") throws -> [GeoFeature] {
        let collection = try JSONDecoder().decode(Collection.self, from: data)
        return try collection.features.map { feature in
            guard let id = feature.id ?? feature.properties[identifierProperty], !id.isEmpty
            else { throw GeoJSONError.missingIdentifier }
            return GeoFeature(id: id, polygons: try feature.geometry.polygons.map(makePolygon))
        }
    }

    private static func makePolygon(_ raw: [[[Double]]]) throws -> GeoPolygon {
        let rings = try raw.map { ring in
            try GeoRing(points: ring.map { position in
                guard position.count >= 2 else { throw GeoJSONError.invalidRing }
                return GeoCoordinate(longitude: position[0], latitude: position[1])
            })
        }
        guard let outside = rings.first else { throw GeoJSONError.invalidRing }
        return GeoPolygon(outer: outside, holes: Array(rings.dropFirst()))
    }

    private struct Collection: Decodable {
        let features: [Feature]
    }

    private struct Feature: Decodable {
        let id: String?
        let properties: [String: String]
        let geometry: Geometry

        private enum CodingKeys: String, CodingKey { case id, properties, geometry }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            if let text = try? container.decode(String.self, forKey: .id) {
                id = text
            } else {
                id = (try? container.decode(Int.self, forKey: .id)).map(String.init)
            }
            if let values = try? container.nestedContainer(keyedBy: PropertyKey.self, forKey: .properties) {
                properties = Dictionary(uniqueKeysWithValues: values.allKeys.compactMap { key in
                    (try? values.decode(String.self, forKey: key)).map { (key.stringValue, $0) }
                })
            } else {
                properties = [:]
            }
            geometry = try container.decode(Geometry.self, forKey: .geometry)
        }
    }

    private struct PropertyKey: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }
        init?(intValue: Int) { return nil }
        init?(stringValue: String) { self.stringValue = stringValue }
    }

    private struct Geometry: Decodable {
        let polygons: [[[[Double]]]]

        private enum CodingKeys: String, CodingKey { case type, coordinates }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let type = try container.decode(String.self, forKey: .type)
            switch type {
            case "Polygon":
                polygons = [try container.decode([[[Double]]].self, forKey: .coordinates)]
            case "MultiPolygon":
                polygons = try container.decode([[[[Double]]]].self, forKey: .coordinates)
            default:
                throw GeoJSONError.unsupportedGeometry(type)
            }
        }
    }
}
