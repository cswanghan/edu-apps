import CardSeqCore
import Foundation
import Observation

@MainActor @Observable
final class IndexStore {
    private let storage = LocalCardLibrary(url: URL.applicationSupportDirectory.appending(path: "CardSeq/index.json"))
    private(set) var library: CardLibrary
    private(set) var loadFailed = false

    init() {
        do {
            library = try storage.load() ?? CardLibrary(cards: [
                StudyCard(front: String(localized: "cardseq.example.one.front"), back: String(localized: "cardseq.example.one.back")),
                StudyCard(front: String(localized: "cardseq.example.two.front"), back: String(localized: "cardseq.example.two.back")),
                StudyCard(front: String(localized: "cardseq.example.three.front"), back: String(localized: "cardseq.example.three.back"))
            ])
        } catch {
            library = CardLibrary()
            loadFailed = true
        }
    }

    func addCloze(_ source: String, in deck: CardDeck) throws {
        var updated = library
        try updated.addCloze(source, in: deck)
        try persist(updated)
    }

    func add(front: String, back: String, in deck: CardDeck) throws {
        var updated = library
        try updated.add(front: front, back: back, in: deck)
        try persist(updated)
    }

    func createDeck(_ name: String) throws -> CardDeck {
        var updated = library
        let deck = try updated.createDeck(name)
        try persist(updated)
        return deck
    }

    func rate(card id: StudyCard.ID, _ rating: StudyRating) throws -> CardLibrary.ReviewUndo {
        var updated = library
        let undo = try updated.rate(card: id, rating, at: .now)
        try persist(updated)
        return undo
    }

    func undo(_ review: CardLibrary.ReviewUndo) throws {
        var updated = library
        try updated.undo(review)
        try persist(updated)
    }

    func delete(card id: StudyCard.ID) throws {
        var updated = library
        updated.remove(card: id)
        try persist(updated)
    }

    func importCards(_ data: Data, format: CardExchangeFormat, csvDeck: CardDeck) throws -> Int {
        let updated = try CardExchange.importCards(data, format: format, into: library, csvDeck: csvDeck)
        let count = updated.cards.count - library.cards.count
        try persist(updated)
        return count
    }

    private func persist(_ updated: CardLibrary) throws {
        try storage.save(updated)
        library = updated
    }
}
