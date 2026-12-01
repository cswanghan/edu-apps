import CryptoKit
import Foundation
import GRDB
import ZIPFoundation

public enum APKGImportError: Error, Equatable, Sendable {
    case invalidArchive, unsafeArchive, sizeLimit
    case unsupportedCompressedSchema, unsupportedCollection, noSupportedCards
}

public struct APKGImport: Sendable {
    struct Card: Sendable {
        let value: StudyCard
        let previous: Previous?
    }

    struct Previous: Sendable {
        let review: StudyCard.Review
        let days: Int
        let repetitions: Int
        let lapses: Int
    }

    let cards: [Card]
    public let skippedCount: Int
    public let images: [String: Data]

    public var cardCount: Int { cards.count }
    public var deckPaths: [String] { Set(cards.compactMap { $0.value.deckPath }).sorted() }
    public var restorableCount: Int { cards.count(where: { $0.previous != nil }) }

    public func adding(to library: CardLibrary, keepSpacing: Bool = false) throws -> CardLibrary {
        let imported = cards.map { row in
            var card = row.value
            if keepSpacing, let previous = row.previous {
                card.restoreReview(previous.review, intervalDays: previous.days, repetitions: previous.repetitions, lapses: previous.lapses)
            }
            return card
        }
        var updated = library
        try updated.merge(from: CardLibrary(cards: imported), capacity: .max)
        return updated
    }
}

public enum APKGImporter {
    private static let totalLimit = 500 * 1024 * 1024
    private static let fileLimit = CardRasterImage.fileSizeLimit
    private static let metadataLimit = 4 * 1024 * 1024
    private static let entryLimit = 50_000
    private static let rowLimit = 50_000
    private static let textLimit = 256 * 1024
    private static let imageTotalLimit = 64 * 1024 * 1024
    private static let processedTextLimit = 64 * 1024 * 1024

    private struct Deck: Decodable { let name: String }

    private struct Model: Decodable {
        struct Field: Decodable { let name: String }
        struct Template: Decodable {
            let qfmt: String?
            let ord: Int?
        }
        let type: Int
        let flds: [Field]?
        let tmpls: [Template]?

        func reversesFields(at ordinal: Int) -> Bool {
            guard ordinal == 1, let flds, flds.count == 2,
                  let template = tmpls?.first(where: { $0.ord == ordinal }),
                  let question = template.qfmt else { return false }
            // Render ordinary reversed cards without executing their templates.
            return APKGHTML(question).text == "{{\(flds[1].name)}}"
        }
    }

    public static func read(_ url: URL) throws -> APKGImport {
        let properties = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard properties.isRegularFile == true, properties.isSymbolicLink != true,
              let size = properties.fileSize, size > 0 else { throw APKGImportError.invalidArchive }
        guard size <= totalLimit else { throw APKGImportError.sizeLimit }

        let archive: Archive
        do { archive = try Archive(url: url, accessMode: .read) }
        catch { throw APKGImportError.invalidArchive }

        let entries = try indexedEntries(in: archive)
        let collection: Entry
        if let preferred = entries["collection.anki21"] {
            collection = preferred
        } else if entries["collection.anki21b"] != nil {
            // Current-format archives may also contain an older-format placeholder.
            throw APKGImportError.unsupportedCompressedSchema
        } else if let legacy = entries["collection.anki2"] {
            collection = legacy
        } else {
            throw APKGImportError.unsupportedCollection
        }

        let scratch = FileManager.default.temporaryDirectory.appendingPathComponent("cardseq-apkg-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: scratch) }
        let database = scratch.appendingPathComponent("collection.sqlite")
        try write(collection, from: archive, to: database)

        let mediaEntries = try mediaIndex(from: archive, using: entries)
        let media = MediaReader(archive: archive, entries: mediaEntries)
        var config = Configuration()
        config.readonly = true
        config.foreignKeysEnabled = false
        config.prepareDatabase { db in
            try db.execute(sql: "PRAGMA trusted_schema=OFF")
        }
        do {
            let queue = try DatabaseQueue(path: database.path, configuration: config)
            return try queue.read { db in
                try readCards(db, media: media)
            }
        } catch let failure as APKGImportError {
            throw failure
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw APKGImportError.unsupportedCollection
        }
    }

    private static func indexedEntries(in archive: Archive) throws -> [String: Entry] {
        var indexed: [String: Entry] = [:]
        var names: Set<String> = []
        var byteCount: UInt64 = 0
        for entry in archive {
            try Task.checkCancellation()
            guard names.count < entryLimit else { throw APKGImportError.sizeLimit }
            let path = entry.path
            let clean = entry.type == .directory && path.hasSuffix("/") ? String(path.dropLast()) : path
            guard !clean.isEmpty, clean.utf8.count <= 1024, !clean.contains("\\"),
                  !clean.contains(":"), !clean.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains),
                  clean.split(separator: "/", omittingEmptySubsequences: false).allSatisfy({
                      !$0.isEmpty && $0 != "." && $0 != ".."
                  }), names.insert(clean).inserted,
                  entry.type == .file || entry.type == .directory else { throw APKGImportError.unsafeArchive }
            let size = entry.uncompressedSize
            guard size <= UInt64(fileLimit), size <= UInt64(totalLimit) - byteCount
            else { throw APKGImportError.sizeLimit }
            byteCount += size
            if entry.type == .file { indexed[path] = entry }
        }
        guard !indexed.isEmpty else { throw APKGImportError.invalidArchive }
        return indexed
    }

