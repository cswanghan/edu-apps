import CardSeqCore
import Foundation
import Testing

@Test func csvRoundTripsQuotedUnicodeAndNewlines() throws {
    var source = CardLibrary()
    try source.add(front: "问，候\n第二行", back: "a \"quotation\", and punctuation")
    let data = try CardExchange.encode(source, format: .csv)
    let reconstructed = try CardExchange.importCards(data, format: .csv, into: CardLibrary())
    #expect(reconstructed.cards.first?.front == source.cards.first?.front)
    #expect(reconstructed.cards.first?.back == source.cards.first?.back)
}

@Test func csvAcceptsBOMAndLeavesLibraryUnchangedOnMalformedInput() throws {
    let initial = CardLibrary(cards: [StudyCard(front: "Existing", back: "Answer")])
    let data = Data("\u{FEFF}front,back\r\n第一张,回答\r\n\"未结束".utf8)
    #expect(throws: CardExchangeError.malformedCSV) {
        try CardExchange.importCards(data, format: .csv, into: initial)
    }
    let valid = Data("\u{FEFF}front,back\r\n第一张,回答\r\n".utf8)
    let result = try CardExchange.importCards(valid, format: .csv, into: initial)
    #expect(result.cards.map(\.front) == ["Existing", "第一张"])
}

@Test func jsonRetainsReviewStateAndDoesNotDuplicateIdentity() throws {
    let card = StudyCard(front: "Question", back: "Answer")
    var library = CardLibrary(cards: [card])
    try library.rate(card: card.id, .easy, at: Date(timeIntervalSince1970: 1_796_040_000))
    let data = try CardExchange.encode(library, format: .json)
    let restored = try CardExchange.importCards(data, format: .json, into: CardLibrary())
    #expect(restored == library)
    #expect(try CardExchange.importCards(data, format: .json, into: restored) == restored)
}

@Test func proCapacityIsUsedForCardsClozeAndImport() throws {
    let full = CardLibrary(cards: (1...CardLibrary.capacity).map { StudyCard(front: "Question " + String($0), back: "Answer") })
    var library = full
    #expect(throws: CardLibraryError.capacityReached) { try library.add(front: "Cloud", back: "云") }
    try library.add(front: "Cloud", back: "云", capacity: .max)
    try library.addCloze("{{c1::red}} and {{c2::blue}}", capacity: .max)
    let csv = Data("front,back\nSky,天空\n".utf8)
    let imported = try CardExchange.importCards(csv, format: .csv, into: library, capacity: .max)
    #expect(imported.cards.count == CardLibrary.capacity + 4)
    let backup = try CardExchange.encode(imported, format: .json)
    #expect(try CardExchange.importCards(backup, format: .json, into: imported) == imported)
}
