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
