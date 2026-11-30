import CoreGraphics
import CoreText
import EduPDF
import Foundation

public struct WeeklyPoemReport: Sendable {
    public struct Entry: Identifiable, Sendable {
        public let id: String
        public let title: String
        public let author: String
        public let attempts: Int
        public let nextDue: Date?
    }

    public let start: Date
    public let end: Date
    public let newPoems: Int
    public let reviews: Int
    public let streak: Int
    public let entries: [Entry]

    public init(progress: PoemProgress, now: Date, calendar: Calendar = .current) {
        end = now
        let today = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        self.start = start
        let week = progress.reviewLogs.filter { $0.reviewedAt >= start && $0.reviewedAt <= now }
        newPoems = Set(week.filter { $0.previousState == .new }.map(\.cardID)).count
        reviews = week.filter { $0.previousState != .new }.count
        streak = progress.metrics(at: now, calendar: calendar).currentStreak
        let grouped = Dictionary(grouping: week, by: \.cardID)
        entries = Poem.library.compactMap { poem in
            guard let study = grouped[poem.id] else { return nil }
            return Entry(id: poem.id, title: poem.title, author: poem.author, attempts: study.count,
                         nextDue: progress.cards[poem.id]?.due)
        }
    }

    public func pdf(
        title: String, newLabel: String, reviewsLabel: String,
        streakLabel: String, emptyLabel: String
    ) throws -> Data {
        let rowsPerPage = 12
        let pages = max(1, (entries.count + rowsPerPage - 1) / rowsPerPage)
        let date = Date.FormatStyle(date: .abbreviated, time: .omitted)
        return try PDFCanvasBuilder.render(pageCount: pages) { context, box, index in
            func text(_ string: String, size: CGFloat, x: CGFloat, y: CGFloat) {
                let font = CTFontCreateUIFontForLanguage(.system, size, "zh-Hans" as CFString)
                let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font as Any]
                PDFCanvasBuilder.drawText(
                    NSAttributedString(string: string, attributes: attributes),
                    at: CGPoint(x: x, y: y), in: context
                )
            }
            text(title, size: 24, x: box.minX, y: box.maxY - 26)
            text("\(date.format(start)) – \(date.format(end))", size: 12, x: box.minX, y: box.maxY - 49)
            text("\(newLabel) \(newPoems)", size: 13, x: box.minX, y: box.maxY - 86)
            text("\(reviewsLabel) \(reviews)", size: 13, x: box.midX - 51, y: box.maxY - 86)
            text("\(streakLabel) \(streak)", size: 13, x: box.maxX - 132, y: box.maxY - 86)

            if entries.isEmpty {
                text(emptyLabel, size: 14, x: box.minX, y: box.maxY - 140)
            }
            let offset = index * rowsPerPage
            let range = offset..<min(entries.count, offset + rowsPerPage)
            for (position, entry) in entries[range].enumerated() {
                let top = box.maxY - 120 - CGFloat(position) * 47
                context.setStrokeColor(gray: 0.74, alpha: 1)
                context.setLineWidth(0.6)
                context.move(to: CGPoint(x: box.minX, y: top))
                context.addLine(to: CGPoint(x: box.maxX, y: top))
                context.strokePath()
                text(entry.title, size: 15, x: box.minX, y: top - 20)
                text(entry.author, size: 11, x: box.minX, y: top - 37)
                text("\(entry.attempts)", size: 12, x: box.midX + 12, y: top - 22)
                if let due = entry.nextDue {
                    text(date.format(due), size: 12, x: box.maxX - 135, y: top - 22)
                }
            }
            text("\(index + 1) / \(pages)", size: 10, x: box.maxX - 36, y: box.minY - 18)
        }
    }
}