    private static func chunks(
        of entry: Entry, in archive: Archive, limit: Int, consume: (Data) throws -> Void
    ) throws {
        guard entry.uncompressedSize <= UInt64(limit) else { throw APKGImportError.sizeLimit }
        let length = Int(entry.uncompressedSize)
        var written = 0
        do {
            let crc = try archive.extract(entry, bufferSize: 64 * 1024) { chunk in
                try Task.checkCancellation()
                guard chunk.count <= length - written else { throw APKGImportError.invalidArchive }
                written += chunk.count
                try consume(chunk)
            }
            guard length == written, crc == entry.checksum else { throw APKGImportError.invalidArchive }
        } catch is CancellationError {
            throw CancellationError()
        } catch let failure as APKGImportError {
            throw failure
        } catch {
            throw APKGImportError.invalidArchive
        }
    }

    private static func write(_ entry: Entry, from archive: Archive, to url: URL) throws {
        guard FileManager.default.createFile(atPath: url.path, contents: nil)
        else { throw CocoaError(.fileWriteUnknown) }
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try chunks(of: entry, in: archive, limit: fileLimit) { try handle.write(contentsOf: $0) }
        let reader = try FileHandle(forReadingFrom: url)
        defer { try? reader.close() }
        let header = Data("SQLite format 3\0".utf8)
        guard try reader.read(upToCount: header.count) == header else { throw APKGImportError.unsupportedCollection }
    }

    private static func mediaIndex(from archive: Archive, using entries: [String: Entry]) throws -> [String: Entry] {
        guard let mapping = entries["media"] else { return [:] }
        var bytes = Data()
        try chunks(of: mapping, in: archive, limit: metadataLimit) { bytes.append($0) }
        guard let mapping = try? JSONDecoder().decode([String: String].self, from: bytes)
        else { throw APKGImportError.unsupportedCollection }
        var media: [String: Entry] = [:]
        for (entryName, filename) in mapping {
            guard !entryName.isEmpty, entryName.utf8.allSatisfy({ (48...57).contains($0) }),
                  plainFilename(filename), let entry = entries[entryName] else { continue }
            guard media.updateValue(entry, forKey: filename) == nil else { throw APKGImportError.unsafeArchive }
        }
        return media
    }

    private static func plainFilename(_ filename: String) -> Bool {
        !filename.isEmpty && filename.utf8.count <= 255 && filename != "." && filename != ".." &&
            !filename.contains("/") && !filename.contains("\\") && !filename.contains(":") &&
            !filename.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
    }

    private final class MediaReader {
        let archive: Archive
        let entries: [String: Entry]
        var images: [String: Data] = [:]
        private var filenames: [String: String] = [:]
        private var ignored: Set<String> = []
        private var total = 0

        init(archive: Archive, entries: [String: Entry]) {
            self.archive = archive
            self.entries = entries
        }

        func resolve(_ names: [String]) throws -> [String] {
            var found: Set<String> = []
            var result: [String] = []
            for name in names {
                let filename = entries[name] == nil ? name.removingPercentEncoding ?? name : name
                guard plainFilename(filename), !ignored.contains(filename) else { continue }
                if let id = filenames[filename] {
                    if found.insert(id).inserted { result.append(id) }
                    continue
                }
                guard let entry = entries[filename] else { continue }
                let ext = (filename as NSString).pathExtension.lowercased()
                guard ["png", "jpg", "jpeg", "webp"].contains(ext) else { continue }
                var bytes = Data()
                try chunks(of: entry, in: archive, limit: fileLimit) { bytes.append($0) }
                guard let id = CardRasterImage.id(for: bytes) else {
                    ignored.insert(filename)
                    continue
                }
                if images[id] == nil {
                    guard bytes.count <= imageTotalLimit - total else { throw APKGImportError.sizeLimit }
                    images[id] = bytes
                    total += bytes.count
                }
                filenames[filename] = id
                if found.insert(id).inserted { result.append(id) }
            }
            return result
        }
    }

