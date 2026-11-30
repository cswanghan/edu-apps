import Foundation
import Observation
import ZippCore

@MainActor
@Observable
final class ReadingJournal {
    private let files = JournalFile()
    private(set) var entries: [ReadingJournalEntry] = []
    private(set) var didFail = false

    func load() async {
        await update { try await files.load() }
    }

    func append(_ entry: ReadingJournalEntry) async {
        await update { try await files.append(entry) }
    }

    private func update(_ operation: () async throws -> [ReadingJournalEntry]) async {
        do {
            let records = try await operation()
            for record in records where !entries.contains(where: { $0.id == record.id }) {
                entries.append(record)
            }
            entries.sort { $0.completedAt > $1.completedAt }
            didFail = false
        } catch {
            didFail = true
        }
    }
}

private actor JournalFile {
    private let file = URL.applicationSupportDirectory.appending(path: "ZippReadingHistory.json")

    func load() throws -> [ReadingJournalEntry] {
        guard FileManager.default.fileExists(atPath: file.path) else { return [] }
        return try JSONDecoder().decode([ReadingJournalEntry].self, from: Data(contentsOf: file))
    }

    func append(_ entry: ReadingJournalEntry) throws -> [ReadingJournalEntry] {
        var records = try load()
        guard !records.contains(where: { $0.id == entry.id }) else { return records }
        records.append(entry)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(records).write(to: file, options: .atomic)
        return records
    }
}
