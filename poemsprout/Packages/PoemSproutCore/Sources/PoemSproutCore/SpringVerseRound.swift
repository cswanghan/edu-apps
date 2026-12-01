import Foundation

public struct SpringVerseRound: Sendable {
    public enum Theme: String, CaseIterable, Sendable {
        case spring = "春", flower = "花", moon = "月", snow = "雪", mountain = "山", water = "水"

        public func isAvailable(hasMembership: Bool) -> Bool { self == .spring || hasMembership }
    }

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

    private static let supplemental: [Verse] = [
        Verse(text: "当春乃发生", source: "春夜喜雨 · 杜甫"),
        Verse(text: "城春草木深", source: "春望 · 杜甫"),
        Verse(text: "春风吹又生", source: "赋得古原草送别 · 白居易"),
        Verse(text: "最是一年春好处", source: "早春呈水部张十八员外 · 韩愈"),
        Verse(text: "春风又绿江南岸", source: "泊船瓜洲 · 王安石"),
        Verse(text: "春风送暖入屠苏", source: "元日 · 王安石"),
        Verse(text: "万紫千红总是春", source: "春日 · 朱熹"),
        Verse(text: "积雪浮云端", source: "终南望余雪 · 祖咏"),
        Verse(text: "北风吹雁雪纷纷", source: "别董大 · 高适"),
        Verse(text: "胡天八月即飞雪", source: "白雪歌送武判官归京 · 岑参")
    ]

    public private(set) var used: [Verse] = []

    public let theme: Theme
    private let verses: [Verse]

    public init(theme: Theme = .spring, hasMembership: Bool = false) {
        self.theme = theme
        let library = Poem.accessible(hasMembership: hasMembership).flatMap { poem in
            poem.lines.map { Verse(text: $0.text, source: poem.title + " · " + poem.author) }
        } + Self.supplemental
        var included = Set<String>()
        verses = library.filter { $0.text.contains(theme.rawValue) && included.insert($0.text).inserted }
    }

    public var remaining: [Verse] { verses.filter { !used.contains($0) } }

    public mutating func submit(_ input: String) -> Submission {
        let text = input.filter(\.isLetter)
        guard text.contains(theme.rawValue) else { return .missingTheme }
        guard let verse = verses.first(where: { $0.text == text }) else { return .unknownVerse }
        guard !used.contains(verse) else { return .repeated }
        used.append(verse)
        return .accepted
    }

    public mutating func takeComputerTurn() {
        if let next = remaining.randomElement() { used.append(next) }
    }
}
