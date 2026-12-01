import Foundation
import Testing
@testable import ChronoCore

@Test func bundledCausalGraphSupportsSourceLinksAndBoundedTraversal() throws {
    let graph = try #require(CausalDAG.exhibit)
    let bull = "Q1134342"
    let treaty = "Q180897"
    let voyage = "Q18280110"
    let connections = graph.subgraph(centeredAt: bull)
    #expect(connections.contains { $0.event.id == voyage && $0.depth == -1 })
    #expect(connections.contains { $0.event.id == treaty && $0.depth == 1 })
    #expect(connections.allSatisfy { $0.edge.sourceURL.scheme == "https" })
    #expect(graph.subgraph(centeredAt: voyage, maxHops: 1).contains { $0.event.id == bull && $0.depth == 1 })
    #expect(!graph.subgraph(centeredAt: voyage, maxHops: 1).contains { $0.event.id == treaty })
    #expect(graph.subgraph(centeredAt: voyage, maxHops: 2).contains { $0.event.id == treaty && $0.depth == 2 })
    let outgoing = HistoricalExhibit.events.flatMap { graph.subgraph(centeredAt: $0.id, maxHops: 1) }
    #expect(outgoing.count { $0.depth == 1 } == 100)
    #expect(graph.subgraph(centeredAt: voyage, maxHops: 0).isEmpty)
    #expect(graph.subgraph(centeredAt: "missing").isEmpty)
}

@Test func causalGraphRejectsMissingEventsBackdatingAndCycles() throws {
    let first = sample("a", year: 100)
    let second = sample("b", year: 100)
    let third = sample("c", year: 101)
    let source = try #require(URL(string: "https://example.org/history"))
    func edge(_ from: String, _ to: String) -> CausalEdge {
        CausalEdge(fromID: from, toID: to, sourceURL: source, explanation: .init("Source", "来源"))
    }
    #expect(throws: CausalDAG.ValidationError.cycle) {
        try CausalDAG(events: [first, second], edges: [edge("a", "b"), edge("b", "a")])
    }
    #expect(throws: CausalDAG.ValidationError.invalidEdge("c–a")) {
        try CausalDAG(events: [first, third], edges: [edge("c", "a")])
    }
    #expect(throws: CausalDAG.ValidationError.invalidEdge("a–b")) {
        try CausalDAG(events: [first], edges: [edge("a", "b")])
    }
    #expect(throws: CausalDAG.ValidationError.invalidEdge("a–b")) {
        try CausalDAG(events: [first, second], edges: [edge("a", "b"), edge("a", "b")])
    }
    #expect(throws: CausalDAG.ValidationError.duplicateEvent("a")) {
        try CausalDAG(events: [first, first], edges: [])
    }
}

@Test func timelineFindsInclusiveRangesAndSeparatesOverlappingCards() {
    let ancient = sample("ancient", year: -221, track: .china)
    let first = sample("a", year: 1492)
    let close = sample("b", year: 1493)
    let later = sample("c", year: 1502)
    let engine = TimelineEngine(events: [close, later, first, ancient])
    #expect(engine.years == -221...1502)
    #expect(engine.events(in: 1492...1493).map(\.id) == ["a", "b"])
    #expect(engine.events(in: 1494...1501).isEmpty)
    #expect(engine.events(in: -221 ... -221).map(\.id) == ["ancient"])
    let visible = engine.positions(in: 1490...1510, track: .world, scale: .decade, cardWidth: 100, gap: 12, maxLanes: 2)
    let compact = engine.positions(in: 1490...1510, track: .world, scale: .decade, cardWidth: 100, gap: 12, maxLanes: 1)
    #expect(visible.map(\.lane) == [0, 1, 0])
    #expect(visible.map(\.x) == [30_834, 30_852, 31_014])
    #expect(compact.map(\.id) == ["a", "c"])
    #expect(TimelineEngine(events: []).years == nil)
}

@Test func indexedSearchTreatsInputAsTermsAndMatchesBothLanguagePrefixes() throws {
    #expect(try HistoricalExhibit.searchIndexed("Tordesill").contains { $0.id == "Q180897" })
    #expect(try HistoricalExhibit.searchIndexed("法国大革命").contains { $0.id == "Q6534" })
    #expect(try HistoricalExhibit.searchIndexed("田田田田").isEmpty)
    #expect(try HistoricalExhibit.searchIndexed("\"*) - :").isEmpty)
    let bce = try HistoricalExhibit.searchIndexed("-221")
    #expect(bce.allSatisfy { $0.year == -221 })
    #expect(!bce.isEmpty)
}

@Test func allEraQuizzesUseSourcedEventsAndEvaluateAnswers() throws {
    let eras = HistoricalEra.catalog
    #expect(eras.count == 12)
    #expect(eras.filter(\.isFreeTier).count == 2)
    #expect(zip(eras, eras.dropFirst()).allSatisfy { $0.endYear + 1 == $1.startYear })
    let all = eras.flatMap(EraQuiz.questions(in:))
    #expect(all.count == 36)
    #expect(Set(all.map(\.id)).count == 36)
    for era in eras {
        let questions = EraQuiz.questions(in: era)
        #expect(Set(questions.map(\.kind)) == [.alignment, .cause, .order])
        for question in questions {
            #expect(!question.sources.isEmpty)
            #expect(question.choices.allSatisfy { era.years.contains($0.year) })
            #expect(question.evaluate(question.correctIDs) == true)
            #expect(question.evaluate([]) == nil)
        }
    }
    let voyage = try #require(eras.first { $0.id == "oceanic-voyages" })
    let questions = EraQuiz.questions(in: voyage)
    let order = try #require(questions.first { $0.kind == .order })
    #expect(order.evaluate(["Q80290", "Q160077", "Q18280110"]) == true)
    #expect(order.evaluate(["Q160077", "Q80290", "Q18280110"]) == false)
    #expect(order.evaluate(["Q80290", "Q80290", "Q18280110"]) == nil)
    let cause = try #require(questions.first { $0.kind == .cause })
    #expect(cause.evaluate(["Q1134342"]) == true)
    #expect(cause.evaluate(["Q160077"]) == false)
}

private func sample(_ id: String, year: Int, track: HistoricalTrack = .world) -> HistoricalEvent {
    let name = ExhibitText(id, id)
    return HistoricalEvent(
        id: id, year: year, track: track, title: name, place: name,
        longitude: 0, latitude: 0, context: name, event: name, consequence: name
    )
}
