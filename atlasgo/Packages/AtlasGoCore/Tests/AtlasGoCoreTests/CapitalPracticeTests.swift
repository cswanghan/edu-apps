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
