import Foundation
import PoemSproutCore
import Testing

@Test func completedPoemsPersistAndBecomeDueAfterTheirInterval() throws {
    let date = try #require(ISO8601DateFormatter().date(from: "2026-11-30T12:00:00Z"))
    let calendar = Calendar(identifier: .iso8601)
    let url = URL.temporaryDirectory.appending(path: "PoemSprout-Test-\(UUID().uuidString)/study.json")
    defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
    let store = LocalPoemProgress(url: url)
    var progress = try store.load()
    let today = progress.todayPoem(at: date, calendar: calendar)
    let next = progress.record(today, mistakes: 0, at: date)
    #expect(next == date.addingTimeInterval(600))
    #expect(progress.duePoems(at: date).isEmpty)
    #expect(progress.todayPoem(at: date, calendar: calendar) == today)
    #expect(progress.duePoems(at: next) == [today])
    try store.save(progress)
    let reloaded = try store.load()
    #expect(reloaded == progress)
    #expect(reloaded.studied(today))
    #expect(reloaded.metrics(at: date, calendar: calendar).currentStreak == 1)
    #expect(reloaded.todayPoem(at: date.addingTimeInterval(86_400), calendar: calendar) != today)
}
