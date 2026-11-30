import Compression
import CryptoKit
import Foundation
import SQLite3

public struct HanziEntry: Identifiable, Equatable, Sendable {
    public let glyph: String
    public let pinyin: String
    public let strokes: Int
    public var id: String { glyph }
}

public enum HanziArchiveError: Error, Equatable {
    case unavailable, invalidRow, invalidDigest
}

public enum CustomCopybookError: Error, Equatable {
    case invalidLength
    case missingCharacter(Character)
}

public struct HanziArchive: Sendable {
    public struct Manifest: Decodable, Sendable {
        public let schemaVersion: Int
        public let itemCount: Int
        public let sizeBytes: Int
        public let sha256: String
    }

    public let fileURL: URL

    public init(fileURL: URL) { self.fileURL = fileURL }

    public static var bundled: HanziArchive? {
        Bundle.module.url(forResource: "hanzi_v1", withExtension: "sqlite").map(Self.init(fileURL:))
    }

    public static var licenseText: String? {
        guard let url = Bundle.module.url(forResource: "ARPHICPL", withExtension: "TXT") else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    public static func verifyBundledManifest() throws -> Manifest {
        guard let archive = bundled,
              let url = Bundle.module.url(forResource: "content_manifest", withExtension: "json")
        else { throw HanziArchiveError.unavailable }
        let manifest = try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: url))
        let data = try Data(contentsOf: archive.fileURL, options: .mappedIfSafe)
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard manifest.schemaVersion == 1, manifest.sizeBytes == data.count, manifest.sha256 == digest
        else { throw HanziArchiveError.invalidDigest }
        try archive.query("SELECT COUNT(*) FROM hanzi", strings: []) { statement in
            guard sqlite3_step(statement) == SQLITE_ROW,
                  sqlite3_column_int(statement, 0) == manifest.itemCount else {
                throw HanziArchiveError.invalidRow
            }
        }
        return manifest
    }

    public func search(_ query: String, limit: Int = 40) throws -> [HanziEntry] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty, limit > 0, term.utf8.count <= 80 else { return [] }
        let lookup = term.replacingOccurrences(of: "ü", with: "v")
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        let prefix = lookup
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "%", with: "\\%")
            .replacingOccurrences(of: "_", with: "\\_") + "%"
        let sql = """
            SELECT char, pinyin, stroke_count FROM hanzi
            WHERE char = ? OR pinyin_ascii LIKE ? ESCAPE '\\'
            ORDER BY char = ? DESC, pinyin_ascii, unicode
            LIMIT \(min(limit, 100))
            """
        return try self.query(sql, strings: [term, prefix, term]) { statement in
            var results: [HanziEntry] = []
            var state = sqlite3_step(statement)
            while state == SQLITE_ROW {
                guard let glyph = sqlite3_column_text(statement, 0),
                      let pinyin = sqlite3_column_text(statement, 1) else { throw HanziArchiveError.invalidRow }
                results.append(HanziEntry(
                    glyph: String(cString: glyph),
                    pinyin: String(cString: pinyin),
                    strokes: Int(sqlite3_column_int(statement, 2))
                ))
                state = sqlite3_step(statement)
            }
            guard state == SQLITE_DONE else { throw HanziArchiveError.unavailable }
            return results
        }
    }

    public func lesson(for glyph: String) throws -> InkLesson? {
        guard glyph.count == 1 else { return nil }
        return try query(
            "SELECT pinyin, stroke_count, source_length, strokes_blob FROM hanzi WHERE char = ?",
            strings: [glyph]
        ) { statement in
            let state = sqlite3_step(statement)
            if state == SQLITE_DONE { return nil }
            guard state == SQLITE_ROW,
                  let pinyin = sqlite3_column_text(statement, 0),
                  let source = sqlite3_column_blob(statement, 3) else { throw HanziArchiveError.invalidRow }
            let strokes = Int(sqlite3_column_int(statement, 1))
            let size = Int(sqlite3_column_int(statement, 2))
            let compressedSize = Int(sqlite3_column_bytes(statement, 3))
            guard (1...100_000).contains(size), (1...64).contains(strokes), compressedSize > 0
            else { throw HanziArchiveError.invalidRow }
            var data = Data(count: size)
            let decoded = data.withUnsafeMutableBytes { (output: UnsafeMutableRawBufferPointer) -> Int in
                guard let destination = output.bindMemory(to: UInt8.self).baseAddress else { return 0 }
                return compression_decode_buffer(
                    destination, size, source.assumingMemoryBound(to: UInt8.self), compressedSize, nil, COMPRESSION_ZLIB
                )
            }
            guard decoded == size else { throw HanziArchiveError.invalidRow }
            let geometry = try JSONDecoder().decode(Geometry.self, from: data)
            guard geometry.medians.count == strokes, geometry.strokes.count == strokes else {
                throw HanziArchiveError.invalidRow
            }
            let paths = try zip(geometry.medians, geometry.strokes).map { median, outline in
                let points = try median.map { coordinate in
                    guard coordinate.count == 2 else { throw HanziArchiveError.invalidRow }
                    return InkPoint(coordinate[0] / 1_024, (900 - coordinate[1]) / 1_024)
                }
                guard points.count >= 2 else { throw HanziArchiveError.invalidRow }
                return InkLesson.Stroke(name: "ink.stroke.number", median: points, outline: outline)
            }
            return InkLesson(
                glyph: glyph, pinyin: String(cString: pinyin), radical: "",
                meaning: "ink.meaning.archive", words: [], strokes: paths
            )
        }
    }

    public func customCopybook(_ text: String) throws -> [InkLesson] {
        let glyphs = text.filter { !$0.isWhitespace }
        guard (1...20).contains(glyphs.count) else { throw CustomCopybookError.invalidLength }
        var cache: [Character: InkLesson] = [:]
        return try glyphs.map { glyph in
            if let cached = cache[glyph] { return cached }
            guard let entry = try lesson(for: String(glyph)) else { throw CustomCopybookError.missingCharacter(glyph) }
            cache[glyph] = entry
            return entry
        }
    }

    private struct Geometry: Decodable {
        let strokes: [String]
        let medians: [[[Double]]]
    }

    private func query<Value>(
        _ sql: String, strings: [String], read: (OpaquePointer) throws -> Value
    ) throws -> Value {
        var connection: OpaquePointer?
        let opened = sqlite3_open_v2(fileURL.path, &connection, SQLITE_OPEN_READONLY, nil)
        defer { sqlite3_close(connection) }
        guard opened == SQLITE_OK, let connection else { throw HanziArchiveError.unavailable }
        var pointer: OpaquePointer?
        let prepared = sqlite3_prepare_v2(connection, sql, -1, &pointer, nil)
        defer { sqlite3_finalize(pointer) }
        guard prepared == SQLITE_OK, let pointer else { throw HanziArchiveError.unavailable }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for (index, string) in strings.enumerated() {
            guard sqlite3_bind_text(pointer, Int32(index + 1), string, -1, transient) == SQLITE_OK else {
                throw HanziArchiveError.unavailable
            }
        }
        return try read(pointer)
    }
}
