import Foundation

public struct StudyMetrics: Sendable, Equatable {
    public let dailyReviewCounts: [DateComponents: Int]
    public let currentStreak: Int
    public let longestStreak: Int
    /// Today first, including cards already overdue.
    public let upcomingDueCounts: [Int]

    public init(
        reviews: [FSRSReviewLog], cards: [FSRSCard], now: Date,
        calendar: Calendar = .current
    ) {
        let today = calendar.startOfDay(for: now)
        let components: Set<Calendar.Component> = [.era, .year, .month, .day]
        let firstVisibleDay = calendar.date(byAdding: .day, value: -364, to: today) ?? today
        var activity: [Date: Int] = [:]
        for review in reviews where review.reviewedAt <= now {
            activity[calendar.startOfDay(for: review.reviewedAt), default: 0] += 1
        }
        dailyReviewCounts = Dictionary(uniqueKeysWithValues: activity.compactMap { day, count in
            guard day >= firstVisibleDay else { return nil }
            return (calendar.dateComponents(components, from: day), count)
        })

        var previous: Date?
        var length = 0
        var longest = 0
        for day in activity.keys.sorted() {
            if let previous, calendar.date(byAdding: .day, value: 1, to: previous) == day {
                length += 1
            } else {
                length = 1
            }
            longest = max(longest, length)
            previous = day
        }
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)
        currentStreak = previous == today || previous == yesterday ? length : 0
        longestStreak = longest

        var dueCounts = Array(repeating: 0, count: 30)
        for card in cards where card.state != .new && card.due.timeIntervalSinceReferenceDate.isFinite {
            let dueDay = calendar.startOfDay(for: card.due)
            let days = max(0, calendar.dateComponents([.day], from: today, to: dueDay).day ?? 0)
            if dueCounts.indices.contains(days) { dueCounts[days] += 1 }
        }
        upcomingDueCounts = dueCounts
    }
}
