import Testing
@testable import ZippCore

@Test func alignsLatinAndHanFocusWithinPunctuation() {
    #expect(ReadingEngine.anchor(in: "A") == 0)
    #expect(ReadingEngine.anchor(in: "to") == 1)
    #expect(ReadingEngine.anchor(in: "reader") == 2)
    #expect(ReadingEngine.anchor(in: "“comprehension”") == 4)
    #expect(ReadingEngine.anchor(in: "uncharacteristically") == 4)
    #expect(ReadingEngine.anchor(in: "《春江花月》") == 2)
    #expect(ReadingEngine.anchor(in: "…") == 0)
}

@Test func mixedReadingKeepsPunctuationAndSentenceBoundaries() {
    let tokens = ReadingEngine.tokenize("明月出天山。 Swift is fun.\nRead the text.")
    #expect(tokens.map(\.text).joined() == "明月出天山。Swiftisfun.Readthetext.")
    #expect(tokens.first?.sentence == 0)
    #expect(tokens.last?.endsParagraph == true)
    #expect(tokens.contains { $0.segments.focus == "w" && $0.text == "Swift" })
    #expect(ReadingEngine.tokenize("。 \n").isEmpty)
    let lastIndex = tokens.count - 1
    let currentStart = ReadingEngine.rewindIndex(in: tokens, from: lastIndex)
    let previousStart = ReadingEngine.rewindIndex(in: tokens, from: currentStart)
    #expect(currentStart < lastIndex)
    #expect(previousStart < currentStart)
    #expect(ReadingEngine.rewindIndex(in: tokens, from: -1) == 0)
    #expect(ReadingEngine.rewindIndex(in: tokens, from: 0) == 0)
}

@Test func paceHonorsPausesLongWordsAndWarmup() throws {
    let tokens = ReadingEngine.tokenize("A, book. More literature for comprehensively engaged readers.")
    let comma = try #require(tokens.first)
    let fullStop = try #require(tokens.first { $0.text == "book." })
    let paragraph = try #require(tokens.last)
    let short = try #require(tokens.first { $0.text == "for" })
    let long = try #require(tokens.first { $0.text == "comprehensively" })
    let duration: (ReadingToken) -> Double = { ReadingEngine.duration(for: $0, speed: 300) }
    #expect(duration(short) < duration(comma))
    #expect(duration(comma) < duration(fullStop))
    #expect(duration(fullStop) < duration(paragraph))
    #expect(duration(short) < duration(long))
    #expect(duration(short) < ReadingEngine.duration(for: short, speed: 300, warmupStep: 0))
    #expect(ReadingEngine.duration(for: short, speed: 0) == ReadingEngine.duration(for: short, speed: 150))
}

@Test func bundledPassagesHaveValidFramesAndThreeComprehensionQuestions() {
    for passage in ReadingPassage.library {
        let tokens = ReadingEngine.tokenize(passage.text)
        #expect(!tokens.isEmpty)
        #expect(tokens.allSatisfy { $0.anchor >= 0 && $0.anchor < $0.text.count })
        #expect(passage.questions.count == 3)
        #expect(passage.questions.allSatisfy { $0.answers.indices.contains($0.correctIndex) })
    }

    let threeCharacters = ReadingToken(text: "明月光", anchor: 1, sentence: 0, endsParagraph: false)
    let fourCharacters = ReadingToken(text: "山高水长", anchor: 1, sentence: 0, endsParagraph: false)
    #expect(ReadingEngine.duration(for: threeCharacters, speed: 300) < ReadingEngine.duration(for: fourCharacters, speed: 300))
}

@Test func offlineBooksIncludeCompleteChaptersAndFourAnswerChoices() {
    let books = BuiltinReadingBook.library
    let chapters = books.flatMap(\.chapters)
    #expect(books.count == 20)
    #expect(books.count(where: { $0.language == .english }) == 10)
    #expect(books.count(where: { $0.language == .chinese }) == 10)
    #expect(Set(books.filter(\.isFreeTier).map(\.id)) == ["henry-selected", "alice-selected", "luxun-dawn"])
    #expect(chapters.count == 60)
    #expect(Set(chapters.map(\.id)).count == chapters.count)
    for book in books {
        #expect((3...5).contains(book.chapters.count))
    }
    for chapter in chapters {
        #expect(chapter.text.count >= 150)
        #expect(ReadingEngine.tokenize(String(chapter.text.prefix(240))).count > 10)
        #expect(chapter.questions.count == 3)
        for question in chapter.questions {
            #expect(Set(question.answers).count == 4)
            #expect(question.answers.indices.contains(question.correctIndex))
        }
    }
}
