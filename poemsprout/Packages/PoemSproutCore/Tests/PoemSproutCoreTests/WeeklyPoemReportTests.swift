import CoreGraphics
import Foundation
import PoemSproutCore
import Testing

@Test func weeklyReportCountsOnlyTheActualWeekAndRendersPDF() throws {
    let date = try #require(ISO8601DateFormatter().date(from: "2026-11-30T12:00:00Z"))
    let calendar = Calendar(identifier: .iso8601)
    var progress = PoemProgress()
    progress.record(Poem.library[0], mistakes: 0, at: date.addingTimeInterval(-9 * 86_400))
    progress.record(Poem.library[0], mistakes: 0, at: date.addingTimeInterval(-600))
    progress.record(Poem.library[1], mistakes: 0, at: date)
    let report = WeeklyPoemReport(progress: progress, now: date, calendar: calendar)
    #expect(report.newPoems == 1)
    #expect(report.reviews == 1)
    #expect(report.entries.map(\.attempts) == [1, 1])
    let data = try report.pdf(title: "诗芽周报", newLabel: "新背", reviewsLabel: "复习", streakLabel: "连续", emptyLabel: "本周暂无记录")
    #expect(data.starts(with: Data("%PDF-".utf8)))
    let provider = try #require(CGDataProvider(data: data as CFData))
    let document = try #require(CGPDFDocument(provider))
    let page = try #require(document.page(at: 1))
    #expect(abs(page.getBoxRect(.mediaBox).height - 841.8) < 0.1)
    #expect(document.numberOfPages == 1)
    let empty = WeeklyPoemReport(progress: PoemProgress(), now: date, calendar: calendar)
    #expect(empty.entries.isEmpty)
    #expect(try empty.pdf(
        title: "诗芽周报", newLabel: "新背", reviewsLabel: "复习", streakLabel: "连续", emptyLabel: "本周暂无记录"
    ).starts(with: Data("%PDF-".utf8)))
}
