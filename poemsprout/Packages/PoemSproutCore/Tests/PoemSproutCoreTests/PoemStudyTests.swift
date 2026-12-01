import Foundation
import Testing
@testable import PoemSproutCore

@Test func corpusHasOnePinyinPerCharacterAndOneValidAnswerPerPoem() {
    #expect(Poem.hasCompleteCatalogue)
    #expect(Poem.library.count == 155)
    #expect(Poem.accessible(hasMembership: false).map(\.id) == Poem.originalLibrary.map(\.id))
    #expect(Poem.library.filter(\.isFree).count == 20)
    #expect(Poem.library.compactMap { $0.reference?.recommendationNumber }.sorted() == Array(1...75))
    #expect(Set(Poem.library.map(\.id)).count == Poem.library.count)
    #expect(Set(Poem.library.map { $0.lines.map(\.text).joined() }).count == Poem.library.count)
    for poem in Poem.library {
        #expect(poem.reference?.textEdition.isEmpty == false)
        #expect(poem.lines.count >= 4)
        #expect(poem.lines.allSatisfy { $0.text.count == $0.pinyin.count })
        #expect(poem.lines.flatMap(\.pinyin).allSatisfy { !$0.isEmpty && $0.allSatisfy(\.isLetter) })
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

    let homecoming = try #require(Poem.library.first { $0.id == "homecoming-he" })
    #expect(homecoming.lines[0].pinyin.first == "shào")
    let song = try #require(Poem.library.first { $0.id == "chile-song" })
    #expect(song.lines.last?.pinyin[4] == "xiàn")
    let guazhou = try #require(Poem.library.first { $0.id == "moor-guazhou" })
    #expect(guazhou.lines[1].pinyin[5] == "chóng")
}

@Test func dailyPoemFollowsTheLocalCalendar() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(secondsFromGMT: 8 * 3600))
    let day = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 30)))
    let evening = try #require(calendar.date(byAdding: .hour, value: 22, to: day))
    let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: day))
    let cycle = try #require(calendar.date(byAdding: .day, value: Poem.accessible(hasMembership: false).count, to: day))

    #expect(Poem.daily(at: day, calendar: calendar) == Poem.daily(at: evening, calendar: calendar))
    #expect(Poem.daily(at: day, calendar: calendar) != Poem.daily(at: tomorrow, calendar: calendar))
    #expect(Poem.daily(at: day, calendar: calendar) == Poem.daily(at: cycle, calendar: calendar))
    #expect(Poem.daily(at: Date(timeIntervalSinceReferenceDate: .infinity)) == Poem.library[0])
}

@Test func searchFindsClassicalTitlesAuthorsAndVersesInBothScripts() {
    #expect(Poem.search("咏鵝").map(\.id) == ["song-of-the-goose"])
    #expect(Poem.search("兩山排闥送青來").map(\.id) == ["master-huyin-wall"])
    #expect(Poem.search("白居易 露似真珠").map(\.id) == ["dusk-river-song"])
    #expect(Poem.search("壓根不存在的詩句").isEmpty)
}

@Test func storedMemberPracticeIsRetainedButExcludedWhenAccessLapses() throws {
    let paid = try #require(Poem.library.first { $0.id == "long-song" })
    var progress = PoemProgress()
    let date = Date(timeIntervalSince1970: 1_700_000_000)
    let due = progress.record(paid, mistakes: 0, at: date)
    progress = try JSONDecoder().decode(PoemProgress.self, from: JSONEncoder().encode(progress))
    #expect(progress.studied(paid))
    #expect(progress.todayPoem(at: date).isFree)
    #expect(progress.todayPoem(at: date, hasMembership: true) == paid)
    #expect(progress.duePoems(at: due).isEmpty)
    #expect(progress.duePoems(at: due, hasMembership: true) == [paid])
    #expect(!SpringVerseRound(hasMembership: false).remaining.contains { $0.text == "春山多胜事" })
    #expect(SpringVerseRound(hasMembership: true).remaining.count > SpringVerseRound(hasMembership: false).remaining.count)
}
