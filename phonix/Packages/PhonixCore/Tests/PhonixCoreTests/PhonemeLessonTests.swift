import Testing
import PhonixCore

struct PhonemeLessonTests {
    @Test func modelsAccentsAndSpelling() {
        let lesson = PhonemeLesson.starters[0]
        #expect(lesson.symbol(in: .british) == "iː")
        #expect(lesson.symbol(in: .american) == "i")
        #expect(PhonixAccent.american.voiceLanguage == "en-US")
        #expect(PhonixAccent.british.voiceLanguage == "en-GB")
        #expect(lesson.words.map(\.text) == ["sheep", "beat", "key"])
        #expect(lesson.pose.tongueTop.y < PhonemeLesson.starters[3].pose.tongueTop.y)
    }

    @Test func quizRequiresValidUniqueSelectionsAndRetainsActualScore() throws {
        var quiz = WordListeningQuiz(pairs: PhonemeLesson.starters[0].pairs)
        #expect(quiz.rounds.count == 4)
        quiz.advance()
        #expect(quiz.index == 0)
        let round = try #require(quiz.current)
        quiz.select(PhonixWord("", "outside", ""))
        #expect(quiz.selection == nil)
        quiz.select(round.target)
        quiz.select(round.target)
        #expect(quiz.score == 1)
        quiz.advance()
        while let current = quiz.current {
            let distractor = try #require(current.options.first { $0 != current.target })
            quiz.select(distractor)
            quiz.advance()
        }
        #expect(quiz.score == 1)
        #expect(quiz.index == 4)
        #expect(WordListeningQuiz(pairs: [[], [round.target, round.target]]).rounds.isEmpty)
    }
}
