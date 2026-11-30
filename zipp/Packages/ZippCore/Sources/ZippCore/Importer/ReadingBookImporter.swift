import CoreFoundation
import CryptoKit
import Foundation

public enum ReadingImportError: Error, Equatable, Sendable {
    case documentTooLarge
    case unsupportedFormat
    case unreadableText
    case invalidEPUB
    case protectedBook
}

public struct ImportedReadingBook: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let author: String?
    public let language: String?
    public let chapters: [ReadingPassage]
}

public enum ReadingBookImporter {
    public static let maximumDocumentBytes = 25_000_000

    public static func read(_ data: Data, filename: String) throws -> ImportedReadingBook {
        guard data.count <= maximumDocumentBytes else { throw ReadingImportError.documentTooLarge }
        let url = URL(fileURLWithPath: filename)
        let name = url.deletingPathExtension().lastPathComponent
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        switch url.pathExtension.lowercased() {
        case "txt":
            let text = try decodeText(data)
            return try makeBook(id: digest, title: name, author: nil, language: nil, sections: textSections(text))
        case "epub":
            return try EPUBReadingImporter.read(data, id: digest, fallbackTitle: name)
        default:
            throw ReadingImportError.unsupportedFormat
        }
    }

    static func makeBook(
        id: String,
        title: String,
        author: String?,
        language: String?,
        sections: [(title: String?, text: String)]
    ) throws -> ImportedReadingBook {
        var chapters: [ReadingPassage] = []
        let hasWord = CharacterSet.alphanumerics
        for section in sections {
            let parts = splitBody(section.text, limit: 1_800)
            for (part, body) in parts.enumerated() where body.unicodeScalars.contains(where: hasWord.contains) {
                guard chapters.count < 2_000 else { throw ReadingImportError.documentTooLarge }
                let sectionTitle = section.title ?? title
                chapters.append(ReadingPassage(
                    id: "\(id)-\(chapters.count)",
                    title: parts.count > 1 ? "\(sectionTitle) · \(part + 1)" : sectionTitle,
                    attribution: author ?? "",
                    text: body,
                    questions: []
                ))
            }
        }
        guard !chapters.isEmpty else { throw ReadingImportError.unreadableText }
        return ImportedReadingBook(id: id, title: title, author: author, language: language, chapters: chapters)
    }

    private static func decodeText(_ data: Data) throws -> String {
        let gb18030 = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(
            CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)
        ))
        let bytes = data.prefix(4)
        let text: String?
        if bytes.starts(with: [0xFF, 0xFE]) || bytes.starts(with: [0xFE, 0xFF]) {
            text = String(data: data, encoding: .utf16)
        } else if let endianness = utf16Endianness(data) {
            text = String(data: data, encoding: endianness)
        } else {
            text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: gb18030)
        }
        guard let text, !text.contains("\0") else { throw ReadingImportError.unreadableText }
        return text.trimmingCharacters(in: CharacterSet(charactersIn: "\u{FEFF}").union(.whitespacesAndNewlines))
    }

    private static func utf16Endianness(_ data: Data) -> String.Encoding? {
        guard data.count >= 4, data.count.isMultiple(of: 2), data.contains(0) else { return nil }
        let sample = Array(data.prefix(300))
        let pairs = sample.count / 2
        let lowZeros = stride(from: 0, to: pairs * 2, by: 2).filter { sample[$0] == 0 }.count
        let highZeros = stride(from: 1, to: pairs * 2, by: 2).filter { sample[$0] == 0 }.count
        if lowZeros > pairs / 2, highZeros == 0 { return .utf16BigEndian }
        if highZeros > pairs / 2, lowZeros == 0 { return .utf16LittleEndian }
        return nil
    }

    private static func textSections(_ text: String) -> [(title: String?, text: String)] {
        let heading = #"^(第[零一二三四五六七八九十百千万0-9]+[章节回卷]|Chapter\s+[0-9IVXLCDM]+\b)"#
        var sections: [(title: String?, text: String)] = []
        var title: String?
        var lines: [String] = []
        for sourceLine in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let line = sourceLine.trimmingCharacters(in: .whitespaces)
            if line.count <= 100, line.range(of: heading, options: [.regularExpression, .caseInsensitive]) != nil {
                if !lines.isEmpty { sections.append((title, lines.joined(separator: "\n"))) }
                title = line
                lines.removeAll(keepingCapacity: true)
            } else {
                lines.append(line)
            }
        }
        if !lines.isEmpty { sections.append((title, lines.joined(separator: "\n"))) }
        return sections
    }

    private static func splitBody(_ text: String, limit: Int) -> [String] {
        var pieces: [String] = []
        var start = text.startIndex
        while start < text.endIndex {
            let end = text.index(start, offsetBy: limit, limitedBy: text.endIndex) ?? text.endIndex
            let cut: String.Index
            if end != text.endIndex {
                let endWindow = text.index(end, offsetBy: -250, limitedBy: start) ?? start
                let separator = text[endWindow..<end].lastIndex(where: {
                    $0.isWhitespace || "。！？.!?；;".contains($0)
                })
                cut = separator.map { text.index(after: $0) } ?? end
            } else {
                cut = end
            }
            let body = text[start..<cut].trimmingCharacters(in: .whitespacesAndNewlines)
            if !body.isEmpty { pieces.append(body) }
            start = cut
        }
        return pieces
    }
}
