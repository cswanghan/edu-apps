import Foundation
import Testing
@testable import CardSeqCore

@Test func addingCardsTrimsWhitespaceAndEnforcesTheFreeLimit() throws {
    var library = CardLibrary()
    try library.add(front: "  Prompt \n", back: " Answer ")
    #expect(library.cards.first?.front == "Prompt")
    #expect(library.cards.first?.back == "Answer")
    #expect(throws: CardLibraryError.missingText) { try library.add(front: "", back: "A") }

    for index in 1..<CardLibrary.capacity {
        try library.add(front: "Prompt \(index)", back: "Answer")
    }
    #expect(throws: CardLibraryError.capacityReached) { try library.add(front: "Overflow", back: "A") }
    #expect(library.cards.count == CardLibrary.capacity)
}

@Test func ratingsUpdateReviewOrderAndPersist() throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let storage = LocalCardLibrary(url: directory.appending(path: "Test/index.json"))
    #expect(try storage.load() == nil)

    let first = StudyCard(front: "First", back: "One")
    let second = StudyCard(front: "Second", back: "Two")
    var library = CardLibrary(cards: [first, second])
    let date = Date(timeIntervalSince1970: 123)
    try library.rate(card: first.id, .again, at: date)
    #expect(library.reviewOrder.map(\.id) == [second.id, first.id])
    #expect(library.cards.first?.lastReview?.rating == .again)
    #expect(library.cards.first?.lastReview?.date == date)
    #expect(throws: CardLibraryError.missingCard) { try library.rate(card: UUID(), .good, at: date) }

    try storage.save(library)
    #expect(try storage.load() == library)
    library.remove(card: first.id)
    try storage.save(library)
    #expect(try storage.load()?.cards == [second])
}

@Test func corruptLocalFileReportsAnError() throws {
    let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: url) }
    try Data("{broken".utf8).write(to: url)
    #expect(throws: DecodingError.self) { try LocalCardLibrary(url: url).load() }
}

@Test func dueQueuePrioritizesLearningAndHonorsDailyLimits() throws {
    var library = CardLibrary()
    for name in ["Due review", "Learning", "New one", "New two"] {
        try library.add(front: name, back: "answer")
    }
    let date = Date(timeIntervalSince1970: 1_796_040_000)
    let review = library.cards[0]
    let learning = library.cards[1]
    let earlier = date.addingTimeInterval(-10 * 86_400)
    try library.rate(card: review.id, .easy, at: earlier)
    try library.rate(card: learning.id, .again, at: date.addingTimeInterval(-60))
    #expect(library.reviewQueue(at: date, newLimit: 3, reviewLimit: 1).map(\.front) == [
        "Learning", "Due review", "New one", "New two"
    ])
    #expect(library.reviewQueue(at: date, newLimit: 1, reviewLimit: 0).map(\.front) == ["Learning"])
    #expect(library.reviewQueue(at: date.addingTimeInterval(-1), newLimit: 0, reviewLimit: 1).map(\.front) == ["Due review"])
}

@Test func undoRestoresThePriorCardAndRemovesItsEvent() throws {
    let date = Date(timeIntervalSince1970: 1_796_040_000)
    var library = CardLibrary(cards: [
        StudyCard(front: "Question", back: "Answer"),
        StudyCard(front: "Second", back: "Answer")
    ])
    let initial = library
    let first = try library.rate(card: library.cards[0].id, .good, at: date)
    let second = try library.rate(card: library.cards[1].id, .easy, at: date)
    #expect(throws: CardLibraryError.cannotUndo) { try library.undo(first) }
    try library.undo(second)
    try library.undo(first)
    #expect(library == initial)
}

@Test func oldRecordsDecodeAndBecomeSchedulable() throws {
    let date = Date(timeIntervalSince1970: 1_796_040_000)
    let json = """
    {"cards":[{"id":"52E5D426-9134-4F30-83DF-2AADAA64F5A7","front":"Old","back":"Card",
    "lastReview":{"rating":"good","date":\(date.timeIntervalSinceReferenceDate)}}]}
    """
    let data = try #require(json.data(using: .utf8))
    let library = try JSONDecoder().decode(CardLibrary.self, from: data)
    #expect(library.cards.first?.nextReview == date.addingTimeInterval(600))
    #expect(library.reviewLogs.isEmpty)
}
