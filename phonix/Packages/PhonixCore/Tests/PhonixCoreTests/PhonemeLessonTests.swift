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
        var quiz = WordListeningQuiz(pairs: PhonemeLesson.starters[0].pairs(in: .british))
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

@Test func catalogContains48DistinctLessonsAndEnoughAccentContrasts() {
    let lessons = PhonemeLesson.catalog
    #expect(lessons.count == 48)
    #expect(lessons.filter { $0.category.isVowel }.count == 20)
    #expect(lessons.filter { !$0.category.isVowel }.count == 28)
    #expect(Set(lessons.map(\.id)).count == 48)
    #expect(lessons.filter { $0.isFree }.count == 12)
    for accent in PhonixAccent.allCases {
        let contrasts = Set(lessons.flatMap { $0.pairs(in: accent) }.map { $0.map(\.text).sorted() })
        #expect(contrasts.count >= 60)
    }
}

@Test func diphthongPalateGeometryInterpolatesBetweenAuthoredPositions() throws {
    let lesson = try #require(PhonemeLesson.catalog.first { $0.id == "price" })
    let end = try #require(lesson.endPose)
    let middle = lesson.pose.interpolated(to: end, progress: 0.5)
    #expect(lesson.pose.interpolated(to: end, progress: -1) == lesson.pose)
    #expect(lesson.pose.interpolated(to: end, progress: 2) == end)
    #expect(middle.tongueTop.y < lesson.pose.tongueTop.y)
    #expect(middle.tongueTop.y > end.tongueTop.y)
}

@Test func accentSpecificContrastsAreUsedOnlyForTheirAccent() throws {
    let cure = try #require(PhonemeLesson.catalog.first { $0.id == "cure" })
    #expect(!cure.pairs(in: .british).isEmpty)
    #expect(cure.pairs(in: .american).isEmpty)
    let theta = try #require(PhonemeLesson.catalog.first { $0.id == "theta" })
    #expect(theta.place == .dental)
    #expect(!theta.voiced)
    #expect(theta.isFree)
}
