import CardSeqCore
import Foundation
import Testing

@Test func nestedDecksRetainExistingCardsAndHaveSeparateDailyLimits() throws {
    var library = CardLibrary()
    try library.add(front: "Original question", back: "Original answer")
    let french = try library.createDeck(" Languages :: French ")
    let german = try library.createDeck("Languages::German")
    #expect(library.decks == [.original, .named("Languages"), french, german])
    #expect(throws: CardLibraryError.duplicateDeck) { try library.createDeck("Languages::French") }
    #expect(throws: CardLibraryError.invalidDeckName) { try library.createDeck("Languages::") }
    #expect(throws: CardLibraryError.missingDeck) {
        try library.add(front: "A", back: "B", in: .named("Missing"))
    }
    try library.add(front: "French question", back: "French answer", in: french)
    try library.add(front: "German question", back: "German answer", in: german)
    #expect(library.cards(in: .named("Languages")).count == 2)
    let at = Date(timeIntervalSince1970: 1_796_040_000)
    let first = try #require(library.cards(in: french).first)
    try library.rate(card: first.id, .easy, at: at)
    #expect(library.reviewQueue(at: at, newLimit: 1, deck: .named("Languages")).isEmpty)
    #expect(library.reviewQueue(at: at, newLimit: 1, deck: german).map(\.front) == ["German question"])
    #expect(library.reviewQueue(at: at, newLimit: 1, deck: .original).map(\.front) == ["Original question"])
}

@Test func backupRestoresDecksAndCSVTargetsTheSelectedDeck() throws {
    var library = CardLibrary()
    let deck = try library.createDeck("Languages::French")
    let empty = try library.createDeck("Languages::Spanish")
    try library.add(front: "Default", back: "A")
    let input = Data("front,back\nBonjour,Hello\n".utf8)
    let imported = try CardExchange.importCards(input, format: .csv, into: library, csvDeck: deck)
    let csv = try CardExchange.encode(imported, format: .csv, csvDeck: deck)
    #expect(String(decoding: csv, as: UTF8.self).contains("Bonjour"))
    #expect(!String(decoding: csv, as: UTF8.self).contains("Default"))
    let backup = try CardExchange.encode(imported, format: .json)
    let restored = try CardExchange.importCards(backup, format: .json, into: CardLibrary())
    #expect(restored == imported)
    #expect(restored.decks.contains(empty))
}