    private static func readCards(_ db: Database, media: MediaReader) throws -> APKGImport {
        let objects = try Row.fetchAll(db, sql: "PRAGMA main.table_list")
        let tables: Set<String> = Set(objects.compactMap { row in
            value(row, "type", String.self) == "table" ? value(row, "name", String.self) : nil
        })
        guard ["col", "notes", "cards"].allSatisfy(tables.contains) else { throw APKGImportError.unsupportedCollection }
        let collections = try Row.fetchAll(db, sql: """
            SELECT CASE WHEN length(CAST(decks AS BLOB)) <= \(metadataLimit) THEN decks END AS decks,
                   CASE WHEN length(CAST(models AS BLOB)) <= \(metadataLimit) THEN models END AS models
            FROM col LIMIT 2
            """)
        guard collections.count == 1, let collection = collections.first,
              let deckText = value(collection, "decks", String.self),
              let modelText = value(collection, "models", String.self)
        else { throw APKGImportError.unsupportedCollection }
        let decks = try JSONDecoder().decode([String: Deck].self, from: Data(deckText.utf8))
        let models = try JSONDecoder().decode([String: Model].self, from: Data(modelText.utf8))
        guard !decks.isEmpty, !models.isEmpty else { throw APKGImportError.unsupportedCollection }

        let cardColumns = Set(try db.columns(in: "cards").map(\.name))
        let optionalDeck = cardColumns.contains("odid") ? "COALESCE(NULLIF(c.odid, 0), c.did)" : "c.did"
        let intervalColumns = ["ivl", "reps", "lapses"].allSatisfy(cardColumns.contains)
        let scheduling = intervalColumns ? "c.ivl AS days, c.reps AS repetitions, c.lapses AS lapses" :
            "NULL AS days, NULL AS repetitions, NULL AS lapses"
        let reviewQueue = cardColumns.contains("queue") ? "c.queue" : "2"
        let logs = try priorReviews(in: db, hasTable: tables.contains("revlog") && intervalColumns)
        let rows = try Row.fetchCursor(db, sql: """
            SELECT c.id AS cardID, c.nid AS noteID, \(optionalDeck) AS deckID, c.ord AS ordinal,
                   \(scheduling), \(reviewQueue) AS reviewQueue, n.mid AS modelID,
                   CASE WHEN length(CAST(n.flds AS BLOB)) <= \(textLimit) THEN n.flds END AS fields
            FROM cards AS c LEFT JOIN notes AS n ON n.id = c.nid
            ORDER BY c.id LIMIT \(rowLimit + 1)
            """)

        var imported: [APKGImport.Card] = []
        var skipped = 0
        var scanned = 0
        var processedText = 0
        var knownIDs: Set<UUID> = []
        while let row = try rows.next() {
            try Task.checkCancellation()
            scanned += 1
            guard scanned <= rowLimit else { throw APKGImportError.sizeLimit }
            guard let cardID = value(row, "cardID", Int64.self),
                  let noteID = value(row, "noteID", Int64.self),
                  let deckID = value(row, "deckID", Int64.self),
                  let modelID = value(row, "modelID", Int64.self),
                  let ordinal = value(row, "ordinal", Int.self), (0...98).contains(ordinal),
                  let deck = decks[String(deckID)].flatMap({ deckPath($0.name) }),
                  let model = models[String(modelID)], let fields = value(row, "fields", String.self) else {
                skipped += 1
                continue
            }
            let bytes = fields.utf8.count
            guard bytes <= processedTextLimit - processedText else { throw APKGImportError.sizeLimit }
            processedText += bytes
            guard let card = try makeCard(cardID, noteID: noteID, deck: deck, model: model, ordinal: ordinal, fields: fields, media: media),
                  knownIDs.insert(card.id).inserted else {
                skipped += 1
                continue
            }
            let progress = previous(from: row, review: logs[cardID])
            imported.append(.init(value: card, previous: progress))
        }

        guard !imported.isEmpty else { throw APKGImportError.noSupportedCards }
        let referencedIDs = Set(imported.flatMap { row in
            (row.value.images?.front ?? []) + (row.value.images?.back ?? [])
        })
        return APKGImport(cards: imported, skippedCount: skipped, images: media.images.filter { referencedIDs.contains($0.key) })
    }

