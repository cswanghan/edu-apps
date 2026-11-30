import Foundation
import Testing
@testable import AtlasGoCore

@Test func mapMissProvidesDirectionBeforeRevealAndPreservesRoundScore() throws {
    let places = AtlasPlace.europeanCapitals
    var round = CapitalRound()
    round.advance()
    #expect(round.target == places[0])
    round.select(places[2])
    guard case let .hint(place, distance) = round.feedback else {
        Issue.record("Expected a first-attempt hint")
        return
    }
    #expect(place == places[2])
    #expect(distance.direction == .northwest)
    #expect((1_100...1_120).contains(distance.kilometers))
    round.select(places[2])
    #expect(round.feedback == .hint(place, distance))
    round.select(places[1])
    #expect(round.isResolved)
    #expect(round.missedPlaces == [places[0]])
    round.select(places[0])
    #expect(round.correctCount == 0)

    round.advance()
    #expect(round.feedback == nil)
    #expect(round.target == places[1])
    round.select(places[1])
    #expect(round.feedback == .correct)
    #expect(round.correctCount == 1)
}

@Test func completedAndEmptyRoundsCannotAcceptAnswers() {
    let paris = AtlasPlace.europeanCapitals[0]
    var round = CapitalRound(places: [paris])
    round.select(AtlasPlace.europeanCapitals[1])
    #expect(round.feedback == nil)
    round.select(paris)
    round.advance()
    round.select(paris)
    round.advance()
    #expect(round.target == nil)
    #expect(round.index == 1)
    #expect(round.correctCount == 1)
    #expect(CapitalRound(places: []).target == nil)
}

@Test func longitudeWrapsAcrossDateLine() {
    let start = AtlasCoordinate(latitude: 0, longitude: 179)
    let end = AtlasCoordinate(latitude: 0, longitude: -179)
    let distance = AtlasDistance(from: start, to: end)
    #expect(distance.direction == .east)
    #expect((222...223).contains(distance.kilometers))
}

@Test func aMistakeBreaksStreakEvenIfTheRetrySucceeds() {
    let places = AtlasPlace.europeanCapitals
    var round = CapitalRound(places: [places[0], places[1], places[2]], answers: places)
    round.select(places[0])
    round.advance()
    #expect(round.streak == 1)
    round.select(places[5])
    round.select(places[1])
    round.advance()
    #expect(round.streak == 0)
    #expect(round.correctCount == 2)
    round.select(places[2])
    #expect(round.streak == 1)
    #expect(round.bestStreak == 1)
}

@Test func mistakeReviewPersistsAndReschedulesWithFSRS() throws {
    var progress = AtlasProgress()
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    progress.recordMiss(id: "FR", now: now)
    #expect(progress.dueMistakes(at: now).isEmpty)
    let before = try #require(progress.mistakeCards["FR"])
    #expect(progress.dueMistakes(at: before.due).map(\.id) == ["FR"])
    progress.recordFirstTry(id: "FR", streak: 3, reviewing: false, now: before.due)
    #expect(progress.mistakeCards["FR"] == before)
    progress.recordFirstTry(id: "FR", streak: 1, reviewing: true, now: before.due)
    #expect(progress.dueMistakes(at: before.due).isEmpty)
    #expect(progress.mistakeCards["FR"]?.reps == 2)
    let persisted = try JSONEncoder().encode(progress)
    #expect(try JSONDecoder().decode(AtlasProgress.self, from: persisted) == progress)
}

@Test func streakBonusesAccumulateTowardExplorerRanks() {
    var progress = AtlasProgress()
    for streak in 1...10 {
        progress.recordFirstTry(id: "FR", streak: streak, reviewing: false, now: .now)
    }
    #expect(progress.experience == 135)
    #expect(progress.bestStreak == 10)
    #expect(progress.rank == .apprentice)
    for streak in 11...14 {
        progress.recordFirstTry(id: "DE", streak: streak, reviewing: false, now: .now)
    }
    #expect(progress.experience == 215)
    #expect(progress.rank == .coastalPilot)
    #expect(progress.firstTryIDs == ["FR", "DE"])
}
