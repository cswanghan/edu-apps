import CardSeqCore
import EduStore
import Foundation
import Observation

@MainActor @Observable
final class IndexStore {
    let entitlements = EntitlementManager(catalog: [
        .init(id: "com.hanwang.cardseq.pro.monthly", kind: .subscriptionMonthly, grantsPro: true),
        .init(id: "com.hanwang.cardseq.pro.yearly", kind: .subscriptionYearly, grantsPro: true),
        .init(id: "com.hanwang.cardseq.pro.lifetime", kind: .lifetime, grantsPro: true)
    ])
    private var cardLimit: Int { entitlements.snapshot.isPro ? .max : CardLibrary.capacity }

    private let storage = LocalCardLibrary(url: URL.applicationSupportDirectory.appending(path: "CardSeq/index.json"))
    let media = CardMediaFiles()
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
        try updated.addCloze(source, in: deck, capacity: cardLimit)
        try persist(updated)
    }

    func add(front: String, back: String, in deck: CardDeck) throws {
        var updated = library
        try updated.add(front: front, back: back, in: deck, capacity: cardLimit)
        try persist(updated)
    }

    func createDeck(_ name: String) throws -> CardDeck {
        var updated = library
        let deck = try updated.createDeck(name)
        guard entitlements.snapshot.isPro else { throw CardLibraryError.capacityReached }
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
        let updated = try CardExchange.importCards(data, format: format, into: library, csvDeck: csvDeck, capacity: cardLimit)
        if !entitlements.snapshot.isPro, !Set(updated.namedDecks).isSubset(of: Set(library.namedDecks)) {
            throw CardLibraryError.capacityReached
        }
        let incoming = updated.cards.dropFirst(library.cards.count)
        let assets = format == .json ? try CardExchange.backupMedia(from: data) : [:]
        try media.install(assets, for: incoming) { try persist(updated) }
        return incoming.count
    }

    func importPack(_ pack: APKGImport, keepSpacing: Bool) throws -> Int {
        guard entitlements.snapshot.isPro else { throw CardLibraryError.capacityReached }
        let updated = try pack.adding(to: library, keepSpacing: keepSpacing)
        let incoming = updated.cards.dropFirst(library.cards.count)
        try media.install(pack.images, for: incoming) { try persist(updated) }
        return incoming.count
    }

    private func persist(_ updated: CardLibrary) throws {
        try storage.save(updated)
        library = updated
    }
}
