import Testing
@testable import ChronoCore

@Test func exhibitHasStableChronologyAndSources() {
    let events = HistoricalExhibit.events
    #expect(events.count == 300)
    #expect(events.allSatisfy { !$0.references.isEmpty && $0.references.allSatisfy { $0.url.scheme == "https" } })
    #expect(events.map(\.year) == events.map(\.year).sorted())
    #expect(Set(events.map(\.id)).count == events.count)
    #expect(events.allSatisfy { $0.source?.host() == "www.wikidata.org" })
    for track in HistoricalTrack.allCases {
        #expect(events.contains { $0.track == track })
    }
}

@Test func bilingualSearchFindsStructuredFields() {
    #expect(HistoricalExhibit.search("  ").count == HistoricalExhibit.events.count)
    #expect(HistoricalExhibit.search("塞维利亚").contains { $0.id == "Q1225170" })
    #expect(HistoricalExhibit.search("MAGELLAN").contains { $0.id == "Q1225170" })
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
    #expect(Set(HistoricalExhibit.nearbyEvents(at: palos.point, maxDistance: 0.01).map(\.year)).isSuperset(of: [1492, 1519]))
}

@Test func datedHistoricalOutlinesHaveValidSourceAndHonestTemporalHitTesting() throws {
    let outlines = HistoricalTerritories.snapshots
    #expect(outlines.count == 24)
    #expect(Set(outlines.map(\.id)).count == 24)
    #expect(outlines.allSatisfy { $0.years.contains($0.referenceYear) && !$0.feature.polygons.isEmpty })
    #expect(HistoricalTerritories.sourceURL?.host() == "recordatlas.org")
    let ming = try #require(outlines.first { $0.wikidataID == "Q9903" })
    let beijing = ExhibitPoint(longitude: 116.39, latitude: 39.90)
    #expect(HistoricalTerritories.hit(at: beijing, year: 1453).contains(ming))
    #expect(!HistoricalTerritories.hit(at: beijing, year: 700).contains(ming))
    #expect(HistoricalTerritories.active(at: -221).isEmpty)
}
