import CardSeqCore
import Foundation
import GRDB
import Testing
import ZIPFoundation

@Suite(.serialized)
struct APKGImporterTests {
    @Test func legacyCardsKeepDeckHierarchyAndEnterReview() throws {
        try withScratch { scratch in
            let package = try makePackage(in: scratch, database: "collection.anki2", cards: """
                INSERT INTO notes VALUES
                    (10, 1, 'What is &amp; why?<br><script>wrong()</script><b>Second line</b>' || char(31) || 'Answer'),
                    (11, 2, 'Water is {{c1::H₂O::formula}}, with {{c2::two atoms}} of hydrogen.' || char(31) || 'Extra note');
                INSERT INTO cards VALUES
                    (100, 10, 20, 0, 0, 0, 0, 0, 0),
                    (101, 11, 20, 0, 0, 0, 0, 0, 0),
                    (102, 11, 20, 1, 0, 0, 0, 0, 0),
                    (103, 10, 20, 2, 0, 0, 0, 0, 0);
                """)
            let preview = try APKGImporter.read(package)
            #expect(preview.cardCount == 3)
            #expect(preview.skippedCount == 1)
            #expect(preview.deckPaths == ["Chemistry::Formulas"])
            #expect(preview.restorableCount == 0)

            let unrelated = StudyCard(front: "Existing", back: "Keep")
            var library = try preview.adding(to: CardLibrary(cards: [unrelated]))
            #expect(library.namedDecks == ["Chemistry", "Chemistry::Formulas"])
            #expect(library.cards[0] == unrelated)
            #expect(library.cards[1].front == "What is & why?\nSecond line")
            #expect(library.cards[2].front == "Water is [ formula ], with two atoms of hydrogen.")
            #expect(library.cards[2].back.hasSuffix("Extra note"))
            #expect(library.cards[2].cloze?.noteID == library.cards[3].cloze?.noteID)

            let deck = CardDeck.named("Chemistry")
            let tick = Date(timeIntervalSince1970: 1_751_680_000)
            let queue = library.reviewQueue(at: tick, deck: deck)
            #expect(queue.count == 2)
            let studied = try #require(queue.first(where: { $0.cloze != nil }))
            try library.rate(card: studied.id, .good, at: tick)
            #expect(library.reviewLogs.count == 1)
            #expect(library.cards.first(where: { $0.id == studied.id })?.nextReview != nil)
            #expect(try preview.adding(to: library) == library)
        }
    }

