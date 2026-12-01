import EduSRS
import Foundation

public enum AnatomyQuestionMode: String, CaseIterable, Identifiable, Sendable {
    case pin
    case identify

    public var id: Self { self }
}

public struct AnatomyQuizRound: Sendable {
    public struct Answer: Equatable, Sendable {
        public let selection: Int
        public let expected: Int
        public var isCorrect: Bool { selection == expected }
    }

    public let mode: AnatomyQuestionMode
    public private(set) var completed = 0
    public private(set) var correct = 0
    public private(set) var lastAnswer: Answer?
    private let order: [Int]

    public init(mode: AnatomyQuestionMode, structureIDs: [Int]) {
        self.mode = mode
        var seen = Set<Int>()
        order = structureIDs.filter { seen.insert($0).inserted }
    }

    public var count: Int { order.count }
    public var target: Int? { completed < order.count ? order[completed] : nil }

    public var choices: [Int] {
        guard let target else { return [] }
        guard mode == .identify else { return order }
        let remainder = Array(order[(completed + 1)...]) + Array(order[..<completed])
        var choices = Array(remainder.prefix(3))
        choices.insert(target, at: completed % (choices.count + 1))
        return choices
    }

    @discardableResult
    public mutating func submit(_ selection: Int, allowed: Set<Int>? = nil) -> Answer? {
        guard let target, lastAnswer == nil, allowed?.contains(selection) ?? choices.contains(selection) else { return nil }
        let answer = Answer(selection: selection, expected: target)
        lastAnswer = answer
        if answer.isCorrect { correct += 1 }
        return answer
    }

    public mutating func advance() {
        guard lastAnswer != nil else { return }
        completed += 1
        lastAnswer = nil
    }
}

public struct AnatomyReviewQueue: Codable, Sendable {
    private var cards: [String: FSRSCard] = [:]

    public init() {}

    public func dueIDs(at now: Date) -> [Int] {
        cards.values
            .filter { $0.due <= now }
            .sorted { ($0.due, $0.id) < ($1.due, $1.id) }
            .compactMap { Int($0.id) }
    }

    public mutating func enqueue(_ id: Int) {
        let key = String(id)
        if cards[key] == nil {
            cards[key] = FSRSCard(id: key)
        }
    }

    @discardableResult
    public mutating func review(_ id: Int, rating: FSRSRating, now: Date) -> Bool {
        let key = String(id)
        guard let card = cards[key], card.due <= now else { return false }
        cards[key] = FSRSScheduler().review(card: card, rating: rating, now: now).card
        return true
    }
}
