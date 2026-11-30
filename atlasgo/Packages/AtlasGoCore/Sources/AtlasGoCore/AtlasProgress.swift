import EduSRS
import Foundation

public enum ExplorerRank: Int, Codable, CaseIterable, Sendable {
    case apprentice = 0
    case coastalPilot = 200
    case continentalSurveyor = 600
    case royalCartographer = 1_500
    case worldNavigator = 3_000
    case masterNavigator = 6_000
}

public struct AtlasProgress: Codable, Equatable, Sendable {
    public private(set) var experience = 0
    public private(set) var bestStreak = 0
    public private(set) var firstTryIDs: Set<String> = []
    public private(set) var mistakeCards: [String: FSRSCard] = [:]

    public init() {}

    public var rank: ExplorerRank {
        ExplorerRank.allCases.last { experience >= $0.rawValue } ?? .apprentice
    }

    public func dueMistakes(at date: Date) -> [FSRSCard] {
        mistakeCards.values.filter { $0.due <= date }.sorted {
            $0.due == $1.due ? $0.id < $1.id : $0.due < $1.due
        }
    }

    public mutating func recordMiss(id: String, now: Date) {
        let card = mistakeCards[id] ?? FSRSCard(id: id)
        mistakeCards[id] = FSRSScheduler().review(card: card, rating: .again, now: now).card
    }

    public mutating func recordFirstTry(id: String, streak: Int, reviewing: Bool, now: Date) {
        bestStreak = max(bestStreak, streak)
        let reward = streak >= 10 ? 20 : (streak >= 5 ? 15 : 10)
        experience += reward
        firstTryIDs.insert(id)
        if reviewing, let card = mistakeCards[id] {
            mistakeCards[id] = FSRSScheduler().review(card: card, rating: .good, now: now).card
        }
    }
}
