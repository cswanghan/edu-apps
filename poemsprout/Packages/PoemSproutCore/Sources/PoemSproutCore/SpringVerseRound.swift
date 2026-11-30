import Foundation

public struct SpringVerseRound: Sendable {
    public struct Verse: Identifiable, Equatable, Sendable {
        public let text: String
        public let source: String

        public var id: String { text }
    }

    public enum Submission: Equatable, Sendable {
        case accepted
        case missingTheme
        case unknownVerse
        case repeated
    }

    private static let verses = Poem.library.flatMap { poem in
        poem.lines.filter { $0.text.contains("春") }.map { Verse(text: $0.text, source: poem.title) }
    } + [
        Verse(text: "当春乃发生", source: "春夜喜雨 · 杜甫"),
        Verse(text: "城春草木深", source: "春望 · 杜甫"),
        Verse(text: "春风吹又生", source: "赋得古原草送别 · 白居易"),
        Verse(text: "最是一年春好处", source: "早春呈水部张十八员外 · 韩愈"),
        Verse(text: "春风又绿江南岸", source: "泊船瓜洲 · 王安石"),
        Verse(text: "春风送暖入屠苏", source: "元日 · 王安石"),
        Verse(text: "万紫千红总是春", source: "春日 · 朱熹")
    ]

    public private(set) var used: [Verse] = []

    public init() {}

    public var remaining: [Verse] { Self.verses.filter { !used.contains($0) } }

    public mutating func submit(_ input: String) -> Submission {
        let text = input.filter(\.isLetter)
        guard text.contains("春") else { return .missingTheme }
        guard let verse = Self.verses.first(where: { $0.text == text }) else { return .unknownVerse }
        guard !used.contains(verse) else { return .repeated }
        used.append(verse)
        return .accepted
    }

    public mutating func takeComputerTurn() {
        if let next = remaining.randomElement() { used.append(next) }
    }
}
