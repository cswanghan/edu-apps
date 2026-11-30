import Foundation

public enum RecitationEvaluator {
    public struct Result: Sendable, Equatable {
        public let matchedByLine: [Int]
        public let charactersByLine: [Int]
        public var matchedCharacters: Int { matchedByLine.reduce(0, +) }
        public var expectedCharacters: Int { charactersByLine.reduce(0, +) }
        public var accuracy: Double { Double(matchedCharacters) / Double(max(1, expectedCharacters)) }
    }

    private struct CharacterSound {
        let glyph: Character
        let pinyin: String

        func matches(_ other: Self) -> Bool {
            glyph == other.glyph || (!pinyin.isEmpty && pinyin == other.pinyin)
        }
    }

    public static func evaluate(_ transcript: String, against poem: Poem) -> Result {
        let linePairs = poem.lines.map { line in
            zip(line.text, line.pinyin).map { CharacterSound(glyph: $0.0, pinyin: phoneticKey($0.1)) }
        }
        let expected = linePairs.flatMap { $0 }
        let heard = transcript.prefix(480).filter(\.isLetter).map { glyph in
            let transliterated = String(glyph).applyingTransform(.mandarinToLatin, reverse: false) ?? ""
            return CharacterSound(glyph: glyph, pinyin: phoneticKey(transliterated))
        }
        var lengths = Array(repeating: Array(repeating: 0, count: heard.count + 1), count: expected.count + 1)
        for row in expected.indices {
            for column in heard.indices {
                if expected[row].matches(heard[column]) {
                    lengths[row + 1][column + 1] = lengths[row][column] + 1
                } else {
                    lengths[row + 1][column + 1] = max(lengths[row][column + 1], lengths[row + 1][column])
                }
            }
        }
        var index = expected.count
        var matchedIndex = heard.count
        var confirmed = Array(repeating: false, count: expected.count)
        while index > 0 && matchedIndex > 0 {
            if expected[index - 1].matches(heard[matchedIndex - 1]) {
                confirmed[index - 1] = true
                index -= 1
                matchedIndex -= 1
            } else if lengths[index - 1][matchedIndex] >= lengths[index][matchedIndex - 1] {
                index -= 1
            } else {
                matchedIndex -= 1
            }
        }

        var offset = 0
        let matches = linePairs.map { line in
            defer { offset += line.count }
            return confirmed[offset..<offset + line.count].filter { $0 }.count
        }
        return Result(matchedByLine: matches, charactersByLine: linePairs.map(\.count))
    }

    private static func phoneticKey(_ sound: String) -> String {
        var key = sound.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        // Accept common regional differences in retroflex and nasal consonants.
        for (before, after) in [("zh", "z"), ("ch", "c"), ("sh", "s")] where key.hasPrefix(before) {
            key.replaceSubrange(key.startIndex..<key.index(key.startIndex, offsetBy: before.count), with: after)
            break
        }
        if key.hasSuffix("ng") { key.removeLast() }
        return key
    }
}
