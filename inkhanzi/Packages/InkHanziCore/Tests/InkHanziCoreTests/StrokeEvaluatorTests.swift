import Testing
import InkHanziCore

struct StrokeEvaluatorTests {
    private let horizontal = [InkPoint(0.2, 0.5), InkPoint(0.8, 0.5)]

    @Test func perfectStrokesMatchAcrossAllLessons() {
        for lesson in InkLesson.starter {
            for stroke in lesson.strokes {
                #expect(StrokeEvaluator().evaluate(stroke.median, against: stroke.median) == .accepted(100))
            }
        }
    }

    @Test func rejectsDirectionLengthAndWrongPosition() {
        let evaluator = StrokeEvaluator()
        #expect(evaluator.evaluate(horizontal.reversed(), against: horizontal) == .wrongDirection)
        #expect(evaluator.evaluate([horizontal[0], InkPoint(0.3, 0.5)], against: horizontal) == .wrongLength)
        #expect(evaluator.evaluate([InkPoint(0.2, 0.1), InkPoint(0.8, 0.1)], against: horizontal) == .wrongStart)
        #expect(evaluator.evaluate([InkPoint(0.2, 0.5), InkPoint(0.2, 0.95)], against: horizontal) == .offTrack)
    }

    @Test func ignoresTapAndHandlesRepeatedSamples() {
        let evaluator = StrokeEvaluator()
        #expect(evaluator.evaluate([horizontal[0]], against: horizontal) == .ignored)
        #expect(evaluator.evaluate([horizontal[0], horizontal[0], horizontal[1], horizontal[1]], against: horizontal) == .accepted(100))
        #expect(evaluator.evaluate(horizontal, against: []) == .offTrack)
    }

    @Test func normalizesSearchTerms() {
        #expect(InkLesson.starter.filter { $0.matches(" SHI ") }.map(\.glyph) == ["十"])
        #expect(InkLesson.starter.filter { $0.matches("人") }.map(\.glyph) == ["人"])
        #expect(InkLesson.starter.allSatisfy { $0.matches("") })
        #expect(InkLesson.starter.allSatisfy { !$0.matches("abc") })
    }
}
