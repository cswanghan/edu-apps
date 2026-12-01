import Foundation

/// Imported markup becomes plain text and a list of local image names.
struct APKGHTML {
    let text: String
    let images: [String]

    private static let removedBlocks = regex(#"(?is)<!--.*?(?:-->|$)|<(script|style)\b[^>]*>.*?(?:</\1\s*>|$)"#)
    private static let sound = regex(#"(?i)\[sound:[^\]\r\n]+\]"#)
    private static let breaks = regex(#"(?i)</?(?:br|div|p|li|tr|blockquote|h[1-6])(?:\s[^>]*)?\s*/?>"#)
    private static let image = regex(#"(?i)<img\b(?:\"[^\"]*\"|'[^']*'|[^\"'<>])*>"#)
    private static let source = regex(#"(?i)\ssrc\s*=\s*(?:\"([^\"]*)\"|'([^']*)'|([^\s\"'=<>]+))"#)
    private static let tags = regex(#"</?[A-Za-z](?:\"[^\"]*\"|'[^']*'|[^\"'<>])*>"#)
    private static let entities = regex(#"&(?:#[xX][0-9a-fA-F]{1,6}|#[0-9]{1,7}|[A-Za-z]{1,16});"#)
    private static let named: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": " ",
        "ndash": "–", "mdash": "—", "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”",
        "hellip": "…", "middot": "·", "copy": "©", "reg": "®", "times": "×", "divide": "÷",
    ]

    init(_ source: String) {
        let withoutBlocks = Self.replace(Self.removedBlocks, in: source, with: "")
        images = Self.image.matches(in: withoutBlocks, range: Self.range(withoutBlocks)).compactMap { match in
            guard let imageRange = Range(match.range, in: withoutBlocks) else { return nil }
            let tag = String(withoutBlocks[imageRange])
            guard let found = Self.source.firstMatch(in: tag, range: Self.range(tag)) else { return nil }
            let name = (1...3).compactMap { Range(found.range(at: $0), in: tag) }.first.map { String(tag[$0]) }
            return name.map(Self.decodeEntities)
        }
        let lines = Self.replace(Self.breaks, in: withoutBlocks, with: "\n")
        let noTags = Self.replace(Self.tags, in: lines, with: "")
        let noSound = Self.replace(Self.sound, in: noTags, with: "")
        let decoded = Self.decodeEntities(noSound)
        let allowed = decoded.unicodeScalars.filter {
            !CharacterSet.controlCharacters.contains($0) || $0 == "\n" || $0 == "\t"
        }
        text = String(String.UnicodeScalarView(allowed)).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func regex(_ pattern: String) -> NSRegularExpression {
        // These expressions are fixed by the importer.
        try! NSRegularExpression(pattern: pattern)
    }

    private static func range(_ text: String) -> NSRange { NSRange(text.startIndex..., in: text) }

    private static func replace(_ regex: NSRegularExpression, in text: String, with replacement: String) -> String {
        regex.stringByReplacingMatches(in: text, range: range(text), withTemplate: replacement)
    }

    private static func decodeEntities(_ text: String) -> String {
        var output = ""
        var position = text.startIndex
        for match in entities.matches(in: text, range: range(text)) {
            guard let found = Range(match.range, in: text) else { continue }
            output += text[position..<found.lowerBound]
            let token = text[found].dropFirst().dropLast()
            let value: String?
            if token.hasPrefix("#") {
                let number = token.dropFirst()
                let hex = number.first == "x" || number.first == "X"
                value = UInt32(hex ? number.dropFirst() : number, radix: hex ? 16 : 10)
                    .flatMap(Unicode.Scalar.init).map(String.init)
            } else {
                value = named[String(token)]
            }
            output += value ?? String(text[found])
            position = found.upperBound
        }
        output += text[position...]
        return output
    }
}
