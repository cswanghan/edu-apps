import Foundation
import SQLite3
import Testing
@testable import EduContent

@Test func manifestDetectsTamperingAndUnsupportedSchema() throws {
    let entry = ContentManifest.Entry(
        file: "fixture.json", itemCount: 1,
        sha256: "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    )
    let manifest = ContentManifest(packId: "fixture", version: 1, schemaVersion: 2, licenseSummary: "Fixture", entries: [entry])
    try manifest.verifySchema(2)
    try entry.verify(Data("abc".utf8))
    #expect(throws: ContentError.unsupportedSchema(2)) { try manifest.verifySchema(1) }
    #expect(throws: ContentError.resourceCorrupt("fixture.json")) { try entry.verify(Data("abd".utf8)) }
}

@Test func jsonLinesStreamPreservesLongAndFinalRecords() throws {
    let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: url) }
    let large = String(repeating: "汉字", count: 6_000)
    try Data("\"first\"\n\n\"\(large)\"\n\"last\"".utf8).write(to: url)
    var values: [String] = []
    try BundleContentLoader.forEachJSONLine(String.self, at: url) { values.append($0) }
    #expect(values == ["first", large, "last"])
}

@Test func atomicJSONStoreSerializesUpdatesAndPreservesCommittedValueOnFailure() async throws {
    enum FixtureError: Error { case stop }
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = directory.appending(path: "store.json")
    let store = AtomicJSONStore<Int>(url: url)
    #expect(try await store.load(default: 0) == 0)

    try await withThrowingTaskGroup(of: Void.self) { group in
        for _ in 0..<20 {
            group.addTask { _ = try await store.update(default: 0) { $0 += 1 } }
        }
        try await group.waitForAll()
    }
    await #expect(throws: FixtureError.stop) {
        try await store.update(default: 0) { value in
            value = 2_000
            throw FixtureError.stop
        }
    }
    #expect(try await AtomicJSONStore<Int>(url: url).load(default: 0) == 20)
}

@Test func readonlySQLiteBindsTextAndBlocksWrites() throws {
    let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: url) }
    var database: OpaquePointer?
    do {
        defer { sqlite3_close(database) }
        try #require(sqlite3_open(url.path, &database) == SQLITE_OK)
        try #require(sqlite3_exec(database, "CREATE TABLE sample(value TEXT); INSERT INTO sample VALUES ('yes'), (NULL);", nil, nil, nil) == SQLITE_OK)
    }
    #expect(try ReadOnlySQLite.query("SELECT value FROM sample WHERE value = ?", parameters: ["yes"], at: url) == [["yes"]])
    #expect(try ReadOnlySQLite.query("SELECT value FROM sample WHERE value = ?", parameters: ["' OR 1=1"], at: url).isEmpty)
    #expect(try ReadOnlySQLite.query("SELECT value FROM sample WHERE value IS NULL", at: url) == [[nil]])
    #expect(throws: ContentError.self) { try ReadOnlySQLite.query("DELETE FROM sample", at: url) }
    #expect(throws: ContentError.self) { try ReadOnlySQLite.query("SELECT value FROM sample WHERE value = ?", at: url) }
}
