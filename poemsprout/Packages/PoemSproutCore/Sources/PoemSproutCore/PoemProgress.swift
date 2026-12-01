import EduSRS
import Foundation

public struct PoemProgress: Codable, Equatable, Sendable {
    public private(set) var cards: [String: FSRSCard] = [:]
    public private(set) var reviewLogs: [FSRSReviewLog] = []

    public init() {}

    @discardableResult
    public mutating func record(_ poem: Poem, mistakes: Int, at date: Date) -> Date {
        let old = cards[poem.id] ?? FSRSCard(id: poem.id)
        let rating: FSRSRating = mistakes <= 0 ? .good : mistakes == 1 ? .hard : .again
        let result = FSRSScheduler().review(card: old, rating: rating, now: date)
        cards[poem.id] = result.card
        reviewLogs.append(result.log)
        return result.card.due
    }

    public func studied(_ poem: Poem) -> Bool { cards[poem.id] != nil }

    public func todayPoem(at date: Date, calendar: Calendar = .current, hasMembership: Bool = false) -> Poem {
        let poems = Poem.accessible(hasMembership: hasMembership)
        let dayStart = calendar.startOfDay(for: date)
        let studiedToday = reviewLogs.first { log in
            log.previousState == .new && log.reviewedAt >= dayStart && log.reviewedAt <= date
                && poems.contains { $0.id == log.cardID }
        }
        if let studiedToday,
           let samePoem = poems.first(where: { $0.id == studiedToday.cardID }) {
            return samePoem
        }

        let suggested = Poem.daily(at: date, calendar: calendar, hasMembership: hasMembership)
        let unseen = poems.filter { cards[$0.id] == nil }
        return unseen.first(where: { $0.id == suggested.id })
            ?? unseen.first ?? duePoems(at: date, hasMembership: hasMembership).first ?? suggested
    }

    public func duePoems(at date: Date, limit: Int = 3, hasMembership: Bool = false) -> [Poem] {
        let due = cards.values.filter { $0.due <= date }.sorted { first, second in
            first.due == second.due ? first.id < second.id : first.due < second.due
        }
        let byID = Dictionary(uniqueKeysWithValues: Poem.accessible(hasMembership: hasMembership).map { ($0.id, $0) })
        return Array(due.compactMap { byID[$0.id] }.prefix(max(0, limit)))
    }

    public func metrics(at date: Date, calendar: Calendar = .current) -> StudyMetrics {
        StudyMetrics(reviews: reviewLogs, cards: Array(cards.values), now: date, calendar: calendar)
    }
}

public struct LocalPoemProgress: Sendable {
    public let url: URL

    public init(url: URL) { self.url = url }

    public func load() throws -> PoemProgress {
        do {
            return try JSONDecoder().decode(PoemProgress.self, from: Data(contentsOf: url))
        } catch CocoaError.fileReadNoSuchFile {
            return PoemProgress()
        }
    }

    public func save(_ progress: PoemProgress) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(progress).write(to: url, options: .atomic)
    }
}
