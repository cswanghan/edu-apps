import Foundation

public enum CardExchangeFormat: String, CaseIterable, Sendable {
    case csv
    case json
}

public enum CardExchangeError: Error, Equatable {
    case unsupportedEncoding
    case malformedCSV
    case malformedMedia
    case missingFields(Int)
}

public enum CardExchange {
    public static func encode(
        _ library: CardLibrary, format: CardExchangeFormat, csvDeck: CardDeck = .all, media: [String: Data] = [:]
    ) throws -> Data {
        switch format {
        case .json:
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            return try encoder.encode(Backup(library: library, media: media))
        case .csv:
            let lines = library.cards(in: csvDeck).map { quote($0.front) + "," + quote($0.back) }
            return Data((["front,back"] + lines).joined(separator: "\r\n").appending("\r\n").utf8)
        }
    }

    public static func backupMedia(from data: Data) throws -> [String: Data] {
        try JSONDecoder().decode(BackupMedia.self, from: data).media ?? [:]
    }

    private struct BackupMedia: Decodable {
        let media: [String: Data]?
    }

    private struct Backup: Encodable {
        let library: CardLibrary
        let media: [String: Data]

        func encode(to encoder: any Encoder) throws {
            try library.encode(to: encoder)
            guard !media.isEmpty else { return }
            var container = encoder.container(keyedBy: Key.self)
            try container.encode(media, forKey: .media)
        }

        private enum Key: CodingKey { case media }
    }

    public static func importCards(
        _ data: Data, format: CardExchangeFormat, into library: CardLibrary, csvDeck: CardDeck = .original,
        capacity: Int = CardLibrary.capacity
    ) throws -> CardLibrary {
        var staged = library
        switch format {
        case .json:
            let imported = try JSONDecoder().decode(CardLibrary.self, from: data)
            try staged.merge(from: imported, capacity: capacity)
        case .csv:
            guard let text = String(data: data, encoding: .utf8) else { throw CardExchangeError.unsupportedEncoding }
            let rows = try parseCSV(text)
            let columns = rows.first?.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            let hasHeader = columns == ["front", "back"]
            for (index, fields) in rows.enumerated().dropFirst(hasHeader ? 1 : 0) {
                if fields.count == 1, fields[0].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
                guard fields.count == 2 else { throw CardExchangeError.missingFields(index + 1) }
                try staged.add(front: fields[0], back: fields[1], in: csvDeck, capacity: capacity)
            }
        }
        return staged
    }

    private enum FieldState {
        case start
        case unquoted
        case quoted
        case afterQuote
    }

    private static func parseCSV(_ text: String) throws -> [[String]] {
        let characters = text.first == "\u{FEFF}" ? text.dropFirst() : text[...]
        var state = FieldState.start
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""

        func endField() {
            row.append(field)
            field = ""
            state = .start
        }

        func endRow() {
            endField()
            rows.append(row)
            row = []
        }

        for character in characters {
            if state == .quoted {
                if character == "\"" {
                    state = .afterQuote
                } else {
                    field.append(character)
                }
                continue
            }

            switch character {
            case ",":
                endField()
            case "\r", "\n", "\r\n":
                endRow()
            case "\"" where state == .start:
                state = .quoted
            case "\"" where state == .afterQuote:
                field.append(character)
                state = .quoted
            case "\"":
                throw CardExchangeError.malformedCSV
            default:
                guard state != .afterQuote else { throw CardExchangeError.malformedCSV }
                state = .unquoted
                field.append(character)
            }
        }
        guard state != .quoted else { throw CardExchangeError.malformedCSV }
        if !row.isEmpty || !field.isEmpty || state == .afterQuote {
            endRow()
        }
        return rows
    }

    private static func quote(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
