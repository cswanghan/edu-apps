import Foundation
import Observation
import SwiftUI
import ZippCore

@MainActor
@Observable
final class LibraryStore {
    private let files = LibraryFiles()
    private(set) var books: [ImportedReadingBook] = []
    private(set) var isImporting = false
    var notice: LocalizedStringKey?

    func load() async {
        do {
            let imported = try await files.list()
            for book in imported where !books.contains(where: { $0.id == book.id }) {
                books.append(book)
            }
            orderBooks()
        } catch {
            notice = "zipp.import.failure"
        }
    }

    func add(from url: URL) async {
        guard !isImporting else { return }
        isImporting = true
        defer { isImporting = false }
        do {
            let item = try await files.add(from: url)
            guard !books.contains(where: { $0.id == item.id }) else {
                notice = "zipp.import.duplicate"
                return
            }
            books.append(item)
            orderBooks()
        } catch let reason as ReadingImportError {
            notice = switch reason {
            case .documentTooLarge: "zipp.import.tooLarge"
            case .unsupportedFormat: "zipp.import.unsupported"
            case .unreadableText: "zipp.import.noText"
            case .invalidEPUB: "zipp.import.invalidEPUB"
            case .protectedBook: "zipp.import.protected"
            }
        } catch {
            notice = "zipp.import.failure"
        }
    }

    func remove(_ book: ImportedReadingBook) async {
        do {
            try await files.remove(id: book.id)
            books.removeAll { $0.id == book.id }
        } catch {
            notice = "zipp.import.deleteFailure"
        }
    }

    private func orderBooks() {
        books.sort {
            $0.title.localizedStandardCompare($1.title) == .orderedAscending
        }
    }
}

private actor LibraryFiles {
    private let directory = URL.applicationSupportDirectory.appending(path: "ZippImports", directoryHint: .isDirectory)

    func list() throws -> [ImportedReadingBook] {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        return files.compactMap { url in
            guard url.pathExtension == "json", let data = try? Data(contentsOf: url),
                  let book = try? JSONDecoder().decode(ImportedReadingBook.self, from: data),
                  book.id == url.deletingPathExtension().lastPathComponent
            else { return nil }
            return book
        }
    }

    func add(from url: URL) throws -> ImportedReadingBook {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }

        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: ReadingBookImporter.maximumDocumentBytes + 1) ?? Data()
        let book = try ReadingBookImporter.read(data, filename: url.lastPathComponent)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(book).write(to: bookURL(id: book.id), options: .atomic)
        return book
    }

    func remove(id: String) throws {
        let url = bookURL(id: id)
        if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
    }

    private func bookURL(id: String) -> URL {
        directory.appending(path: id).appendingPathExtension("json")
    }
}
