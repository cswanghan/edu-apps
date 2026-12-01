import EduContent
import Foundation

public struct EraQuizQuestion: Identifiable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case alignment, cause, order
    }

    public let id: String
    public let kind: Kind
    public let prompt: ExhibitText
    public let explanation: ExhibitText
    public let choices: [HistoricalEvent]
    public let correctIDs: [String]
    public let sources: [URL]

    public var answerCount: Int { correctIDs.count }

    public func evaluate(_ answerIDs: [String]) -> Bool? {
        let availableIDs = Set(choices.map(\.id))
        guard answerIDs.count == answerCount,
              Set(answerIDs).count == answerCount,
              answerIDs.allSatisfy(availableIDs.contains) else { return nil }
        return answerIDs == correctIDs
    }
}

public enum EraQuiz {
    private struct Record: Decodable, Sendable {
        let id: String
        let kind: EraQuizQuestion.Kind
        let anchorID: String?
        let choices: [String]
        let correct: [String]
        let prompt: ExhibitText
        let explanation: ExhibitText
    }

    private static let catalog: [String: [EraQuizQuestion]] = {
        let groups = (try? BundleContentLoader.load([String: [Record]].self, resource: "quizzes_v1", bundle: .module)) ?? [:]
        let events = Dictionary(uniqueKeysWithValues: HistoricalExhibit.events.map { ($0.id, $0) })
        return groups.mapValues { records in
            records.compactMap { record in
                let options = record.choices.compactMap { events[$0] }
                guard options.count == 3, Set(record.correct).isSubset(of: Set(record.choices)) else { return nil }
                let sources: [URL]
                if record.kind == .cause {
                    guard let anchorID = record.anchorID,
                          let edge = CausalDAG.exhibit?.subgraph(centeredAt: anchorID, maxHops: 1)
                            .first(where: { $0.depth == -1 && record.correct == [$0.edge.fromID] })?.edge
                    else { return nil }
                    sources = [edge.sourceURL]
                } else {
                    let correct = record.correct.compactMap { events[$0] }
                    let cited = [record.anchorID.flatMap { events[$0] }].compactMap { $0 } + correct
                    var seen = Set<URL>()
                    sources = cited.flatMap(\.references).map(\.url).filter { seen.insert($0).inserted }
                }
                return EraQuizQuestion(
                    id: record.id, kind: record.kind, prompt: record.prompt, explanation: record.explanation,
                    choices: options, correctIDs: record.correct, sources: sources
                )
            }
        }
    }()

    public static func questions(in era: HistoricalEra) -> [EraQuizQuestion] {
        catalog[era.id] ?? []
    }
}
