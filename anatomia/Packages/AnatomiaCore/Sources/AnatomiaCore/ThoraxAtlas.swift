import Foundation

public enum ThoraxLayer: Int, CaseIterable, Sendable {
    case bone, vessels, organs

    public func opacity(at depth: Double) -> Double {
        max(0, min(1, 1 + Double(rawValue) - depth))
    }
}

public struct AnatomyPoint: Equatable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct AnatomyContour: Sendable {
    public let points: [AnatomyPoint]
    public let isClosed: Bool

    public init(points: [AnatomyPoint], isClosed: Bool) {
        self.points = points
        self.isClosed = isClosed
    }

    public func contains(_ point: AnatomyPoint, tolerance: Double = 0.018) -> Bool {
        if isClosed {
            guard points.count >= 3 else { return false }
            var isInside = false
            var previous = points[points.count - 1]
            for next in points {
                if (next.y > point.y) != (previous.y > point.y),
                   point.x < (previous.x - next.x) * (point.y - next.y) / (previous.y - next.y) + next.x {
                    isInside.toggle()
                }
                previous = next
            }
            return isInside
        }

        return zip(points, points.dropFirst()).contains { start, end in
            let dx = end.x - start.x
            let dy = end.y - start.y
            let lengthSquared = dx * dx + dy * dy
            let progress = lengthSquared == 0 ? 0 : max(0, min(1, (
                (point.x - start.x) * dx + (point.y - start.y) * dy
            ) / lengthSquared))
            return hypot(point.x - start.x - progress * dx, point.y - start.y - progress * dy) <= tolerance
        }
    }
}

public struct ThoraxStructure: Identifiable, Sendable {
    public let id: Int
    public let english: String
    public let chinese: String
    public let latin: String
    public let layer: ThoraxLayer
    public let englishDescription: String
    public let chineseDescription: String
    public let contours: [AnatomyContour]
}

public enum ThoraxProjection: String, CaseIterable, Identifiable, Sendable {
    case anterior, posterior, rightLateral

    public var id: Self { self }
}

public protocol AnatomyViewportProvider: Sendable {
    associatedtype Structure: Identifiable & Sendable
    var projection: ThoraxProjection { get }
    var structures: [Structure] { get }
}

public struct ThoraxAtlas: AnatomyViewportProvider {
    public let projection: ThoraxProjection
    public let structures: [ThoraxStructure]

    public static let anterior = Self(projection: .anterior, structures: anteriorStructures)
    public static let posterior = Self(projection: .posterior, structures: posteriorStructures)
    public static let rightLateral = Self(projection: .rightLateral, structures: lateralStructures)

    public static func view(_ projection: ThoraxProjection) -> Self {
        switch projection {
        case .anterior: anterior
        case .posterior: posterior
        case .rightLateral: rightLateral
        }
    }

    public static func containing(_ id: Int, preferring projection: ThoraxProjection) -> Self? {
        let preferred = view(projection)
        if preferred.structures.contains(where: { $0.id == id }) { return preferred }
        return [anterior, posterior, rightLateral].first { diagram in diagram.structures.contains { $0.id == id } }
    }

