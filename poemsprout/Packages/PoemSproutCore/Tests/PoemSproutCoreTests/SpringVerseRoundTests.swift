import Testing
import PoemSproutCore

@Test func springRoundChecksTheThemeCanonicalVersesAndReuse() {
    var round = SpringVerseRound()
    #expect(round.remaining.count == 10)
    #expect(round.submit("床前明月光") == .missingTheme)
    #expect(round.submit("春天草很绿") == .unknownVerse)
    #expect(round.submit("春风吹又生。") == .accepted)
    #expect(round.submit("春 风 吹 又 生") == .repeated)
    #expect(round.used.map(\.text) == ["春风吹又生"])
    for _ in 0..<11 { round.takeComputerTurn() }
    #expect(round.remaining.isEmpty)
    #expect(Set(round.used.map(\.text)).count == 10)
}

@Test func eachThemeHasDistinctSourcedLinesAndChecksMembership() {
    for theme in SpringVerseRound.Theme.allCases {
        #expect(theme.isAvailable(hasMembership: true))
        #expect(theme.isAvailable(hasMembership: false) == (theme == .spring))
        var round = SpringVerseRound(theme: theme)
        let verses = round.remaining
        #expect(verses.count >= 2)
        #expect(Set(verses.map(\.text)).count == verses.count)
        for verse in verses {
            #expect(verse.text.contains(theme.rawValue) && !verse.source.isEmpty)
            #expect(round.submit(verse.text) == .accepted)
            #expect(round.submit(verse.text) == .repeated)
        }
        #expect(round.remaining.isEmpty)
    }
}
