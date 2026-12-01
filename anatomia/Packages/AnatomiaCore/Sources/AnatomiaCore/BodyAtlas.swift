import Foundation

public enum AnatomySystem: String, Codable, CaseIterable, Identifiable, Sendable {
    case skeletal, muscular, circulatory, nervous, respiratory, digestive, urinary, endocrine

    public var id: Self { self }

    public var layer: AnatomyDepthLayer {
        switch self {
        case .skeletal: .skeletal
        case .muscular: .muscular
        case .circulatory, .nervous: .neurovascular
        case .respiratory, .digestive, .urinary, .endocrine: .visceral
        }
    }
}

public enum AnatomyDepthLayer: Int, CaseIterable, Sendable {
    case integumentary, muscular, neurovascular, skeletal, visceral

    public func opacity(at depth: Double) -> Double {
        max(0, min(1, 1 + Double(rawValue) - depth))
    }
}

public struct AnatomyBounds: Codable, Equatable, Sendable {
    public let minX: Double
    public let minY: Double
    public let width: Double
    public let height: Double

    public var center: AnatomyPoint { .init(x: minX + width / 2, y: minY + height / 2) }

    public func contains(_ point: AnatomyPoint) -> Bool {
        (minX...minX + width).contains(point.x) && (minY...minY + height).contains(point.y)
    }

    public func union(_ other: Self) -> Self {
        let x = min(minX, other.minX)
        let y = min(minY, other.minY)
        return .init(minX: x, minY: y, width: max(minX + width, other.minX + other.width) - x,
                     height: max(minY + height, other.minY + other.height) - y)
    }

    public func fitted(to aspectRatio: Double, padding: Double) -> Self {
        let expandedWidth = max(width + padding * 2, (height + padding * 2) * aspectRatio)
        let expandedHeight = expandedWidth / aspectRatio
        return .init(minX: center.x - expandedWidth / 2, minY: center.y - expandedHeight / 2,
                     width: expandedWidth, height: expandedHeight)
    }

    public func project(_ point: AnatomyPoint) -> AnatomyPoint {
        .init(x: (point.x - minX) / width, y: (point.y - minY) / height)
    }

    public func unproject(_ normalized: AnatomyPoint) -> AnatomyPoint {
        .init(x: minX + width * normalized.x, y: minY + height * normalized.y)
    }
}

public struct BodyAtlasStructure: Codable, Equatable, Identifiable, Sendable {
    public let id: Int
    public let system: AnatomySystem
    public let english: String
    public let chinese: String?
    public let latin: String
    public let ta2: Int
    public let sourceName: String
    public let termRelation: String
    public let wiki: String?
    public let components: [String]

    // The original illustrated thorax stores its TA2 identifiers as positive values.
    public var studyID: Int { -id }

    public func displayName(chinese preferChinese: Bool) -> String {
        preferChinese ? chinese ?? english : english
    }
}

public struct BodyAtlasShape: Decodable, Sendable {
    public let bounds: AnatomyBounds
    public let depth: Double
    public let anchor: AnatomyPoint
    public let contours: [AnatomyContour]

    private enum CodingKeys: String, CodingKey { case bounds, depth, anchor, rings }

    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        bounds = try fields.decode(AnatomyBounds.self, forKey: .bounds)
        depth = try fields.decode(Double.self, forKey: .depth)
        let position = try fields.decode([Double].self, forKey: .anchor)
        let rings = try fields.decode([[[Double]]].self, forKey: .rings)
        guard position.count == 2, bounds.width > 0, bounds.height > 0, !rings.isEmpty,
              rings.allSatisfy({ $0.count >= 3 && $0.allSatisfy { $0.count == 2 } }) else {
            throw DecodingError.dataCorruptedError(forKey: .rings, in: fields, debugDescription: "Invalid outline")
        }
        anchor = .init(x: position[0], y: position[1])
        contours = rings.map { ring in
            AnatomyContour(points: ring.map { .init(x: $0[0], y: $0[1]) }, isClosed: true)
        }
    }

    public func contains(_ point: AnatomyPoint) -> Bool {
        guard bounds.contains(point) else { return false }
        return contours.reduce(false) { inside, contour in
            contour.contains(point) ? !inside : inside
        }
    }
}

public struct BodyAtlasViewport: AnatomyViewportProvider {
    public struct Item: Identifiable, Sendable {
        public let structure: BodyAtlasStructure
        public let shape: BodyAtlasShape
        public var id: Int { structure.id }
    }

