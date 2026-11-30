import Foundation
import Testing
@testable import PoemSproutCore

@Test func corpusHasOnePinyinPerCharacterAndOneValidAnswerPerPoem() {
    #expect(Poem.library.count == 20)
    #expect(Set(Poem.library.map(\.id)).count == Poem.library.count)
    for poem in Poem.library {
        #expect(poem.lines.count == 4)
        #expect(poem.lines.allSatisfy { $0.text.count == $0.pinyin.count })
        #expect(poem.question.options.filter(poem.question.accepts).count == 1)
        #expect(poem.question.options.allSatisfy { option in poem.lines.contains { $0.text == option } })
    }
}

@Test func corpusPreservesContextualMandarinReadings() throws {
    let earlyDeparture = try #require(Poem.library.first { $0.id == "leaving-white-emperor" })
    #expect(earlyDeparture.lines[0].pinyin.first == "zhāo")
    #expect(earlyDeparture.lines[1].pinyin.last == "huán")
    #expect(earlyDeparture.lines[3].pinyin[5] == "chóng")

    let egrets = try #require(Poem.library.first { $0.id == "orioles-and-egrets" })
    #expect(egrets.lines[1].pinyin[1] == "háng")
    #expect(egrets.lines[3].pinyin[1] == "bó")
}

@Test func dailyPoemFollowsTheLocalCalendar() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(secondsFromGMT: 8 * 3600))
    let day = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 30)))
    let evening = try #require(calendar.date(byAdding: .hour, value: 22, to: day))
    let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: day))
    let cycle = try #require(calendar.date(byAdding: .day, value: Poem.library.count, to: day))

    #expect(Poem.daily(at: day, calendar: calendar) == Poem.daily(at: evening, calendar: calendar))
    #expect(Poem.daily(at: day, calendar: calendar) != Poem.daily(at: tomorrow, calendar: calendar))
    #expect(Poem.daily(at: day, calendar: calendar) == Poem.daily(at: cycle, calendar: calendar))
    #expect(Poem.daily(at: Date(timeIntervalSinceReferenceDate: .infinity)) == Poem.library[0])
}
