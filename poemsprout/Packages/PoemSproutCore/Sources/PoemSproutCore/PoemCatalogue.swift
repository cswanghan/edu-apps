import EduContent
import Foundation

extension Poem {
    public struct Reference: Codable, Equatable, Sendable {
        public let textEdition: String
        public let recommendationNumber: Int?
    }

    private struct Catalogue: Decodable {
        let references: [String: Reference]
        let additional: [Entry]
    }

    private struct Entry: Decodable {
        let id: String
        let title: String
        let author: String
        let lines: [Line]
        let gloss: String

        var poem: Poem {
            let counts = Dictionary(grouping: lines, by: \.text).mapValues(\.count)
            let prompts = lines.indices.dropLast().filter { counts[lines[$0].text] == 1 }
            let salt = id.utf8.reduce(0) { $0 + Int($1) }
            let prompt = prompts.isEmpty ? 0 : prompts[salt % prompts.count]
            let answer = lines[prompt + 1].text
            var seen: Set<String> = [answer, lines[prompt].text]
            var options = [answer] + lines.map(\.text).filter { seen.insert($0).inserted }.prefix(3)
            let pivot = salt % options.count
            options = Array(options[pivot...] + options[..<pivot])
            return Poem(id: id, title: title, author: author, lines: lines, gloss: gloss, question: Question(
                prompt: "\(lines[prompt].text)，下一句是？", options: options, answer: answer
            ))
        }
    }

    private static let catalogue: Catalogue? = try? loadCatalogue()
    private static let originalIDs = Set(originalLibrary.map(\.id))
    public static let library = originalLibrary + (catalogue?.additional.map(\.poem) ?? [])
    public static let hasCompleteCatalogue = catalogue != nil
    public var isFree: Bool { Self.originalIDs.contains(id) }
    public var reference: Reference? { Self.catalogue?.references[id] }
    public func isAccessible(hasMembership: Bool) -> Bool { isFree || hasMembership }

    public static func accessible(hasMembership: Bool) -> [Poem] {
        hasMembership ? library : originalLibrary
    }

    public static func search(_ query: String, in poems: [Poem] = library) -> [Poem] {
        let words = query.split(whereSeparator: \.isWhitespace).map { searchable(String($0)) }.filter { !$0.isEmpty }
        guard !words.isEmpty else { return poems }
        return poems.filter { poem in
            let fields = [poem.title, poem.author, poem.lines.map(\.text).joined()].map(searchable)
            return words.allSatisfy { word in fields.contains { $0.localizedStandardContains(word) } }
        }
    }

    private static func searchable(_ value: String) -> String {
        let simplified = value.applyingTransform(StringTransform("Traditional-Simplified"), reverse: false) ?? value
        return simplified.filter { $0.isLetter || $0.isNumber }
    }

    private static func loadCatalogue() throws -> Catalogue {
        let manifest = try BundleContentLoader.load(ContentManifest.self, resource: "poem_catalogue_manifest", bundle: .module)
        try manifest.verifySchema(1)
        let data = try BundleContentLoader.load(
            Catalogue.self, resource: "poems_155", bundle: .module, manifest: manifest
        )
        let ids = originalLibrary.map(\.id) + data.additional.map(\.id)
        guard ids.count == manifest.entries.first?.itemCount,
              ids.count == Set(ids).count,
              Set(data.references.keys) == Set(ids),
              data.references.values.compactMap(\.recommendationNumber).sorted() == Array(1...75),
              data.additional.allSatisfy({ entry in
                entry.lines.count >= 3 && Set(entry.lines.map(\.text)).count >= 3
                    && entry.lines.allSatisfy { !$0.text.isEmpty && $0.text.count == $0.pinyin.count }
              }) else { throw ContentError.resourceCorrupt("poems_155") }
        return data
    }
}