    private static let anteriorStructures: [ThoraxStructure] = [
        .init(
            id: 1129, english: "Sternum", chinese: "胸骨", latin: "Sternum", layer: .bone,
            englishDescription: "The sternum is a flat bone at the front of the thorax. Its parts are the manubrium, body, and xiphoid process.",
            chineseDescription: "胸骨位于胸廓前方，由胸骨柄、胸骨体和剑突组成。",
            contours: [outline([
                point(161, 117), point(189, 117), point(185, 158), point(187, 276),
                point(175, 301), point(163, 276), point(165, 158)
            ])]
        ),
        .init(
            id: 1106, english: "True ribs", chinese: "真肋", latin: "Costae verae", layer: .bone,
            englishDescription: "The first seven pairs of ribs connect to the sternum through their own costal cartilages.",
            chineseDescription: "第 1 至第 7 对肋各经自己的肋软骨连于胸骨。",
            contours: ribs()
        ),
        .init(
            id: 4176, english: "Ascending aorta", chinese: "升主动脉", latin: "Aorta ascendens", layer: .vessels,
            englishDescription: "The ascending aorta begins at the left ventricle and continues as the aortic arch.",
            chineseDescription: "升主动脉自左心室发出，向上续于主动脉弓。",
            contours: [outline(
                curve(point(171, 245), point(168, 213), point(168, 193), point(174, 170))
                + curve(point(174, 170), point(182, 164), point(192, 169), point(192, 177))
                + curve(point(192, 177), point(188, 209), point(192, 229), point(192, 245))
                + curve(point(192, 245), point(187, 250), point(177, 250), point(171, 245))
            )]
        ),
        .init(
            id: 3213, english: "Trachea", chinese: "气管", latin: "Trachea", layer: .organs,
            englishDescription: "The trachea continues from the larynx and divides into the right and left main bronchi.",
            chineseDescription: "气管上接喉，下分为左、右主支气管。",
            contours: trachea(x: 174, top: 83, bottom: 178)
        ),
        .init(
            id: 3283, english: "Right lung", chinese: "右肺", latin: "Pulmo dexter", layer: .organs,
            englishDescription: "The right lung has superior, middle, and inferior lobes. It appears on the left when viewed from the front.",
            chineseDescription: "右肺分为上叶、中叶和下叶。前位图中，右肺位于观察者左侧。",
            contours: [outline(
                curve(point(152, 115), point(108, 120), point(67, 164), point(59, 245))
                + curve(point(59, 245), point(48, 317), point(68, 371), point(112, 376))
                + curve(point(112, 376), point(141, 377), point(155, 356), point(158, 324))
                + curve(point(158, 324), point(162, 276), point(155, 184), point(152, 115))
            )]
        ),
        .init(
            id: 3299, english: "Left lung", chinese: "左肺", latin: "Pulmo sinister", layer: .organs,
            englishDescription: "The left lung has superior and inferior lobes. Its anterior border has a cardiac notch.",
            chineseDescription: "左肺分为上叶和下叶，其前缘可见心切迹。",
            contours: [outline(
                curve(point(200, 115), point(244, 123), point(279, 174), point(289, 248))
                + curve(point(289, 248), point(299, 318), point(281, 368), point(246, 376))
                + curve(point(246, 376), point(221, 381), point(205, 358), point(210, 329))
                + curve(point(210, 329), point(220, 307), point(238, 282), point(225, 256))
                + curve(point(225, 256), point(208, 219), point(198, 160), point(200, 115))
            )]
        )
    ]

    private static let posteriorStructures: [ThoraxStructure] = [
        vertebrae(centerX: 175, top: 103, spacing: 21),
        withContours(1106, contours: posteriorRibs()),
        withContours(3213, contours: trachea(x: 175, top: 83, bottom: 178)),
        withContours(3299, contours: [posteriorLung(mirrored: false)]),
        withContours(3283, contours: [posteriorLung(mirrored: true)])
    ].compactMap { $0 }

    private static let lateralStructures: [ThoraxStructure] = [
        vertebrae(centerX: 262, top: 103, spacing: 21),
        withContours(1129, contours: [
            outline([point(83, 120), point(94, 124), point(91, 192), point(85, 253),
                     point(95, 290), point(85, 296), point(75, 253), point(80, 186)])
        ]),
        withContours(3213, contours: trachea(x: 165, top: 83, bottom: 178)),
        withContours(3283, contours: [outline(
            curve(point(165, 114), point(110, 128), point(90, 202), point(101, 314))
            + curve(point(101, 314), point(117, 345), point(224, 362), point(246, 337))
            + curve(point(246, 337), point(251, 273), point(240, 155), point(165, 114))
        )])
    ].compactMap { $0 }

    private static func withContours(_ id: Int, contours: [AnatomyContour]) -> ThoraxStructure? {
        guard let term = anteriorStructures.first(where: { $0.id == id }) else { return nil }
        return ThoraxStructure(
            id: id, english: term.english, chinese: term.chinese, latin: term.latin, layer: term.layer,
            englishDescription: term.englishDescription, chineseDescription: term.chineseDescription,
            contours: contours
        )
    }

    public func search(_ query: String) -> [ThoraxStructure] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return structures }
        return structures.filter { structure in
            [structure.chinese, structure.english, structure.latin, "TA2-\(structure.id)"]
                .contains { $0.localizedStandardContains(term) }
        }
    }

    public func renderingOpacity(
        for structure: ThoraxStructure,
        depth: Double,
        selectedID: Int,
        xray: Bool,
        isolate: Bool
    ) -> Double {
        if isolate {
            return structure.id == selectedID ? 1 : xray ? 0.08 : 0
        }
        let opacity = structure.layer.opacity(at: depth)
        return xray && structure.id != selectedID ? min(opacity, 0.18) : opacity
    }

    public func hit(at point: AnatomyPoint, depth: Double, selectedID: Int, isolate: Bool) -> ThoraxStructure? {
        structures.first { structure in
            let canSelect = isolate ? structure.id == selectedID : structure.layer.opacity(at: depth) >= 0.25
            return canSelect && structure.contours.contains { $0.contains(point) }
        }
    }
}

