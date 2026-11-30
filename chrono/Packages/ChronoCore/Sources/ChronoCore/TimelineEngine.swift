import Foundation

public struct TimelineEngine: Sendable {
    public enum Scale: String, CaseIterable, Sendable {
        case millennium
        case century
        case decade

        public var pointsPerYear: Double {
            switch self {
            case .millennium: 0.35
            case .century: 3
            case .decade: 18
            }
        }
    }

    public struct Position: Identifiable, Equatable, Sendable {
        public let event: HistoricalEvent
        public let x: Double
        public let lane: Int
        public var id: String { event.id }
    }

    private let orderedEvents: [HistoricalEvent]

    public init(events: [HistoricalEvent]) {
        orderedEvents = events.sorted { lhs, rhs in
            lhs.year == rhs.year ? lhs.id < rhs.id : lhs.year < rhs.year
        }
    }

    public var years: ClosedRange<Int>? {
        guard let first = orderedEvents.first, let last = orderedEvents.last else { return nil }
        return first.year...last.year
    }

    public func events(in interval: ClosedRange<Int>) -> ArraySlice<HistoricalEvent> {
        let lower = firstIndex { $0.year >= interval.lowerBound }
        let upper = firstIndex { $0.year > interval.upperBound }
        return orderedEvents[lower..<upper]
    }

    public func positions(
        in interval: ClosedRange<Int>,
        track: HistoricalTrack,
        scale: Scale,
        cardWidth: Double,
        gap: Double,
        maxLanes: Int
    ) -> [Position] {
        guard maxLanes > 0, let years, cardWidth > 0, gap >= 0,
              cardWidth.isFinite, gap.isFinite else { return [] }
        var rightEdges = Array(repeating: -Double.infinity, count: maxLanes)

        return events(in: interval).compactMap { event in
            guard event.track == track else { return nil }
            let x = (Double(event.year) - Double(years.lowerBound)) * scale.pointsPerYear
            guard let lane = rightEdges.firstIndex(where: { $0 + gap <= x }) else { return nil }
            rightEdges[lane] = x + cardWidth
            return Position(event: event, x: x, lane: lane)
        }
    }

    private func firstIndex(where isAfter: (HistoricalEvent) -> Bool) -> Int {
        var lower = 0
        var upper = orderedEvents.count
        while lower < upper {
            let midpoint = lower + (upper - lower) / 2
            if isAfter(orderedEvents[midpoint]) {
                upper = midpoint
            } else {
                lower = midpoint + 1
            }
        }
        return lower
    }
}
