import EduSRS
import Foundation

public enum StudyRating: String, CaseIterable, Codable, Sendable {
    case again, hard, good, easy

    var schedulerRating: FSRSRating {
        switch self {
        case .again: .again
        case .hard: .hard
        case .good: .good
        case .easy: .easy
        }
    }
}

public struct StudyCard: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let front: String
    public let back: String
    public let deckPath: String?
    public let cloze: ClozeTarget?
    public let images: Images?

    public struct Images: Codable, Equatable, Sendable {
        public let front: [String]
        public let back: [String]
    }

    public struct ClozeTarget: Codable, Equatable, Sendable {
        public let noteID: UUID
        public let source: String
        public let group: Int
        public let extra: String?

        init(noteID: UUID, source: String, group: Int, extra: String? = nil) {
            self.noteID = noteID
            self.source = source
            self.group = group
            self.extra = extra
        }
    }

    public private(set) var lastReview: Review?
    private var fsrs: FSRSCard?

    public struct Review: Codable, Equatable, Sendable {
        public let rating: StudyRating
        public let date: Date
    }

    public init(
        id: UUID = UUID(), front: String, back: String, deckPath: String? = nil,
        cloze: ClozeTarget? = nil, images: Images? = nil
    ) {
        self.id = id
        self.front = front
        self.back = back
        self.deckPath = deckPath
        self.cloze = cloze
        self.images = images
    }

    mutating func restoreReview(_ review: Review, intervalDays: Int, repetitions: Int, lapses: Int) {
        var card = FSRSCard(id: id.uuidString, due: review.date.addingTimeInterval(Double(intervalDays) * 86_400))
        card.stability = Double(intervalDays)
        card.difficulty = 5
        card.scheduledDays = intervalDays
        card.reps = repetitions
        card.lapses = lapses
        card.state = .review
        card.lastReview = review.date
        lastReview = review
        fsrs = card
    }

    var schedule: FSRSCard {
        if let fsrs { return fsrs }
        let new = FSRSCard(id: id.uuidString)
        guard let lastReview else { return new }
        return FSRSScheduler().review(card: new, rating: lastReview.rating.schedulerRating, now: lastReview.date).card
    }

    public var nextReview: Date? {
        let card = schedule
        return card.state == .new ? nil : card.due
    }

    public func interval(for rating: StudyRating, at date: Date) -> TimeInterval {
        let next = FSRSScheduler().review(card: schedule, rating: rating.schedulerRating, now: date).card
        return next.due.timeIntervalSince(date)
    }

    mutating func rate(_ rating: StudyRating, at date: Date) -> FSRSReviewLog {
        let result = FSRSScheduler().review(card: schedule, rating: rating.schedulerRating, now: date)
        fsrs = result.card
        lastReview = Review(rating: rating, date: result.log.reviewedAt)
        return result.log
    }
}

public enum CardLibraryError: Error, Equatable {
    case missingText, capacityReached, missingCard, cannotUndo
    case invalidDeckName, duplicateDeck, missingDeck, invalidCloze
}

public enum CardDeck: Hashable, Sendable {
    case all
    case original
    case named(String)

    fileprivate func includes(_ card: StudyCard) -> Bool {
        switch self {
        case .all: true
        case .original: card.deckPath == nil
        case .named(let path): card.deckPath == path || card.deckPath?.hasPrefix(path + "::") == true
        }
    }
}

public struct CardLibrary: Codable, Equatable, Sendable {
    public struct ReviewUndo: Sendable {
        fileprivate let previous: StudyCard
        fileprivate let log: FSRSReviewLog
    }

    public static let capacity = 100
    public private(set) var cards: [StudyCard]
    public private(set) var reviewLogs: [FSRSReviewLog]
    public private(set) var namedDecks: [String]

    public init(cards: [StudyCard] = []) {
        self.cards = cards
        reviewLogs = []
        namedDecks = Self.deckPaths(in: cards.compactMap(\.deckPath))
    }

