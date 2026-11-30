import Foundation

public struct ClozeNote: Sendable {
    public enum Segment: Equatable, Sendable {
        case text(String)
        case blank(answer: String, hint: String?)

        public func display(revealed: Bool) -> String {
            switch self {
            case .text(let text): text
            case .blank(let answer, let hint): revealed ? answer : "[ " + (hint ?? "…") + " ]"
            }
        }
    }

    private struct Token: Sendable {
        let range: Range<String.Index>
        let group: Int
        let answer: String
        let hint: String?
    }

    private static let pattern = try! NSRegularExpression(
        pattern: #"\{\{c([1-9][0-9]?)::([^{}]*?)(?:::([^{}]*?))?\}\}"#
    )
    public let source: String
    public let groups: [Int]
    public let hasEmptyAnswers: Bool
    private let tokens: [Token]

    public init(_ source: String) {
        self.source = source
        var valid: [Token] = []
        var empty = false
        for match in Self.pattern.matches(in: source, range: NSRange(source.startIndex..., in: source)) {
            guard let range = Range(match.range, in: source),
                  let groupRange = Range(match.range(at: 1), in: source),
                  let group = Int(source[groupRange]),
                  let answerRange = Range(match.range(at: 2), in: source) else { continue }
            let answer = String(source[answerRange])
            guard !answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                empty = true
                continue
            }
            let hint = Range(match.range(at: 3), in: source).map { String(source[$0]).trimmingCharacters(in: .whitespacesAndNewlines) }
            valid.append(Token(range: range, group: group, answer: answer, hint: hint == "" ? nil : hint))
        }
        tokens = valid
        groups = Set(valid.map(\.group)).sorted()
        hasEmptyAnswers = empty
    }

    public func segments(for group: Int) -> [Segment] {
        var segments: [Segment] = []
        var cursor = source.startIndex
        for token in tokens {
            if cursor < token.range.lowerBound {
                segments.append(.text(String(source[cursor..<token.range.lowerBound])))
            }
            segments.append(token.group == group ? .blank(answer: token.answer, hint: token.hint) : .text(token.answer))
            cursor = token.range.upperBound
        }
        if cursor < source.endIndex { segments.append(.text(String(source[cursor...]))) }
        return segments
    }
}
