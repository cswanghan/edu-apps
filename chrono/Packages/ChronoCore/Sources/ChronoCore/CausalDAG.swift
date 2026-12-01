import EduContent
import Foundation

public struct CausalEdge: Codable, Equatable, Identifiable, Sendable {
    public enum Relation: String, Codable, Sendable {
        case triggers, enables, accelerates, respondsTo
    }

    public let fromID: String
    public let toID: String
    public let sourceURL: URL
    public let explanation: ExhibitText
    public let relation: Relation?
    public var id: String { "\(fromID)–\(toID)" }

    public init(fromID: String, toID: String, sourceURL: URL, explanation: ExhibitText, relation: Relation? = nil) {
        self.fromID = fromID
        self.toID = toID
        self.sourceURL = sourceURL
        self.explanation = explanation
        self.relation = relation
    }
}

public struct CausalDAG: Sendable {
    public enum ValidationError: Error, Equatable, Sendable {
        case duplicateEvent(String)
        case invalidEdge(String)
        case cycle
    }

    public struct Connection: Equatable, Identifiable, Sendable {
        public let edge: CausalEdge
        public let event: HistoricalEvent
        public let depth: Int
        public var id: String { event.id }
    }

    private let events: [String: HistoricalEvent]
    private let forward: [String: [CausalEdge]]
    private let backward: [String: [CausalEdge]]

    public static let exhibit: CausalDAG? = {
        guard let edges = try? BundleContentLoader.load([CausalEdge].self, resource: "causal_edges_v1", bundle: .module)
        else { return nil }
        return try? CausalDAG(events: HistoricalExhibit.events, edges: edges)
    }()

    public init(events: [HistoricalEvent], edges: [CausalEdge]) throws {
        var eventByID: [String: HistoricalEvent] = [:]
        for event in events {
            guard eventByID.updateValue(event, forKey: event.id) == nil else {
                throw ValidationError.duplicateEvent(event.id)
            }
        }

        var ids: Set<String> = []
        for edge in edges {
            guard let from = eventByID[edge.fromID], let to = eventByID[edge.toID],
                  from.year <= to.year, from.id != to.id,
                  edge.sourceURL.scheme == "https", ids.insert(edge.id).inserted else {
                throw ValidationError.invalidEdge(edge.id)
            }
        }

        let forward = Dictionary(grouping: edges, by: \.fromID)
        let backward = Dictionary(grouping: edges, by: \.toID)
        var degree = eventByID.mapValues { backward[$0.id, default: []].count }
        var ready = events.filter { degree[$0.id] == 0 }.map(\.id)
        var removed = 0
        while let id = ready.popLast() {
            removed += 1
            for edge in forward[id, default: []] {
                degree[edge.toID, default: 0] -= 1
                if degree[edge.toID] == 0 { ready.append(edge.toID) }
            }
        }
        guard removed == events.count else { throw ValidationError.cycle }
        self.events = eventByID
        self.forward = forward
        self.backward = backward
    }

    public func subgraph(centeredAt id: String, maxHops: Int = 2) -> [Connection] {
        guard maxHops > 0, events[id] != nil else { return [] }

        func collect(_ adjacency: [String: [CausalEdge]], direction: Int) -> [Connection] {
            var queue = [(id, 0)]
            var visited: Set<String> = [id]
            var connections: [Connection] = []
            var cursor = 0
            while cursor < queue.count {
                let node = queue[cursor]
                cursor += 1
                guard node.1 < maxHops else { continue }
                for edge in adjacency[node.0, default: []] {
                    let next = direction > 0 ? edge.toID : edge.fromID
                    if let event = events[next], visited.insert(next).inserted {
                        let depth = node.1 + 1
                        queue.append((next, depth))
                        connections.append(.init(edge: edge, event: event, depth: depth * direction))
                    }
                }
            }
            return connections
        }

        return collect(backward, direction: -1) + collect(forward, direction: 1)
    }
}
