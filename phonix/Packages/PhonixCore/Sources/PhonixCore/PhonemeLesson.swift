import Foundation

public enum PhonixAccent: String, Codable, CaseIterable, Sendable {
    case british = "RP"
    case american = "GA"

    public var voiceLanguage: String { self == .british ? "en-GB" : "en-US" }
}

public struct PhonixWord: Codable, Hashable, Sendable {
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

public enum PhonemeCategory: String, Codable, CaseIterable, Sendable {
    case longVowel, shortVowel, diphthong, stop, fricative, affricate, cluster, nasal, lateral, approximant

    public var isVowel: Bool {
        self == .longVowel || self == .shortVowel || self == .diphthong
    }
}

public enum ArticulationPlace: String, Codable, Sendable {
    case bilabial, labiodental, dental, alveolar, postalveolar, velar, glottal, labialVelar, palatal
}

public struct VowelPose: Codable, Hashable, Sendable {
    public let tongueHeight: Double
    public let frontness: Double
    public let jawOpening: Double
    public let lipRounding: Double

    public var tongueTop: (x: Double, y: Double) {
        (0.64 - 0.34 * frontness, 0.67 - 0.28 * tongueHeight)
    }

    public func interpolated(to end: VowelPose, progress: Double) -> VowelPose {
        let t = min(1, max(0, progress))
        let blend = t * t * (3 - 2 * t)
        func interpolate(_ start: Double, _ finish: Double) -> Double {
            start + (finish - start) * blend
        }
        return VowelPose(
            tongueHeight: interpolate(tongueHeight, end.tongueHeight),
            frontness: interpolate(frontness, end.frontness),
            jawOpening: interpolate(jawOpening, end.jawOpening),
            lipRounding: interpolate(lipRounding, end.lipRounding)
        )
    }

    fileprivate var isValid: Bool {
        [tongueHeight, frontness, jawOpening, lipRounding].allSatisfy { (0...1).contains($0) }
    }
}

public struct PhonixContrast: Codable, Hashable, Sendable {
    public let first: String
    public let second: String
    public let accent: PhonixAccent?
}

public struct PhonemeLesson: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let britishSymbol: String
    public let americanSymbol: String
    public let category: PhonemeCategory
    public let pose: VowelPose
    public let endPose: VowelPose?
    public let place: ArticulationPlace?
    public let voiced: Bool
    public let isFree: Bool
    public let words: [PhonixWord]
    public let listeningPairs: [PhonixContrast]
    public let englishGuide: String
    public let chineseGuide: String

    public func symbol(in accent: PhonixAccent) -> String {
        accent == .british ? britishSymbol : americanSymbol
    }

    public func pairs(in accent: PhonixAccent) -> [[PhonixWord]] {
        listeningPairs.filter { $0.accent == nil || $0.accent == accent }
            .map { [PhonixWord("", $0.first, ""), PhonixWord("", $0.second, "")] }
    }

    public static let catalog: [PhonemeLesson] = {
        guard let url = Bundle.module.url(forResource: "phonemes_48", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let lessons = try? JSONDecoder().decode([PhonemeLesson].self, from: data),
              validate(lessons) else { return [] }
        return lessons
    }()

    // The four front vowels used by earlier builds retain their identifiers and ordering.
    public static var starters: [PhonemeLesson] { Array(catalog.prefix(4)) }

    private static func validate(_ lessons: [PhonemeLesson]) -> Bool {
        lessons.count == 48
            && Set(lessons.map(\.id)).count == lessons.count
            && lessons.filter { $0.category.isVowel }.count == 20
            && lessons.filter(\.isFree).count == 12
            && lessons.allSatisfy { lesson in
                !lesson.id.isEmpty && !lesson.britishSymbol.isEmpty && !lesson.americanSymbol.isEmpty
                    && lesson.category.isVowel == (lesson.place == nil)
                    && (lesson.category == .diphthong) == (lesson.endPose != nil)
                    && lesson.pose.isValid && lesson.endPose?.isValid != false
                    && (3...5).contains(lesson.words.count)
                    && lesson.words.allSatisfy { !$0.spelling.isEmpty }
                    && !lesson.englishGuide.isEmpty && !lesson.chineseGuide.isEmpty
                    && lesson.listeningPairs.allSatisfy { pair in
                        !pair.first.isEmpty && !pair.second.isEmpty
                            && pair.first.caseInsensitiveCompare(pair.second) != .orderedSame
                    }
            }
            && PhonixAccent.allCases.allSatisfy { accent in
                let groups = Set(lessons.flatMap { $0.pairs(in: accent) }.map {
                    $0.map { $0.text.lowercased() }.sorted()
                })
                return groups.count >= 60
            }
    }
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