    private enum CodingKeys: CodingKey { case cards, reviewLogs, namedDecks }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        cards = try container.decode([StudyCard].self, forKey: .cards)
        reviewLogs = try container.decodeIfPresent([FSRSReviewLog].self, forKey: .reviewLogs) ?? []
        let declared = try container.decodeIfPresent([String].self, forKey: .namedDecks) ?? []
        namedDecks = Self.deckPaths(in: declared + cards.compactMap(\.deckPath))
    }

    public var decks: [CardDeck] { [.original] + namedDecks.map(CardDeck.named) }

    public func cards(in deck: CardDeck) -> [StudyCard] { cards.filter(deck.includes) }

    @discardableResult
    public mutating func createDeck(_ name: String) throws -> CardDeck {
        let components = name.components(separatedBy: "::").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard components.allSatisfy({ !$0.isEmpty && !$0.contains(where: \.isNewline) })
        else { throw CardLibraryError.invalidDeckName }
        let path = components.joined(separator: "::")
        guard !namedDecks.contains(path) else { throw CardLibraryError.duplicateDeck }
        namedDecks = Self.deckPaths(in: namedDecks + [path])
        return .named(path)
    }

    private static func deckPaths(in paths: [String]) -> [String] {
        Set(paths.flatMap { path -> [String] in
            let parts = path.components(separatedBy: "::")
            return parts.indices.map { parts[...$0].joined(separator: "::") }
        }).sorted()
    }

    public var reviewOrder: [StudyCard] {
        cards.enumerated().sorted { first, second in
            let firstDate = first.element.lastReview?.date ?? .distantPast
            let secondDate = second.element.lastReview?.date ?? .distantPast
            return firstDate == secondDate ? first.offset < second.offset : firstDate < secondDate
        }.map(\.element)
    }

    /// Due learning cards, due review cards, then new cards within the daily limits.
    public func reviewQueue(
        at now: Date, calendar: Calendar = .current, newLimit: Int = 20, reviewLimit: Int = 200, deck: CardDeck = .all
    ) -> [StudyCard] {
        let candidates = cards(in: deck)
        let candidateIDs = Set(candidates.map { $0.id.uuidString })
        let today = calendar.startOfDay(for: now)
        let answeredToday = reviewLogs.filter { log in
            log.reviewedAt >= today && log.reviewedAt <= now && (deck == .all || candidateIDs.contains(log.cardID))
        }
        let remainingNew = max(0, max(0, newLimit) - answeredToday.filter { $0.previousState == .new }.count)
        let remainingReview = max(0, max(0, reviewLimit) - answeredToday.filter { $0.previousState == .review }.count)
        let byDue = candidates.enumerated().map { (offset: $0.offset, card: $0.element, schedule: $0.element.schedule) }
        let due = byDue.filter { $0.schedule.state != .new && $0.schedule.due <= now }
            .sorted { first, second in
                first.schedule.due == second.schedule.due
                    ? first.offset < second.offset : first.schedule.due < second.schedule.due
            }
        let reviewedIDs = Set(answeredToday.map(\.cardID))
        let reviewedNotes = Set(candidates.compactMap { card in
            reviewedIDs.contains(card.id.uuidString) ? card.cloze?.noteID : nil
        })
        var queuedNotes = Set<UUID>()
        func withinLimit(_ ordered: [StudyCard], limit: Int) -> [StudyCard] {
            var result: [StudyCard] = []
            for card in ordered {
                guard result.count < limit else { break }
                if let note = card.cloze?.noteID {
                    if reviewedNotes.contains(note), !reviewedIDs.contains(card.id.uuidString) { continue }
                    if !queuedNotes.insert(note).inserted { continue }
                }
                result.append(card)
            }
            return result
        }
        let learning = withinLimit(due.filter { $0.schedule.state == .learning || $0.schedule.state == .relearning }.map(\.card), limit: .max)
        let review = withinLimit(due.filter { $0.schedule.state == .review }.map(\.card), limit: remainingReview)
        let fresh = withinLimit(byDue.filter { $0.schedule.state == .new }.map(\.card), limit: remainingNew)
        return learning + review + fresh
    }

    public func metrics(at now: Date, calendar: Calendar = .current) -> StudyMetrics {
        StudyMetrics(reviews: reviewLogs, cards: cards.map(\.schedule), now: now, calendar: calendar)
    }

    public mutating func add(front: String, back: String, in deck: CardDeck = .original, capacity: Int = Self.capacity) throws {
        let front = front.trimmingCharacters(in: .whitespacesAndNewlines)
        let back = back.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !front.isEmpty, !back.isEmpty else { throw CardLibraryError.missingText }
        guard cards.count < capacity else { throw CardLibraryError.capacityReached }
        cards.append(StudyCard(front: front, back: back, deckPath: try path(for: deck)))
    }

    public mutating func addCloze(_ source: String, in deck: CardDeck = .original, capacity: Int = Self.capacity) throws {
        let note = ClozeNote(source)
        guard !note.groups.isEmpty, !note.hasEmptyAnswers else { throw CardLibraryError.invalidCloze }
        guard cards.count <= capacity, note.groups.count <= capacity - cards.count else { throw CardLibraryError.capacityReached }
        let deckPath = try path(for: deck)
        let noteID = UUID()
        let newCards = note.groups.map { group in
            let segments = note.segments(for: group)
            return StudyCard(
                front: segments.map { $0.display(revealed: false) }.joined(),
                back: segments.map { $0.display(revealed: true) }.joined(),
                deckPath: deckPath, cloze: .init(noteID: noteID, source: source, group: group)
            )
        }
        cards.append(contentsOf: newCards)
    }

    private func path(for deck: CardDeck) throws -> String? {
        guard case .named(let name) = deck else { return nil }
        guard namedDecks.contains(name) else { throw CardLibraryError.missingDeck }
        return name
    }

    @discardableResult
    public mutating func rate(card id: StudyCard.ID, _ rating: StudyRating, at date: Date) throws -> ReviewUndo {
        guard let index = cards.firstIndex(where: { $0.id == id }) else { throw CardLibraryError.missingCard }
        let previous = cards[index]
        let log = cards[index].rate(rating, at: date)
        reviewLogs.append(log)
        return ReviewUndo(previous: previous, log: log)
    }

    public mutating func undo(_ review: ReviewUndo) throws {
        guard let index = cards.firstIndex(where: { $0.id == review.previous.id }),
              reviewLogs.last == review.log
        else { throw CardLibraryError.cannotUndo }
        cards[index] = review.previous
        reviewLogs.removeLast()
    }

    mutating func merge(from imported: CardLibrary, capacity: Int = Self.capacity) throws {
        var known = Set(cards.map(\.id))
        var incoming: [StudyCard] = []
        for card in imported.cards where known.insert(card.id).inserted {
            guard !card.front.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || card.images?.front.isEmpty == false,
                  !card.back.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || card.images?.back.isEmpty == false
            else { throw CardLibraryError.missingText }
            incoming.append(card)
        }
        guard incoming.isEmpty || (cards.count <= capacity && incoming.count <= capacity - cards.count) else { throw CardLibraryError.capacityReached }
        let importedIDs = Set(incoming.map { $0.id.uuidString })
        namedDecks = Self.deckPaths(in: namedDecks + imported.namedDecks)
        cards.append(contentsOf: incoming)
        reviewLogs.append(contentsOf: imported.reviewLogs.filter { importedIDs.contains($0.cardID) })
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
