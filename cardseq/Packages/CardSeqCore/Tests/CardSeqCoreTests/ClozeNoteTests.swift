import Foundation
import Testing
@testable import CardSeqCore

@Test func clozeExpandsGroupAndHintsPreservingOtherText() throws {
    let note = ClozeNote("{{c2::甲}}\n{{c1::乙::提示}}、{{c1::丙}}🙂")
    #expect(note.groups == [1, 2])
    #expect(note.segments(for: 1).map { $0.display(revealed: false) }.joined() == "甲\n[ 提示 ]、[ … ]🙂")
    #expect(note.segments(for: 2).map { $0.display(revealed: true) }.joined() == "甲\n乙、丙🙂")
    #expect(ClozeNote("x {{c1::oops").segments(for: 1) == [.text("x {{c1::oops")])
    #expect(ClozeNote("{{c99::x\ny}} {{c100::z}}").groups == [99])
    #expect(ClozeNote("{{c2:: ::hint}}").hasEmptyAnswers)
}

@Test func clozeWritesAtomicallyAndKeepsBackupAndSiblingSchedule() throws {
    var library = CardLibrary()
    try library.addCloze("In {{c1::winter}}, water may become {{c2::ice}}.")
    let cards = library.cards
    #expect(cards.count == 2)
    #expect(cards[0].cloze?.noteID == cards[1].cloze?.noteID)
    try library.add(front: "Other", back: "One")
    let date = Date.now
    #expect(library.reviewQueue(at: date).map(\.id) == [cards[0].id, library.cards[2].id])
    let undo = try library.rate(card: cards[0].id, .good, at: date)
    #expect(!library.reviewQueue(at: date).contains { $0.id == cards[1].id })
    try library.undo(undo)
    let backup = try CardExchange.encode(library, format: .json)
    #expect(try CardExchange.importCards(backup, format: .json, into: CardLibrary()) == library)
    var nearlyFull = CardLibrary(cards: (0..<99).map { StudyCard(front: String($0), back: "Answer") })
    #expect(throws: CardLibraryError.capacityReached) {
        try nearlyFull.addCloze("{{c1::one}} + {{c2::two}}")
    }
    #expect(nearlyFull.cards.count == 99)
    #expect(throws: CardLibraryError.invalidCloze) { try nearlyFull.addCloze("{{c1::}}") }
}
