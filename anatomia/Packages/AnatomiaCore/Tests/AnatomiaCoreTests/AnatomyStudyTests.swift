import AnatomiaCore
import Foundation
import Testing

@Test func quizShowsFourUniqueOptionsIncludingTheExpectedStructure() throws {
    var round = AnatomyQuizRound(mode: .identify, structureIDs: [4176, 1129, 1129, 1106, 3283, 3299])
    let catalog: Set<Int> = [4176, 1129, 1106, 3283, 3299]
    #expect(round.count == catalog.count)

    while let target = round.target {
        let options = Set(round.choices)
        #expect(options.count == 4)
        #expect(options.contains(target))
        #expect(options.isSubset(of: catalog))
        let invalid = round.submit(-1)
        #expect(invalid == nil)
        let submitted = round.submit(target)
        let answer = try #require(submitted)
        #expect(answer.isCorrect)
        let repeated = round.submit(target)
        #expect(repeated == nil)
        round.advance()
    }
    #expect(round.correct == 5)
    #expect(round.completed == 5)
    #expect(round.choices.isEmpty)
}

@Test func aPinAnswerCanBeWrongAndRequiresExplicitAdvance() throws {
    var round = AnatomyQuizRound(mode: .pin, structureIDs: [1129, 4176])
    round.advance()
    #expect(round.target == 1129)
    let submitted = round.submit(4176)
    let answer = try #require(submitted)
    #expect(!answer.isCorrect)
    #expect(answer.expected == 1129)
    #expect(round.target == 1129)
    round.advance()
    #expect(round.target == 4176)
    #expect(round.correct == 0)
}

@Test func reviewPreservesSchedulingAfterRoundTrip() throws {
    var queue = AnatomyReviewQueue()
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    queue.enqueue(1129)
    queue.enqueue(4176)
    #expect(queue.dueIDs(at: now) == [1129, 4176])
    let unknown = queue.review(999, rating: .good, now: now)
    let reviewed = queue.review(1129, rating: .good, now: now)
    let repeated = queue.review(1129, rating: .again, now: now)
    #expect(!unknown)
    #expect(reviewed)
    #expect(!repeated)
    queue.enqueue(1129)

    let encoded = try JSONEncoder().encode(queue)
    let decoded = try JSONDecoder().decode(AnatomyReviewQueue.self, from: encoded)
    #expect(decoded.dueIDs(at: now) == [4176])
    #expect(Set(decoded.dueIDs(at: now.addingTimeInterval(86400 * 30))) == [1129, 4176])
}