private func point(_ x: Double, _ y: Double) -> AnatomyPoint {
    .init(x: x / 350, y: (y - 70) / 350)
}

private func outline(_ vertices: [AnatomyPoint]) -> AnatomyContour {
    AnatomyContour(points: vertices, isClosed: true)
}

private func curve(_ start: AnatomyPoint, _ control1: AnatomyPoint, _ control2: AnatomyPoint, _ end: AnatomyPoint) -> [AnatomyPoint] {
    (0...12).map { index in
        let t = Double(index) / 12
        let s = 1 - t
        let a = s * s * s
        let b = 3 * s * s * t
        let c = 3 * s * t * t
        let d = t * t * t
        return AnatomyPoint(
            x: a * start.x + b * control1.x + c * control2.x + d * end.x,
            y: a * start.y + b * control1.y + c * control2.y + d * end.y
        )
    }
}

private func ribs() -> [AnatomyContour] {
    let ends: [(start: Double, outer: Double, outerY: Double, end: Double)] = [
        (118, 84, 150, 148), (144, 66, 188, 184), (174, 56, 228, 220),
        (206, 52, 268, 256), (240, 58, 308, 288), (276, 68, 346, 314),
        (314, 86, 382, 334)
    ]
    return ends.flatMap { rib in
        let turn = point(rib.outer, rib.outerY)
        let left = curve(
            point(162, rib.start), point(124, rib.start - 8), point(rib.outer + 10, rib.outerY - 31), turn
        ) + curve(turn, point(rib.outer + 23, rib.outerY - 9), point(127, rib.end - 3), point(162, rib.end))
        let right = left.map { AnatomyPoint(x: 1 - $0.x, y: $0.y) }
        return [AnatomyContour(points: left, isClosed: false), AnatomyContour(points: right, isClosed: false)]
    }
}

private func vertebrae(centerX: Double, top: Double, spacing: Double) -> ThoraxStructure {
    let contours = (0..<12).map { index in
        let y = top + Double(index) * spacing
        return outline([
            point(centerX - 10, y), point(centerX + 10, y), point(centerX + 12, y + 9),
            point(centerX + 3, y + 13), point(centerX, y + 19),
            point(centerX - 3, y + 13), point(centerX - 12, y + 9)
        ])
    }
    return ThoraxStructure(
        id: 1058, english: "Thoracic vertebrae", chinese: "胸椎", latin: "Vertebrae thoracicae", layer: .bone,
        englishDescription: "The twelve thoracic vertebrae lie between the cervical and lumbar spine. They articulate with ribs.",
        chineseDescription: "胸椎共 12 块，位于颈椎与腰椎之间，并与肋相接。",
        contours: contours
    )
}

private func trachea(x: Double, top: Double, bottom: Double) -> [AnatomyContour] {
    let border = outline([point(x - 8, top), point(x + 8, top), point(x + 7, bottom),
                          point(x - 7, bottom)])
    let rings = stride(from: top + 10, to: bottom - 4, by: 10).map {
        AnatomyContour(points: [point(x - 7, $0), point(x + 7, $0)], isClosed: false)
    }
    return [border] + rings
}

private func posteriorLung(mirrored: Bool) -> AnatomyContour {
    let contour =
        curve(point(141, 116), point(95, 123), point(58, 198), point(54, 268))
        + curve(point(54, 268), point(48, 331), point(72, 372), point(120, 376))
        + curve(point(120, 376), point(148, 377), point(156, 344), point(155, 316))
        + curve(point(155, 316), point(164, 251), point(161, 160), point(141, 116))
    return outline(mirrored ? contour.map { AnatomyPoint(x: 1 - $0.x, y: $0.y) } : contour)
}

private func posteriorRibs() -> [AnatomyContour] {
    (0..<7).flatMap { index in
        let level = Double(index)
        let root = 111 + level * 26
        let edge = 85 - min(level, 4) * 8
        let left = curve(
            point(162, root), point(133, root + 9), point(edge, root + 20), point(edge - 4, root + 44)
        )
        let right = left.map { AnatomyPoint(x: 1 - $0.x, y: $0.y) }
        return [AnatomyContour(points: left, isClosed: false), AnatomyContour(points: right, isClosed: false)]
    }
}
