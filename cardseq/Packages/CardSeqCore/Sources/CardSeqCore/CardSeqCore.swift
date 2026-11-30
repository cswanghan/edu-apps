import Foundation

public enum StudyRating: String, CaseIterable, Codable, Sendable {
    case again, hard, good, easy
}

public struct StudyCard: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let front: String
    public let back: String
    public private(set) var lastReview: Review?

    public struct Review: Codable, Equatable, Sendable {
        public let rating: StudyRating
        public let date: Date
    }

    public init(id: UUID = UUID(), front: String, back: String) {
        self.id = id
        self.front = front
        self.back = back
    }

    mutating func rate(_ rating: StudyRating, at date: Date) {
        lastReview = Review(rating: rating, date: date)
    }
}

public enum CardLibraryError: Error, Equatable {
    case missingText, capacityReached, missingCard
}

public struct CardLibrary: Codable, Equatable, Sendable {
    public static let capacity = 100
    public private(set) var cards: [StudyCard]

    public init(cards: [StudyCard] = []) {
        self.cards = cards
    }

    public var reviewOrder: [StudyCard] {
        cards.sorted { first, second in
            let firstDate = first.lastReview?.date ?? .distantPast
            let secondDate = second.lastReview?.date ?? .distantPast
            return firstDate < secondDate
        }
    }

    public mutating func add(front: String, back: String) throws {
        let front = front.trimmingCharacters(in: .whitespacesAndNewlines)
        let back = back.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !front.isEmpty, !back.isEmpty else { throw CardLibraryError.missingText }
        guard cards.count < Self.capacity else { throw CardLibraryError.capacityReached }
        cards.append(StudyCard(front: front, back: back))
    }

    public mutating func rate(card id: StudyCard.ID, _ rating: StudyRating, at date: Date) throws {
        guard let index = cards.firstIndex(where: { $0.id == id }) else { throw CardLibraryError.missingCard }
        cards[index].rate(rating, at: date)
    }

    public mutating func remove(card id: StudyCard.ID) {
        cards.removeAll { $0.id == id }
    }
}

public struct LocalCardLibrary: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func load() throws -> CardLibrary? {
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(CardLibrary.self, from: data)
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
    }

    public func save(_ library: CardLibrary) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(library)
        try data.write(to: url, options: .atomic)
    }
}
