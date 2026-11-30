import Foundation
import NaturalLanguage

public struct ReadingJournalEntry: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let passageID: String
    public let title: String
    public let completedAt: Date
    public let words: Int
    public let seconds: Double
    public let comprehension: Double?

    public init?(
        passage: ReadingPassage,
        words: Int,
        seconds: Double,
        comprehension: Double?,
        completedAt: Date = .now
    ) {
        guard words > 0, seconds.isFinite, seconds > 0,
              comprehension.map({ (0...1).contains($0) }) ?? true else { return nil }
        id = UUID()
        passageID = passage.id
        title = passage.title
        self.completedAt = completedAt
        self.words = words
        self.seconds = seconds
        self.comprehension = comprehension
    }

    public var averageWPM: Double { Double(words) * 60 / seconds }
    public var effectiveWPM: Double? { comprehension.map { averageWPM * $0 } }

    public static func countWords(_ text: String) -> Int {
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = text
        return tokenizer.tokens(for: text.startIndex..<text.endIndex).count
    }
}