    @Test func newerLegacyFilenameMapsSafeImagesAndBacksThemUp() throws {
        try withScratch { scratch in
            let png = try tinyPNG()
            let files = [
                "0": png, "1": png, "2": png, "3": Data("<svg/>".utf8),
                "media": Data(#"{"0":"diagram.png","1":"diagram copy.png","2":"../outside.png","3":"shape.svg"}"#.utf8),
            ]
            let package = try makePackage(in: scratch, database: "collection.anki21", cards: """
                INSERT INTO notes VALUES
                    (10, 1, '<img src="diagram.png"><img src="https://example.org/unavailable.png"><img src="../outside.png">' ||
                        char(31) || 'See <img src="diagram%20copy.png"><img src="shape.svg">');
                INSERT INTO cards VALUES (100, 10, 20, 0, 0, 0, 0, 0, 0);
                """, files: files)
            let preview = try APKGImporter.read(package)
            let imageID = try #require(CardRasterImage.id(for: png))
            #expect(CardRasterImage.isID(imageID))
            #expect(!CardRasterImage.isID(String(repeating: "Z", count: 64)))
            #expect(!CardRasterImage.isID("../diagram.png"))
            #expect(CardRasterImage.id(for: Data()) == nil)
            #expect(CardRasterImage.id(for: Data("<svg/>".utf8)) == nil)
            #expect(preview.images == [imageID: png])
            let library = try preview.adding(to: CardLibrary())
            let card = try #require(library.cards.first)
            #expect(card.front.isEmpty)
            #expect(card.back == "See")
            #expect(card.images?.front == [imageID])
            #expect(card.images?.back == [imageID])
            let backup = try CardExchange.encode(library, format: .json, media: preview.images)
            #expect(try CardExchange.backupMedia(from: backup) == [imageID: png])
            #expect(try CardExchange.importCards(backup, format: .json, into: CardLibrary()) == library)
            let old = try CardExchange.encode(CardLibrary(cards: [StudyCard(front: "Old", back: "Text")]), format: .json)
            #expect(try CardExchange.backupMedia(from: old).isEmpty)
        }
    }

    @Test func standardReverseCardPreservesFieldOrderAndCleansMarkup() throws {
        try withScratch { scratch in
            let package = try makePackage(in: scratch, database: "collection.anki2", cards: """
                UPDATE col SET models = '{"1":{"type":0,"flds":[{"name":"Front"},{"name":"Back"}],
                  "tmpls":[{"ord":0,"qfmt":"{{Front}}"},{"ord":1,"qfmt":"<div>{{Back}}</div>"}]}}';
                INSERT INTO notes VALUES
                  (10, 1, '<img title="no source"><style>hidden</style>A &lt; B &#215; &#x3B2; &unknown;' ||
                    char(31) || '<!--quiet-->B [sound:lecture.mp3]');
                INSERT INTO cards VALUES
                  (100, 10, 20, 0, 0, 0, 0, 0, 0), (101, 10, 20, 1, 0, 0, 0, 0, 0),
                  (102, 10, 99, 0, 0, 0, 0, 0, 0);
                """)
            let preview = try APKGImporter.read(package)
            let library = try preview.adding(to: CardLibrary())
            #expect(preview.skippedCount == 1)
            #expect(library.cards.map(\.front) == ["A < B × β &unknown;", "B"])
            #expect(library.cards.map(\.back) == ["B", "A < B × β &unknown;"])
        }
    }

    @Test func importsOnlySupportedReviewSpacingWithoutInventingHistory() throws {
        try withScratch { scratch in
            let package = try makePackage(in: scratch, database: "collection.anki21", cards: """
                INSERT INTO notes VALUES (10, 1, 'Question' || char(31) || 'Answer');
                INSERT INTO cards VALUES (100, 10, 20, 0, 8, 3, 1, 2, 0);
                INSERT INTO revlog VALUES (1735689600000, 100, 4);
                INSERT INTO revlog VALUES (1735776000000, 100, 3);
                """)
            let preview = try APKGImporter.read(package)
            #expect(preview.restorableCount == 1)
            let first = try preview.adding(to: CardLibrary())
            #expect(first.cards[0].nextReview == nil)
            let kept = try preview.adding(to: CardLibrary(), keepSpacing: true)
            let review = try #require(kept.cards[0].lastReview)
            #expect(review.date == Date(timeIntervalSince1970: 1_735_776_000))
            #expect(review.rating == .good)
            #expect(kept.cards[0].nextReview == review.date.addingTimeInterval(8 * 86_400))
            #expect(kept.reviewLogs.isEmpty)
        }
    }

    @Test func packageWithCompressedCollectionDoesNotUseItsLegacyPlaceholder() throws {
        try withScratch { scratch in
            let package = try makePackage(in: scratch, database: "collection.anki2", files: [
                "collection.anki21b": Data([0x28, 0xb5, 0x2f, 0xfd]),
            ])
            #expect(throws: APKGImportError.unsupportedCompressedSchema) { try APKGImporter.read(package) }
        }
    }

    @Test func rejectsTraversalAndRepeatedEntryNames() throws {
        try withScratch { scratch in
            let unsafe = scratch.appendingPathComponent("unsafe.apkg")
            let unsafeArchive = try Archive(url: unsafe, accessMode: .create)
            try add(Data("in a directory".utf8), as: "../outside.txt", to: unsafeArchive)
            #expect(throws: APKGImportError.unsafeArchive) { try APKGImporter.read(unsafe) }
            #expect(!FileManager.default.fileExists(atPath: scratch.deletingLastPathComponent().appendingPathComponent("outside.txt").path))

            let duplicate = scratch.appendingPathComponent("duplicate.apkg")
            let duplicateArchive = try Archive(url: duplicate, accessMode: .create)
            try add(Data("a".utf8), as: "media", to: duplicateArchive)
            try add(Data("b".utf8), as: "media", to: duplicateArchive)
            #expect(throws: APKGImportError.unsafeArchive) { try APKGImporter.read(duplicate) }
        }
    }

    @Test func checksArchiveLengthAndMalformedZipBeforeOpeningDatabase() throws {
        try withScratch { scratch in
            let broken = scratch.appendingPathComponent("broken.apkg")
            try Data("not a zip".utf8).write(to: broken)
            #expect(throws: APKGImportError.invalidArchive) { try APKGImporter.read(broken) }
            let oversized = scratch.appendingPathComponent("oversized.apkg")
            let zip = try Archive(url: oversized, accessMode: .create)
            try add(Data(repeating: 0, count: 15 * 1024 * 1024 + 1), as: "0", to: zip)
            #expect(throws: APKGImportError.sizeLimit) { try APKGImporter.read(oversized) }
        }
    }

    @Test func rejectsSchemaViewsAndCleansUpScratchAfterRead() throws {
        try withScratch { scratch in
            let package = try makePackage(in: scratch, database: "collection.anki2", cards: """
                DROP TABLE cards;
                CREATE VIEW cards AS SELECT 0 AS id;
                """)
            let temp = FileManager.default.temporaryDirectory
            let before = try FileManager.default.contentsOfDirectory(atPath: temp.path).filter { $0.hasPrefix("cardseq-apkg-") }
            #expect(throws: APKGImportError.unsupportedCollection) { try APKGImporter.read(package) }
            let after = try FileManager.default.contentsOfDirectory(atPath: temp.path).filter { $0.hasPrefix("cardseq-apkg-") }
            #expect(Set(before) == Set(after))
        }
    }

    private func withScratch(_ body: (URL) throws -> Void) throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: path, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: path) }
        try body(path)
    }

    private func makePackage(
        in scratch: URL, database filename: String, cards: String = "", files: [String: Data] = [:]
    ) throws -> URL {
        let sqlite = scratch.appendingPathComponent("fixture.sqlite")
        let queue = try DatabaseQueue(path: sqlite.path)
        try queue.write { db in
            try db.execute(sql: """
                CREATE TABLE col(decks TEXT, models TEXT);
                CREATE TABLE notes(id INTEGER PRIMARY KEY, mid INTEGER, flds TEXT);
                CREATE TABLE cards(id INTEGER PRIMARY KEY, nid INTEGER, did INTEGER, ord INTEGER,
                                   ivl INTEGER, reps INTEGER, lapses INTEGER, queue INTEGER, odid INTEGER);
                CREATE TABLE revlog(id INTEGER PRIMARY KEY, cid INTEGER, ease INTEGER);
                INSERT INTO col VALUES ('{"20":{"name":"Chemistry::Formulas"}}', '{"1":{"type":0},"2":{"type":1}}');
                """)
            if !cards.isEmpty { try db.execute(sql: cards) }
        }
        let package = scratch.appendingPathComponent("deck.apkg")
        let zip = try Archive(url: package, accessMode: .create)
        try add(Data(contentsOf: sqlite), as: filename, to: zip)
        for (name, bytes) in files { try add(bytes, as: name, to: zip) }
        return package
    }

    private func add(_ bytes: Data, as name: String, to archive: Archive) throws {
        try archive.addEntry(with: name, type: .file, uncompressedSize: Int64(bytes.count), compressionMethod: .deflate) {
            position, count in
            let start = Int(position)
            return bytes.subdata(in: start..<(start + count))
        }
    }

    private func tinyPNG() throws -> Data {
        try #require(Data(base64Encoded:
            "iVBORw0KGgoAAAANSUhEUgAAACQAAAAYCAIAAAAd2sgZAAAAJklEQVR4nGOQKXSnG2IYtWzUslHLRi0btWzUslHLRi0btWyoWgYAEVDLn19D6/YAAAAASUVORK5CYII="))
    }
}
