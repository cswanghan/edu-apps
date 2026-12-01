import Foundation

public struct AtlasCoordinate: Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

extension AtlasCoordinate {
    public func greatCircle(to destination: Self) -> [Self] {
        let start = spherePosition
        let end = destination.spherePosition
        let dot = start.x * end.x + start.y * end.y + start.z * end.z
        guard abs(dot) < 1 - 1e-12 else { return [self, destination] }
        let angle = acos(dot)
        let sine = sin(angle)

        let degrees = 180 / Double.pi
        let segments = 32
        let intermediate = (1..<segments).map { index in
            let fraction = Double(index) / Double(segments)
            let point = start * (sin((1 - fraction) * angle) / sine) + end * (sin(fraction * angle) / sine)
            return Self(
                latitude: atan2(point.z, hypot(point.x, point.y)) * degrees,
                longitude: atan2(point.y, point.x) * degrees
            )
        }
        return [self] + intermediate + [destination]
    }

    private var spherePosition: SIMD3<Double> {
        let latitude = latitude * .pi / 180
        let longitude = longitude * .pi / 180
        return .init(cos(latitude) * cos(longitude), cos(latitude) * sin(longitude), sin(latitude))
    }
}

public struct AtlasPlace: Identifiable, Equatable, Sendable {
    public let id: String
    public let city: String
    public let coordinate: AtlasCoordinate

    public static let europeanCapitals: [Self] = [
        .init(id: "FR", city: "Paris", coordinate: .init(latitude: 48.86, longitude: 2.35)),
        .init(id: "DE", city: "Berlin", coordinate: .init(latitude: 52.52, longitude: 13.40)),
        .init(id: "IT", city: "Rome", coordinate: .init(latitude: 41.90, longitude: 12.50)),
        .init(id: "ES", city: "Madrid", coordinate: .init(latitude: 40.42, longitude: -3.70)),
        .init(id: "NO", city: "Oslo", coordinate: .init(latitude: 59.91, longitude: 10.75)),
        .init(id: "PL", city: "Warsaw", coordinate: .init(latitude: 52.23, longitude: 21.01))
    ]
}

public enum CompassDirection: String, CaseIterable, Sendable {
    case north, northeast, east, southeast, south, southwest, west, northwest
}

public struct AtlasDistance: Equatable, Sendable {
    public let kilometers: Double
    public let direction: CompassDirection

    public init(from: AtlasCoordinate, to: AtlasCoordinate) {
        let radians = Double.pi / 180
        let startLatitude = from.latitude * radians
        let endLatitude = to.latitude * radians
        let longitude = (to.longitude - from.longitude) * radians
        let haversine = pow(sin((endLatitude - startLatitude) / 2), 2)
            + cos(startLatitude) * cos(endLatitude) * pow(sin(longitude / 2), 2)
        kilometers = 12_742 * asin(sqrt(max(0, min(1, haversine))))

        let y = sin(longitude) * cos(endLatitude)
        let x = cos(startLatitude) * sin(endLatitude) - sin(startLatitude) * cos(endLatitude) * cos(longitude)
        let bearing = (atan2(y, x) / radians + 360).truncatingRemainder(dividingBy: 360)
        direction = CompassDirection.allCases[Int((bearing / 45).rounded()) % 8]
    }
}

public struct CapitalRound: Sendable {
    public enum Feedback: Equatable, Sendable {
        case hint(AtlasPlace, AtlasDistance)
        case correct
        case revealed(AtlasPlace, AtlasDistance)
    }

    public let places: [AtlasPlace]
    public let answers: [AtlasPlace]
    public private(set) var index = 0
    public private(set) var correctCount = 0
    public private(set) var streak = 0
    public private(set) var bestStreak = 0
    public private(set) var missedPlaces: [AtlasPlace] = []
    public private(set) var feedback: Feedback?
    private var attemptedIDs: Set<String> = []

    public init(places: [AtlasPlace] = AtlasPlace.europeanCapitals, answers: [AtlasPlace]? = nil) {
        self.places = places
        self.answers = answers ?? places
    }

    public var target: AtlasPlace? {
        places.indices.contains(index) ? places[index] : nil
    }

    public var isResolved: Bool {
        switch feedback {
        case .correct, .revealed: true
        default: false
        }
    }

    public mutating func select(_ place: AtlasPlace, at coordinate: AtlasCoordinate? = nil) {
        guard let target, answers.contains(place), !isResolved, attemptedIDs.insert(place.id).inserted else {
            return
        }
        if place == target {
            correctCount += 1
            if attemptedIDs.count == 1 {
                streak += 1
                bestStreak = max(bestStreak, streak)
            }
            feedback = .correct
        } else {
            streak = 0
            let position = coordinate ?? place.coordinate
            let attempt = AtlasPlace(id: place.id, city: place.city, coordinate: position)
            let distance = AtlasDistance(from: position, to: target.coordinate)
            if attemptedIDs.count == 1 {
                feedback = .hint(attempt, distance)
            } else {
                missedPlaces.append(target)
                feedback = .revealed(attempt, distance)
            }
        }
    }

    public mutating func advance() {
        guard isResolved else { return }
        index += 1
        feedback = nil
        attemptedIDs.removeAll()
    }
}
