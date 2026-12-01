import CardSeqCore
import Foundation

struct CardMediaFiles {
    private let directory = URL.applicationSupportDirectory.appending(path: "CardSeqMedia", directoryHint: .isDirectory)

    func url(for id: String) -> URL? {
        CardRasterImage.isID(id) ? directory.appending(path: id, directoryHint: .notDirectory) : nil
    }

    func backup(for library: CardLibrary) throws -> [String: Data] {
        var result: [String: Data] = [:]
        for id in references(in: library.cards) {
            guard let file = url(for: id) else { throw CardExchangeError.malformedMedia }
            result[id] = try Data(contentsOf: file, options: .mappedIfSafe)
        }
        return result
    }

    /// Publish the library only after its new images are available. Existing assets are never replaced.
    func install(_ images: [String: Data], for cards: ArraySlice<StudyCard>, save: () throws -> Void) throws {
        var created: [URL] = []
        do {
            for id in references(in: cards) {
                guard let destination = url(for: id) else { throw CardExchangeError.malformedMedia }
                if FileManager.default.fileExists(atPath: destination.path) { continue }
                guard let bytes = images[id], CardRasterImage.id(for: bytes) == id
                else { throw CardExchangeError.malformedMedia }
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try bytes.write(to: destination, options: .atomic)
                created.append(destination)
            }
            try save()
        } catch {
            for file in created { try? FileManager.default.removeItem(at: file) }
            throw error
        }
    }

    private func references(in cards: some Sequence<StudyCard>) -> Set<String> {
        Set(cards.flatMap { card in (card.images?.front ?? []) + (card.images?.back ?? []) })
    }
}
