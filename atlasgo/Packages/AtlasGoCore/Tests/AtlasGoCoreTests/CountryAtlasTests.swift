import Testing
@testable import AtlasGoCore

@Test func everyCountryHasAGradableInteriorFeedbackLocation() {
    let atlas = CountryAtlas.offline
    #expect(atlas.isAvailable)
    #expect(atlas.places.count == 195)
    #expect(Set(atlas.places.map(\.id)) == Set(AtlasCatalog.countries.map(\.id)))
    #expect(atlas.disputed.count == 28)
    #expect(atlas.smallPlaces.contains { $0.id == "VA" })
    for place in atlas.places {
        #expect(atlas.select(place.coordinate) == .country(place.id))
    }
}

@Test func hitsRealMultipolygonCountriesAcrossTheAntimeridianAndOverseas() {
    let atlas = CountryAtlas.offline
    #expect(atlas.select(.init(latitude: 48.85, longitude: 2.35)) == .country("FR"))
    #expect(atlas.select(.init(latitude: 4.85, longitude: -52.31)) == .country("FR"))
    #expect(atlas.select(.init(latitude: 1.3599, longitude: 173.1335)) == .country("KI"))
    #expect(atlas.select(.init(latitude: 1.89, longitude: -157.37)) == .country("KI"))
    #expect(atlas.select(.init(latitude: -16.9601, longitude: 179.9746)) == .country("FJ"))
    #expect(atlas.select(.init(latitude: -16.7913, longitude: -179.8772)) == .country("FJ"))
}

@Test func doesNotGradeWaterOrSourceDisputesAndSupportsTinyCountryTaps() throws {
    let atlas = CountryAtlas.offline
    #expect(atlas.select(.init(latitude: 43.9, longitude: -87)) == .water)
    #expect(atlas.select(.init(latitude: 0, longitude: -115)) == .water)
    #expect(atlas.select(.init(latitude: 91, longitude: 0)) == .water)
    #expect(atlas.select(.init(latitude: 44.97, longitude: 34.10), markerTolerance: 4) == .ungraded)
    #expect(atlas.select(.init(latitude: 23.7, longitude: 121)) == .ungraded)
    let vatican = try #require(atlas.smallPlaces.first { $0.id == "VA" })
    let nearby = AtlasCoordinate(latitude: vatican.coordinate.latitude, longitude: vatican.coordinate.longitude + 0.015)
    #expect(atlas.select(nearby) == .country("IT"))
    #expect(atlas.select(nearby, markerTolerance: 0.03) == .country("VA"))
}

@Test func distanceFeedbackUsesTheActualTouchLocation() throws {
    let atlas = CountryAtlas.offline
    let usa = try #require(atlas.places.first { $0.id == "US" })
    let japan = try #require(atlas.places.first { $0.id == "JP" })
    let touch = AtlasCoordinate(latitude: 33.45, longitude: -112.07)
    var round = CapitalRound(places: [japan], answers: atlas.places)
    round.select(usa, at: touch)
    let expected = AtlasDistance(from: touch, to: japan.coordinate)
    guard case let .hint(attempt, distance) = round.feedback else {
        Issue.record("Expected a country hint")
        return
    }
    #expect(attempt.id == usa.id)
    #expect(attempt.coordinate == touch)
    #expect(distance == expected)
    round.select(japan, at: .init(latitude: 34.68, longitude: 135.50))
    #expect(round.feedback == .correct)
    #expect(round.streak == 0)
}

@Test func feedbackRouteFollowsGreatCircleAcrossTheAntimeridian() {
    let start = AtlasCoordinate(latitude: 45, longitude: 160)
    let end = AtlasCoordinate(latitude: 45, longitude: -160)
    let route = start.greatCircle(to: end)
    #expect(route.first == start)
    #expect(route.last == end)
    #expect(route.count == 33)
    let midpoint = route[route.count / 2]
    #expect(midpoint.latitude > 46)
    #expect(abs(midpoint.longitude) > 179.9)
    #expect(start.greatCircle(to: start) == [start, start])
}

@Test func onlyTheWorldAndEuropeCountryModesUseOfflinePolygonAnswers() {
    let world = AtlasPracticeScope.worldCountries
    let europe = AtlasPracticeScope.europeanCountries
    #expect(AtlasPracticeScope.allCases.filter(\.usesCountryBorders) == [europe, world])
    #expect(world.entries.count == 195)
    #expect(europe.entries.count == 44)
    #expect(europe.entries.allSatisfy { $0.continent == "Europe" })
    #expect(AtlasPracticeScope.europeanCapitals.entries == europe.entries)
    #expect(AtlasPracticeScope.worldCapitals.entries == world.entries)
    #expect(AtlasPracticeScope.flags.entries == world.entries)
    #expect(AtlasPracticeScope.chinaProvinces.entries.count == 34)
}
