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

    func add(front: String, back: String) throws {
        var updated = library
        try updated.add(front: front, back: back)
        try persist(updated)
    }

    func rate(card id: StudyCard.ID, _ rating: StudyRating) throws {
        var updated = library
        try updated.rate(card: id, rating, at: .now)
        try persist(updated)
    }

    func delete(card id: StudyCard.ID) throws {
        var updated = library
        updated.remove(card: id)
        try persist(updated)
    }

    private func persist(_ updated: CardLibrary) throws {
        try storage.save(updated)
        library = updated
    }
}
