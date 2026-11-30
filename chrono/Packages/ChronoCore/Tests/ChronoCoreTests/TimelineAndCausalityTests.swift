import Foundation
import Testing
@testable import ChronoCore

@Test func bundledCausalGraphSupportsSourceLinksAndBoundedTraversal() throws {
    let graph = try #require(CausalDAG.exhibit)
    let bull = "Q1134342"
    let treaty = "Q180897"
    let voyage = "Q18280110"
    let connections = graph.subgraph(centeredAt: bull)
    #expect(connections.map(\.event.id) == [voyage, treaty])
    #expect(connections.map(\.depth) == [-1, 1])
    #expect(connections.allSatisfy { $0.edge.sourceURL.host() == "whc.unesco.org" || $0.edge.sourceURL.host() == "www.unesco.org" })
    #expect(graph.subgraph(centeredAt: voyage, maxHops: 1).map(\.event.id) == [bull])
    #expect(graph.subgraph(centeredAt: voyage, maxHops: 2).map(\.event.id) == [bull, treaty])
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
    #expect(try HistoricalExhibit.searchIndexed("Tordesill").map(\.id) == ["Q180897"])
    #expect(try HistoricalExhibit.searchIndexed("法国大革命").map(\.id) == ["Q6534"])
    #expect(try HistoricalExhibit.searchIndexed("田田田田").isEmpty)
    #expect(try HistoricalExhibit.searchIndexed("\"*) - :").isEmpty)
    #expect(HistoricalExhibit.events.count == 11)
}

@Test func quizEvaluatesOrderedEventsAndUsesTheVerifiedCause() throws {
    let questions = VoyageQuiz.questions
    #expect(questions.count == 3)
    let first = try #require(questions.first)
    #expect(first.evaluate(["Q80290", "Q160077", "Q18280110"]) == true)
    #expect(first.evaluate(["Q160077", "Q80290", "Q18280110"]) == false)
    #expect(first.evaluate(["Q80290", "Q80290", "Q18280110"]) == nil)
    #expect(first.evaluate(["Q80290"]) == nil)
    let second = try #require(questions.first { $0.id == "tordesillas" })
    #expect(second.evaluate(["Q1134342"]) == true)
    #expect(second.evaluate(["Q160077"]) == false)
    guard case let .cause(effect, edge) = second.kind else {
        Issue.record("Expected a question with a sourced cause")
        return
    }
    #expect(effect.id == edge.toID)
    #expect(second.correctIDs == [edge.fromID])
}

private func sample(_ id: String, year: Int, track: HistoricalTrack = .world) -> HistoricalEvent {
    let name = ExhibitText(id, id)
    return HistoricalEvent(
        id: id, year: year, track: track, title: name, place: name,
        longitude: 0, latitude: 0, context: name, event: name, consequence: name
    )
}
