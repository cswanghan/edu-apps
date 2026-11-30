import Foundation

public struct VoyageQuizQuestion: Identifiable, Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case chronologicalOrder
        case cause(effect: HistoricalEvent, edge: CausalEdge)
    }

    public let id: String
    public let kind: Kind
    public let choices: [HistoricalEvent]
    public let correctIDs: [String]

    public var answerCount: Int { correctIDs.count }

    public func evaluate(_ answerIDs: [String]) -> Bool? {
        let availableIDs = Set(choices.map(\.id))
        guard answerIDs.count == answerCount,
              Set(answerIDs).count == answerCount,
              answerIDs.allSatisfy(availableIDs.contains) else { return nil }
        return answerIDs == correctIDs
    }
}

public enum VoyageQuiz {
    public static let questions: [VoyageQuizQuestion] = {
        let events = Dictionary(uniqueKeysWithValues: HistoricalExhibit.events.map { ($0.id, $0) })
        guard let forbiddenCity = events["Q80290"], let constantinople = events["Q160077"],
              let columbus = events["Q18280110"], let papalBull = events["Q1134342"],
              let treaty = events["Q180897"], let magellan = events["Q1225170"],
              let reason = CausalDAG.exhibit?.subgraph(centeredAt: treaty.id, maxHops: 1)
                .first(where: { $0.event.id == papalBull.id }) else { return [] }

        return [
            chronological(id: "early-voyages", events: [columbus, forbiddenCity, constantinople]),
            VoyageQuizQuestion(
                id: "tordesillas", kind: .cause(effect: treaty, edge: reason.edge),
                choices: [constantinople, papalBull, forbiddenCity], correctIDs: [papalBull.id]
            ),
            chronological(id: "later-voyages", events: [magellan, treaty, papalBull]),
        ]
    }()

    private static func chronological(id: String, events: [HistoricalEvent]) -> VoyageQuizQuestion {
        VoyageQuizQuestion(
            id: id, kind: .chronologicalOrder, choices: events,
            correctIDs: events.sorted { $0.year < $1.year }.map(\.id)
        )
    }
}
