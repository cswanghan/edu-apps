import Foundation

enum SearchTerms {
    static func make(_ input: String) -> [String] {
        var terms: [String] = []
        var buffer = ""
        var han = false

        func flush() {
            guard !buffer.isEmpty else { return }
            if han && buffer.count > 2 {
                let chars = Array(buffer)
                for part in zip(chars, chars.dropFirst()) {
                    terms.append("\"\(part.0)\(part.1)\"")
                }
            } else {
                terms.append("\"\(buffer)\"" + (han ? "" : "*"))
            }
            buffer = ""
        }

        for character in input.prefix(48) {
            if character.isLetter || character.isNumber {
                let isHan = character.unicodeScalars.contains {
                    (0x3400...0x9FFF).contains($0.value) || (0x20000...0x2FA1F).contains($0.value)
                }
                if !buffer.isEmpty && isHan != han { flush() }
                han = isHan
                buffer.append(character)
            } else {
                flush()
            }
        }
        flush()
        return terms
    }
}
