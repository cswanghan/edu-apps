import Testing
@testable import ChronoCore

@Test func exhibitHasStableChronologyAndSources() {
    let events = HistoricalExhibit.events
    #expect(events.map(\.year) == events.map(\.year).sorted())
    #expect(Set(events.map(\.id)).count == events.count)
    #expect(events.allSatisfy { $0.source?.host() == "www.wikidata.org" })
    for track in HistoricalTrack.allCases {
        #expect(events.contains { $0.track == track })
    }
}

@Test func bilingualSearchFindsStructuredFields() {
    #expect(HistoricalExhibit.search("  ").count == HistoricalExhibit.events.count)
    #expect(HistoricalExhibit.search("塞维利亚").map(\.year) == [1519])
    #expect(HistoricalExhibit.search("MAGELLAN").map(\.year) == [1519])
    #expect(HistoricalExhibit.search("Q160077").map(\.year) == [1453])
    #expect(HistoricalExhibit.search("1420").map(\.id) == ["Q80290"])
    #expect(HistoricalExhibit.search("1700").isEmpty)
}

@Test func mapProjectionAndSelectionResolveSourceCoordinates() throws {
    #expect(ExhibitPoint(longitude: -180, latitude: 70) == .init(x: 0, y: 0))
    #expect(ExhibitPoint(longitude: 180, latitude: -60) == .init(x: 1, y: 1))
    let event = try #require(HistoricalExhibit.events.first)
    #expect(HistoricalExhibit.nearbyEvents(at: event.point, maxDistance: 0.04).first == event)
    #expect(HistoricalExhibit.nearbyEvents(at: .init(x: 0, y: 0), maxDistance: 0.04).isEmpty)
    let palos = try #require(HistoricalExhibit.search("Palos").first)
    #expect(HistoricalExhibit.nearbyEvents(at: palos.point, maxDistance: 0.01).map(\.year) == [1492, 1519])
}
