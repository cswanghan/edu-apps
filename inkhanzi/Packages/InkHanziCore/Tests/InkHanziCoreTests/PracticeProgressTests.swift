import Foundation
import InkHanziCore
import Testing

@Test func dailyPlanKeepsCompletedGlyphAndPrioritizesDueReviews() throws {
    let date = try #require(ISO8601DateFormatter().date(from: "2026-11-30T08:00:00Z"))
    let calendar = Calendar(identifier: .iso8601)
    let lessons = InkLesson.starter
    var history = InkPracticeHistory()
    let yesterday = date.addingTimeInterval(-86_400)
    history.record(InkPracticeRecord(glyph: lessons[2].glyph, date: yesterday, score: 67), rating: .hard)
    history.record(InkPracticeRecord(glyph: lessons[3].glyph, date: yesterday, score: 96), rating: .easy)
    history.record(InkPracticeRecord(glyph: lessons[1].glyph, date: date, score: 95), rating: .easy)
    let plan = history.dailyPlan(from: lessons, now: date, calendar: calendar)
    #expect(plan.map(\.glyph) == [lessons[1].glyph, lessons[2].glyph, lessons[0].glyph, lessons[4].glyph])
    #expect(history.preview(for: lessons[0].glyph, at: date)[.again] == date.addingTimeInterval(60))
}

@Test func legacyPracticeHistoryMigratesInChronologicalOrder() throws {
    let at = Date(timeIntervalSince1970: 1_796_040_000)
    let attempts = [
        InkPracticeRecord(glyph: "一", date: at, score: 90),
        InkPracticeRecord(glyph: "一", date: at.addingTimeInterval(-86_400), score: 57)
    ]
    let history = InkPracticeHistory.decode(try JSONEncoder().encode(attempts))
    #expect(history.attempts == attempts)
    #expect(history.schedules["一"]?.reps == 2)
    #expect(history.reviews.count == 2)
    #expect(InkPracticeHistory.decode(try JSONEncoder().encode(history)) == history)
    #expect(InkPracticeHistory.recommendedRating(score: 100, mistakes: 4) == .again)
    #expect(InkPracticeHistory.recommendedRating(score: 76, mistakes: 1) == .good)
    #expect(InkPracticeHistory.recommendedRating(score: 91, mistakes: 0) == .easy)
}

@Test func scheduledArchiveGlyphReturnsWhenItsLessonIsAvailable() throws {
    let archive = try #require(HanziArchive.bundled)
    let storedLesson = try archive.lesson(for: "永")
    let archiveLesson = try #require(storedLesson)
    #expect(!InkLesson.freeGlyphs.contains(archiveLesson.glyph))
    let review = Date(timeIntervalSince1970: 1_796_040_000)
    let due = review.addingTimeInterval(120)
    var history = InkPracticeHistory()
    history.record(InkPracticeRecord(glyph: archiveLesson.glyph, date: review, score: 45), rating: .again)
    #expect(history.reviewCandidates(now: due) == [archiveLesson.glyph])
    #expect(history.dailyPlan(from: InkLesson.starter + [archiveLesson], now: due).first == archiveLesson)
    #expect(!history.dailyPlan(from: InkLesson.starter, now: due).contains(archiveLesson))
}