    public let projection: ThoraxProjection
    public let structures: [Item]
    public let skin: BodyAtlasShape

    public func visible(
        depth: Double, selected: Int?, isolated: Bool, matching filter: Set<Int>? = nil
    ) -> [Item] {
        structures.filter { item in
            guard filter?.contains(item.id) != false else { return false }
            if isolated { return item.id == selected }
            return item.structure.system.layer.opacity(at: depth) >= 0.20
        }
    }

    public func hit(
        at point: AnatomyPoint, depth: Double, selected: Int?,
        isolated: Bool, matching filter: Set<Int>? = nil
    ) -> Item? {
        visible(depth: depth, selected: selected, isolated: isolated, matching: filter)
            .reversed()
            .first { $0.shape.contains(point) }
    }

    public func quizChoices(for id: Int, limit: Int = 4) -> [Int] {
        guard let target = structures.first(where: { $0.id == id }) else { return [] }
        let candidates = structures
            .filter { $0.id != id && !$0.shape.contains(target.shape.anchor) }
            .map { other in
                (other.id, hypot(target.shape.anchor.x - other.shape.anchor.x,
                                 target.shape.anchor.y - other.shape.anchor.y))
            }
            .sorted { ($0.1, $0.0) < ($1.1, $1.0) }
        return [id] + candidates.prefix(max(0, limit - 1)).map(\.0)
    }
}

public struct BodyAtlas: Sendable {
    private struct Resource: Decodable {
        let structures: [BodyAtlasStructure]
        let outlines: [String: [String: BodyAtlasShape]]
        let skin: [String: BodyAtlasShape]
    }

    public static let bundled: BodyAtlas? = {
        guard let url = Bundle.module.url(forResource: "body_atlas", withExtension: "json"),
              let data = try? Data(contentsOf: url, options: .mappedIfSafe),
              let resource = try? JSONDecoder().decode(Resource.self, from: data) else { return nil }
        return BodyAtlas(resource)
    }()

    public let structures: [BodyAtlasStructure]
    private let byID: [Int: BodyAtlasStructure]
    private let outlines: [String: [String: BodyAtlasShape]]
    private let skin: [String: BodyAtlasShape]

    private init?(_ resource: Resource) {
        let ids = Set(resource.structures.map(\.id))
        guard ids.count == resource.structures.count, !ids.isEmpty,
              Set(resource.structures.map(\.system)) == Set(AnatomySystem.allCases),
              ThoraxProjection.allCases.allSatisfy({ direction in
                  Set(resource.outlines[direction.rawValue]?.keys.map { Int($0) ?? -1 } ?? []) == ids
                      && resource.skin[direction.rawValue] != nil
              }) else { return nil }
        structures = resource.structures
        byID = Dictionary(uniqueKeysWithValues: structures.map { ($0.id, $0) })
        outlines = resource.outlines
        skin = resource.skin
    }

    public func structure(_ id: Int) -> BodyAtlasStructure? { byID[id] }

    public func search(_ query: String, in system: AnatomySystem? = nil) -> [BodyAtlasStructure] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let indexValue = needle.uppercased().replacingOccurrences(of: "-", with: "").replacingOccurrences(of: " ", with: "")
        return structures.filter { structure in
            guard system == nil || system == structure.system else { return false }
            return needle.isEmpty
                || "FMA\(structure.id)" == indexValue || "TA2\(structure.ta2)" == indexValue
                || String(structure.id) == indexValue || String(structure.ta2) == indexValue
                || [structure.chinese, structure.english, structure.latin, structure.sourceName]
                    .compactMap { $0 }.contains { $0.localizedStandardContains(needle) }
        }
    }

    public func viewport(projection: ThoraxProjection, systems: Set<AnatomySystem>) -> BodyAtlasViewport? {
        guard let background = skin[projection.rawValue], let silhouettes = outlines[projection.rawValue] else { return nil }
        let items = structures.compactMap { structure -> BodyAtlasViewport.Item? in
            guard systems.contains(structure.system), let shape = silhouettes[String(structure.id)] else { return nil }
            return .init(structure: structure, shape: shape)
        }
        return BodyAtlasViewport(
            projection: projection, structures: items.sorted { ($0.shape.depth, $0.id) < ($1.shape.depth, $1.id) },
            skin: background
        )
    }
}
