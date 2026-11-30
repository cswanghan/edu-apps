/// Maps normalized atlas points into the visible square and back into the hit-test coordinate space.
public struct AnatomyCamera: Equatable, Sendable {
    public let scale: Double
    public let offset: AnatomyPoint

    public init(scale: Double = 1, offset: AnatomyPoint = .init(x: 0, y: 0)) {
        let clamped = scale.isFinite ? min(5, max(1, scale)) : 1
        let bound = (clamped - 1) / 2
        self.scale = clamped
        self.offset = AnatomyPoint(
            x: offset.x.isFinite ? min(bound, max(-bound, offset.x)) : 0,
            y: offset.y.isFinite ? min(bound, max(-bound, offset.y)) : 0
        )
    }

    public func project(_ point: AnatomyPoint) -> AnatomyPoint {
        AnatomyPoint(
            x: (point.x - 0.5) * scale + 0.5 + offset.x,
            y: (point.y - 0.5) * scale + 0.5 + offset.y
        )
    }

    public func unproject(_ point: AnatomyPoint) -> AnatomyPoint {
        AnatomyPoint(
            x: (point.x - 0.5 - offset.x) / scale + 0.5,
            y: (point.y - 0.5 - offset.y) / scale + 0.5
        )
    }
}
