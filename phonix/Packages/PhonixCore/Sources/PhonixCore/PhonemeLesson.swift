import Foundation

public enum PhonixAccent: String, CaseIterable, Sendable {
    case british = "RP"
    case american = "GA"

    public var voiceLanguage: String { self == .british ? "en-GB" : "en-US" }
}

public struct PhonixWord: Hashable, Sendable {
    public let prefix: String
    public let spelling: String
    public let suffix: String

    public init(_ prefix: String, _ spelling: String, _ suffix: String) {
        self.prefix = prefix
        self.spelling = spelling
        self.suffix = suffix
    }

    public var text: String { prefix + spelling + suffix }
}

public struct VowelPose: Hashable, Sendable {
    public let tongueHeight: Double
    public let frontness: Double
    public let jawOpening: Double

    public var tongueTop: (x: Double, y: Double) {
        (0.64 - 0.34 * frontness, 0.67 - 0.28 * tongueHeight)
    }
}

public struct PhonemeLesson: Identifiable, Hashable, Sendable {
    public let id: String
    public let britishSymbol: String
    public let americanSymbol: String
    public let pose: VowelPose
    public let words: [PhonixWord]
    public let contrast: [PhonixWord]

    public func symbol(in accent: PhonixAccent) -> String {
        accent == .british ? britishSymbol : americanSymbol
    }

    public var pairs: [[PhonixWord]] {
        zip(words, contrast).map { [$0, $1] }
    }

    public static let starters = [
        Self(id: "fleece", britishSymbol: "iː", americanSymbol: "i",
             pose: VowelPose(tongueHeight: 0.92, frontness: 0.88, jawOpening: 0.14),
             words: [.init("sh", "ee", "p"), .init("b", "ea", "t"), .init("k", "ey", "")],
             contrast: [.init("sh", "i", "p"), .init("b", "i", "t")]),
        Self(id: "kit", britishSymbol: "ɪ", americanSymbol: "ɪ",
             pose: VowelPose(tongueHeight: 0.73, frontness: 0.73, jawOpening: 0.29),
             words: [.init("sh", "i", "p"), .init("b", "i", "t"), .init("f", "i", "sh")],
             contrast: [.init("sh", "ee", "p"), .init("b", "ea", "t")]),
        Self(id: "dress", britishSymbol: "e", americanSymbol: "ɛ",
             pose: VowelPose(tongueHeight: 0.53, frontness: 0.83, jawOpening: 0.45),
             words: [.init("b", "e", "d"), .init("p", "e", "n"), .init("t", "e", "n")],
             contrast: [.init("b", "a", "d"), .init("p", "a", "n")]),
        Self(id: "trap", britishSymbol: "æ", americanSymbol: "æ",
             pose: VowelPose(tongueHeight: 0.20, frontness: 0.77, jawOpening: 0.77),
             words: [.init("b", "a", "d"), .init("p", "a", "n"), .init("c", "a", "t")],
             contrast: [.init("b", "e", "d"), .init("p", "e", "n")])
    ]
}

public struct WordListeningQuiz: Sendable {
    public struct Round: Sendable {
        public let options: [PhonixWord]
        public let target: PhonixWord
    }

    public let rounds: [Round]
    public private(set) var index = 0
    public private(set) var score = 0
    public private(set) var selection: PhonixWord?

    public init(pairs: [[PhonixWord]]) {
        let validPairs = pairs.filter { Set($0).count == 2 && $0.count == 2 }
        rounds = validPairs.flatMap { pair in
            pair.map { Round(options: pair, target: $0) }
        }.shuffled()
    }

    public var current: Round? { rounds.indices.contains(index) ? rounds[index] : nil }

    public mutating func select(_ word: PhonixWord) {
        guard let current, current.options.contains(word), selection == nil else { return }
        selection = word
        if word == current.target { score += 1 }
    }

    public mutating func advance() {
        guard selection != nil else { return }
        index += 1
        selection = nil
    }
}
