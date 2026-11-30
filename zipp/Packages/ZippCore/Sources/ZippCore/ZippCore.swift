import NaturalLanguage

public struct ReadingPassage: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let title: String
    public let attribution: String
    public let text: String
    public let questions: [Question]

    public struct Question: Codable, Equatable, Sendable {
        public let prompt: String
        public let answers: [String]
        public let correctIndex: Int
    }

    public static let library = [
        ReadingPassage(
            id: "cook-ding",
            title: "庖丁解牛",
            attribution: "《庄子·养生主》节选",
            text: """
            庖丁为文惠君解牛。手之所触，肩之所倚，足之所履，膝之所踦，砉然向然，奏刀騞然，莫不中音。合于《桑林》之舞，乃中《经首》之会。

            文惠君曰：“嘻，善哉！技盖至此乎？”

            庖丁释刀对曰：“臣之所好者道也，进乎技矣。始臣之解牛之时，所见无非全牛者。三年之后，未尝见全牛也。方今之时，臣以神遇而不以目视，官知止而神欲行。依乎天理，批大郤，导大窾，因其固然。”
            """,
            questions: [
                Question(prompt: "庖丁为谁解牛？", answers: ["文惠君", "庄周", "鲁哀公"], correctIndex: 0),
                Question(prompt: "文中把解牛时的节奏比作什么？", answers: ["风声", "乐舞", "马蹄"], correctIndex: 1),
                Question(prompt: "庖丁初学时眼中看到的是什么？", answers: ["筋骨的空隙", "手中的刀", "整头牛"], correctIndex: 2)
            ]
        ),
        ReadingPassage(
            id: "wind-and-sun",
            title: "The Wind and the Sun",
            attribution: "Aesop · Original retelling",
            text: """
            The North Wind and the Sun argued about which of them was stronger. A traveler came along the road, wearing a thick cloak. They agreed that whoever made the traveler take off the cloak would win.

            The Wind blew hard, but the traveler drew the cloak tighter. When the Wind stopped, the Sun shone warmly. Before long, the traveler folded the cloak and carried it over one arm.
            """,
            questions: [
                Question(prompt: "What did the traveler wear?", answers: ["A thick cloak", "A wool hat", "A light scarf"], correctIndex: 0),
                Question(prompt: "What did the traveler do when the Wind blew?", answers: ["Unfastened the cloak", "Pulled the cloak tighter", "Sat in the shade"], correctIndex: 1),
                Question(prompt: "What made the traveler remove the cloak?", answers: ["The rain", "The Wind", "The warmth of the Sun"], correctIndex: 2)
            ]
        )
    ]
}

public struct ReadingToken: Equatable, Sendable {
    public let text: String
    public let anchor: Int
    public let sentence: Int
    let endsParagraph: Bool

    public var segments: (prefix: String, focus: String, suffix: String) {
        let pivot = text.index(text.startIndex, offsetBy: anchor)
        return (String(text[..<pivot]), String(text[pivot]), String(text[text.index(after: pivot)...]))
    }
}

public enum ReadingEngine {
    public static let speedRange = 150...350
    public static let proSpeedRange = 150...1000

    public static func tokenize(_ text: String) -> [ReadingToken] {
        var result: [ReadingToken] = []
        var sentenceNumber = 0
        for paragraph in text.split(whereSeparator: \.isNewline).map(String.init) {
            let tokenizer = NLTokenizer(unit: .sentence)
            tokenizer.string = paragraph
            let sentences = tokenizer.tokens(for: paragraph.startIndex..<paragraph.endIndex)
            for (offset, range) in sentences.enumerated() {
                let chunks = chunks(in: String(paragraph[range]))
                for (index, chunk) in chunks.enumerated() {
                    result.append(ReadingToken(
                        text: chunk,
                        anchor: anchor(in: chunk),
                        sentence: sentenceNumber,
                        endsParagraph: offset == sentences.count - 1 && index == chunks.count - 1
                    ))
                }
                sentenceNumber += 1
            }
        }
        return result
    }

    public static func anchor(in text: String) -> Int {
        let letters = text.indices.filter { text[$0].isLetter || text[$0].isNumber }
        guard let first = letters.first else { return 0 }
        let offset: Int
        if isHan(text[first]) {
            offset = min(letters.count - 1, 1)
        } else {
            switch letters.count {
            case 1: offset = 0
            case 2...5: offset = 1
            case 6...9: offset = 2
            case 10...13: offset = 3
            default: offset = 4
            }
        }
        return text.distance(from: text.startIndex, to: letters[offset])
    }

    public static func duration(
        for token: ReadingToken,
        speed: Int,
        warmupStep: Int? = nil,
        speedRange: ClosedRange<Int> = speedRange
    ) -> Double {
        let text = token.text
        let letters = text.filter { $0.isLetter || $0.isNumber }
        let speed = min(max(speed, speedRange.lowerBound, 1), max(1, speedRange.upperBound))
        let characters = letters.count
        let lengthFactor: Double
        if letters.first.map(isHan) == true {
            lengthFactor = characters <= 2 ? 1 : characters == 3 ? 1.25 : 1.5
        } else {
            switch characters {
            case ...5: lengthFactor = 1
            case 6...8: lengthFactor = 1.12
            case 9...11: lengthFactor = 1.28
            default: lengthFactor = 1.45
            }
        }
        let trailing = text.reversed().prefix { !$0.isLetter && !$0.isNumber }
        let pauseFactor: Double
        if token.endsParagraph {
            pauseFactor = 2.4
        } else if trailing.contains(where: { "。！？.!?".contains($0) }) {
            pauseFactor = 1.95
        } else if trailing.contains(where: { "，、；：,;:".contains($0) }) {
            pauseFactor = 1.45
        } else {
            pauseFactor = 1
        }
        let warmup = [1.5, 1.25, 1.1]
        let warmupFactor = warmupStep.flatMap { warmup.indices.contains($0) ? warmup[$0] : nil } ?? 1
        return 60 / Double(speed) * lengthFactor * pauseFactor * warmupFactor
    }

    public static func rewindIndex(in tokens: [ReadingToken], from index: Int) -> Int {
        guard tokens.indices.contains(index) else { return 0 }
        let sentence = tokens[index].sentence
        let currentStart = tokens.firstIndex { $0.sentence == sentence } ?? 0
        guard currentStart == index, index > 0 else { return currentStart }
        let previousSentence = tokens[index - 1].sentence
        return tokens.firstIndex { $0.sentence == previousSentence } ?? 0
    }

    private static func chunks(in sentence: String) -> [String] {
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = sentence
        let words = tokenizer.tokens(for: sentence.startIndex..<sentence.endIndex)
        var chunks: [String] = []
        for (index, word) in words.enumerated() {
            let lower = index == 0 ? sentence.startIndex : word.lowerBound
            let upper = index + 1 < words.count ? words[index + 1].lowerBound : sentence.endIndex
            let text = String(sentence[lower..<upper]).trimmingCharacters(in: .whitespacesAndNewlines)
            // Keep trailing punctuation with the frame it belongs to.
            if let last = chunks.last, last.allSatisfy(isHan),
               last.count + sentence[word].count <= 4,
               sentence[word].allSatisfy(isHan),
               last.count == 1 || sentence[word].count == 1 {
                chunks[chunks.count - 1] += text
            } else {
                chunks.append(text)
            }
        }
        return chunks
    }

    private static func isHan(_ character: Character) -> Bool {
        guard let value = character.unicodeScalars.first?.value else { return false }
        return (0x3400...0x9FFF).contains(value) || (0x20000...0x323AF).contains(value)
    }
}