    private static func makeCard(
        _ cardID: Int64, noteID: Int64, deck: String, model: Model, ordinal: Int, fields: String, media: MediaReader
    ) throws -> StudyCard? {
        let values = fields.split(separator: "\u{001f}", omittingEmptySubsequences: false)
        guard values.count >= 2 || model.type == 1, let first = values.first else { return nil }
        guard model.type == 0 || model.type == 1 else { return nil }
        let id = stableID(["apkg-card", String(cardID), String(noteID), String(ordinal), deck, fields])
        let firstField = APKGHTML(String(first))
        let secondField = APKGHTML(values.count > 1 ? String(values[1]) : "")
        if model.type == 0 {
            let reversed = model.reversesFields(at: ordinal)
            guard ordinal == 0 || reversed else { return nil }
            let front = reversed ? secondField : firstField
            let back = reversed ? firstField : secondField
            let images = try cardImages(front: front.images, back: back.images, using: media)
            guard !front.text.isEmpty || images?.front.isEmpty == false,
                  !back.text.isEmpty || images?.back.isEmpty == false else { return nil }
            return StudyCard(id: id, front: front.text, back: back.text, deckPath: deck, images: images)
        }

        let group = ordinal + 1
        let note = ClozeNote(firstField.text)
        guard !note.hasEmptyAnswers, note.groups.contains(group) else { return nil }
        let segments = note.segments(for: group)
        let front = segments.map { $0.display(revealed: false) }.joined()
        let revealed = segments.map { $0.display(revealed: true) }.joined()
        let extra = secondField.text.isEmpty ? nil : secondField.text
        let back = extra.map { revealed + "\n\n" + $0 } ?? revealed
        let noteIdentifier = stableID(["apkg-note", String(noteID), fields])
        let target = StudyCard.ClozeTarget(noteID: noteIdentifier, source: firstField.text, group: group, extra: extra)
        // An image in the cloze passage can reveal the hidden answer, so show it only on the back.
        let images = try cardImages(front: [], back: firstField.images + secondField.images, using: media)
        return StudyCard(id: id, front: front, back: back, deckPath: deck, cloze: target, images: images)
    }

    private static func cardImages(front: [String], back: [String], using media: MediaReader) throws -> StudyCard.Images? {
        let frontRefs = try media.resolve(front)
        let backRefs = try media.resolve(back)
        return frontRefs.isEmpty && backRefs.isEmpty ? nil : .init(front: frontRefs, back: backRefs)
    }

    private static func priorReviews(in db: Database, hasTable: Bool) throws -> [Int64: StudyCard.Review] {
        guard hasTable else { return [:] }
        let columns = Set(try db.columns(in: "revlog").map(\.name))
        guard ["cid", "id", "ease"].allSatisfy(columns.contains) else { return [:] }
        let rows = try Row.fetchCursor(db, sql: """
            SELECT r.cid, r.id, r.ease FROM revlog AS r
            JOIN (SELECT cid, MAX(id) AS id FROM revlog GROUP BY cid) AS mostRecent
            ON r.cid = mostRecent.cid AND r.id = mostRecent.id
            LIMIT \(rowLimit + 1)
            """)
        var result: [Int64: StudyCard.Review] = [:]
        var scanned = 0
        let now = Date.now
        while let row = try rows.next() {
            try Task.checkCancellation()
            scanned += 1
            guard scanned <= rowLimit else { throw APKGImportError.sizeLimit }
            guard let cid = value(row, "cid", Int64.self), let id = value(row, "id", Int64.self),
                  let ease = value(row, "ease", Int.self), (1...4).contains(ease) else { continue }
            let date = Date(timeIntervalSince1970: Double(id) / 1_000)
            guard date >= Date(timeIntervalSince1970: 946_684_800), date <= now else { continue }
            result[cid] = .init(rating: StudyRating.allCases[ease - 1], date: date)
        }
        return result
    }

    private static func previous(from row: Row, review: StudyCard.Review?) -> APKGImport.Previous? {
        guard value(row, "reviewQueue", Int.self) == 2, let review,
              let days = value(row, "days", Int.self), (1...36_500).contains(days),
              let repetitions = value(row, "repetitions", Int.self), (1...1_000_000).contains(repetitions),
              let lapses = value(row, "lapses", Int.self), (0...repetitions).contains(lapses) else { return nil }
        return .init(review: review, days: days, repetitions: repetitions, lapses: lapses)
    }

    private static func deckPath(_ name: String) -> String? {
        let parts = name.replacingOccurrences(of: "\u{001f}", with: "::")
            .components(separatedBy: "::").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard parts.count <= 16, name.utf8.count <= 512,
              parts.allSatisfy({ !$0.isEmpty && !$0.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) })
        else { return nil }
        return parts.joined(separator: "::")
    }

    private static func value<T: DatabaseValueConvertible>(_ row: Row, _ name: String, _: T.Type) -> T? {
        let raw: DatabaseValue = row[name]
        return T.fromDatabaseValue(raw)
    }

    private static func stableID(_ parts: [String]) -> UUID {
        var hasher = SHA256()
        for part in parts {
            hasher.update(data: Data("\(part.utf8.count):".utf8))
            hasher.update(data: Data(part.utf8))
        }
        let bytes = Array(hasher.finalize())
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], (bytes[6] & 0x0f) | 0x80, bytes[7],
            (bytes[8] & 0x3f) | 0x80, bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }
}
