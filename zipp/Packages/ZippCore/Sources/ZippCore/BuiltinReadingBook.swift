import Foundation

public struct BuiltinReadingBook: Decodable, Identifiable, Sendable {
    public let id: String
    public let title: String
    public let author: String
    public let chapters: [ReadingPassage]

    public static let library: [BuiltinReadingBook] = {
        guard let url = Bundle.module.url(forResource: "reading_library", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let books = try? JSONDecoder().decode([BuiltinReadingBook].self, from: data) else { return [] }
        return books
    }()
}
