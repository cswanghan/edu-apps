import Testing
import ZippCore

@Test func readingJournalShowsMeasuredAndEffectiveSpeedSeparately() throws {
    let passage = try #require(ReadingPassage.library.first)
    let assessed = try #require(ReadingJournalEntry(passage: passage, words: 120, seconds: 24, comprehension: 0.75))
    #expect(assessed.averageWPM == 300)
    #expect(assessed.effectiveWPM == 225)
    let unassessed = try #require(ReadingJournalEntry(passage: passage, words: 120, seconds: 24, comprehension: nil))
    #expect(unassessed.effectiveWPM == nil)
    #expect(ReadingJournalEntry(passage: passage, words: 120, seconds: 0, comprehension: nil) == nil)
    #expect(ReadingJournalEntry(passage: passage, words: 120, seconds: 24, comprehension: 1.1) == nil)
    #expect(ReadingJournalEntry.countWords("There are four words.") == 4)
}
