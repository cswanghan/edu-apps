import Foundation

public struct InkPoint: Hashable, Sendable {
    public let x: Double
    public let y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    fileprivate func distance(to other: Self) -> Double {
        hypot(x - other.x, y - other.y)
    }

    fileprivate static func - (lhs: Self, rhs: Self) -> Self {
        Self(lhs.x - rhs.x, lhs.y - rhs.y)
    }
}

public enum StrokeOutcome: Equatable, Sendable {
    case ignored
    case wrongDirection
    case wrongStart
    case wrongLength
    case offTrack
    case accepted(Int)
}

public struct StrokeEvaluator: Sendable {
    public init() {}

    public func evaluate(_ points: [InkPoint], against median: [InkPoint]) -> StrokeOutcome {
        let drawnLength = Self.length(points)
        guard drawnLength >= 0.015 else { return .ignored }
        let referenceLength = Self.length(median)
        guard referenceLength > 0, drawnLength.isFinite, referenceLength.isFinite else { return .offTrack }
        guard (0.48...1.85).contains(drawnLength / referenceLength) else { return .wrongLength }

        let drawn = Self.resample(points, length: drawnLength)
        let reference = Self.resample(median, length: referenceLength)
        let directCost = Self.dtw(drawn, reference)
        let direction = Self.directionScore(drawn, reference)
        if direction < 0.15, Self.dtw(drawn.reversed(), reference) < directCost * 0.72 {
            return .wrongDirection
        }
        let startDistance = drawn[0].distance(to: reference[0])
        guard startDistance <= 0.22 else { return .wrongStart }

        let endDistance = drawn[31].distance(to: reference[31])
        let precision = Self.coverage(drawn, reference)
        let recall = Self.coverage(reference, drawn)
        let coverage = precision + recall == 0 ? 0 : 2 * precision * recall / (precision + recall)
        let score = Int((100 * (
            0.35 * Self.unit(1 - directCost / 0.18)
            + 0.25 * Self.unit((direction + 0.2) / 1.2)
            + 0.25 * coverage
            + 0.15 * Self.unit(1 - (startDistance + endDistance) / 0.42)
        )).rounded())
        guard direction >= 0.40, coverage >= 0.55, score >= 62 else { return .offTrack }
        return .accepted(score)
    }

    private static func unit(_ value: Double) -> Double { min(max(value, 0), 1) }

    private static func length(_ points: [InkPoint]) -> Double {
        zip(points, points.dropFirst()).reduce(0) { $0 + $1.0.distance(to: $1.1) }
    }

    private static func resample(_ points: [InkPoint], length: Double) -> [InkPoint] {
        var index = 1
        var distance = 0.0
        var segment = points[0].distance(to: points[1])
        return (0...31).map { sample in
            let target = length * Double(sample) / 31
            while index < points.count - 1, distance + segment < target || segment == 0 {
                distance += segment
                index += 1
                segment = points[index - 1].distance(to: points[index])
            }
            guard segment > 0 else { return points[index] }
            let fraction = unit((target - distance) / segment)
            let a = points[index - 1]
            let b = points[index]
            return InkPoint(a.x + (b.x - a.x) * fraction, a.y + (b.y - a.y) * fraction)
        }
    }

    private static func directionScore(_ drawn: [InkPoint], _ reference: [InkPoint]) -> Double {
        (0..<4).reduce(0) { sum, index in
            let start = index * 8
            let end = start + 7
            let a = drawn[end] - drawn[start]
            let b = reference[end] - reference[start]
            let length = hypot(a.x, a.y) * hypot(b.x, b.y)
            return length > 0 ? sum + (a.x * b.x + a.y * b.y) / length : sum
        } / 4
    }

    private static func coverage(_ points: [InkPoint], _ other: [InkPoint]) -> Double {
        let matched = points.filter { point in other.contains { $0.distance(to: point) <= 0.095 } }
        return Double(matched.count) / Double(points.count)
    }

    private static func dtw(_ a: [InkPoint], _ b: [InkPoint]) -> Double {
        var previous = Array(repeating: Double.infinity, count: 33)
        previous[0] = 0
        for i in 1...32 {
            var current = Array(repeating: Double.infinity, count: 33)
            for j in max(1, i - 6)...min(32, i + 6) {
                current[j] = a[i - 1].distance(to: b[j - 1]) + min(previous[j], current[j - 1], previous[j - 1])
            }
            previous = current
        }
        return previous[32] / 32
    }
}
