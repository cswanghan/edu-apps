import EduSRS
import Foundation

public struct InkPracticeRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let glyph: String
    public let date: Date
    public let score: Int

    public init(id: UUID = UUID(), glyph: String, date: Date, score: Int) {
        self.id = id
        self.glyph = glyph
        self.date = date
        self.score = score
    }
}

public struct InkPracticeHistory: Codable, Equatable, Sendable {
    public private(set) var attempts: [InkPracticeRecord] = []
    public private(set) var schedules: [String: FSRSCard] = [:]
    public private(set) var reviews: [FSRSReviewLog] = []
    public private(set) var exportedAt: Date?

    public init() {}

    public static func decode(_ data: Data) -> Self {
        let decoder = JSONDecoder()
        if let current = try? decoder.decode(Self.self, from: data) { return current }
        guard let records = try? decoder.decode([InkPracticeRecord].self, from: data) else { return Self() }
        var migrated = Self()
        for record in records.sorted(by: { $0.date < $1.date }) {
            let rating = recommendedRating(score: record.score, mistakes: 0)
            migrated.record(record, rating: rating)
        }
        return migrated
    }

    public mutating func record(_ attempt: InkPracticeRecord, rating: FSRSRating) {
        let card = schedules[attempt.glyph] ?? FSRSCard(id: attempt.glyph)
        let review = FSRSScheduler().review(card: card, rating: rating, now: attempt.date)
        schedules[attempt.glyph] = review.card
        reviews.append(review.log)
        attempts.insert(attempt, at: 0)
    }

    public func visitMetrics(now: Date, calendar: Calendar = .current) -> StudyMetrics {
        StudyMetrics(reviews: reviews, cards: Array(schedules.values), now: now, calendar: calendar)
    }

    public func preview(for glyph: String, at now: Date) -> [FSRSRating: Date] {
        FSRSScheduler().preview(card: schedules[glyph] ?? FSRSCard(id: glyph), now: now).mapValues(\.card.due)
    }

    public func dailyPlan(
        from lessons: [InkLesson], now: Date, calendar: Calendar = .current, limit: Int = 5
    ) -> [InkLesson] {
        let available = Dictionary(lessons.map { ($0.glyph, $0) }, uniquingKeysWith: { first, _ in first })
        var selected: Set<String> = []
        let fresh = lessons.filter { schedules[$0.glyph] == nil }.map(\.glyph)
        var result: [InkLesson] = []
        for glyph in reviewCandidates(now: now, calendar: calendar) + fresh {
            guard result.count < limit else { break }
            if let lesson = available[glyph], selected.insert(glyph).inserted {
                result.append(lesson)
            }
        }
        return result
    }

    public func reviewCandidates(now: Date, calendar: Calendar = .current) -> [String] {
        let start = calendar.startOfDay(for: now)
        let completed = attempts.reversed().filter { $0.date >= start && $0.date <= now }.map(\.glyph)
        let due = schedules.values.filter { $0.due <= now }.sorted {
            $0.due == $1.due ? $0.id < $1.id : $0.due < $1.due
        }.map(\.id)
        var selected: Set<String> = []
        return (completed + due).filter { selected.insert($0).inserted }
    }

    public mutating func markExport(at date: Date) {
        exportedAt = date
    }

    public static func recommendedRating(score: Int, mistakes: Int) -> FSRSRating {
        if mistakes >= 4 || score < 55 { return .again }
        if mistakes >= 2 || score < 72 { return .hard }
        if mistakes == 0 && score >= 85 { return .easy }
        return .good
    }
}
