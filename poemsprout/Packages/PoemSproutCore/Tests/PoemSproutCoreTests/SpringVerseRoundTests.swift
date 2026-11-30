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
