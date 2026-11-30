import EduAudio
import Foundation

public struct SmoothedPitchFrame: Equatable, Sendable {
    public let frequencyHz: Double
    public let centsOffset: Double
    public let isTargetMatched: Bool
    public let lockProgress: Double
    public var isLocked: Bool { lockProgress >= 1 }
}

/// Tracks a continuous in-tune hold. Distances are relative to the exercise's target octave.
public struct PitchStabilityFilter: Sendable {
    public static let toleranceCents = 22.0
    public static let requiredHoldSeconds = 0.60

    private var frequencies: [Double] = []
    private var heldSeconds = 0.0
    private var missingSeconds = 0.0
    private var lastFrame: SmoothedPitchFrame?
    private var lastTarget: PitchNote?

    public init() {}

    public mutating func ingest(
        _ estimate: PitchEstimate?,
        target: PitchNote,
        deltaTime: Double
    ) -> SmoothedPitchFrame? {
        // Long callback gaps cannot count toward a continuous hold.
        if lastTarget != target || !deltaTime.isFinite || deltaTime < 0 || deltaTime > 0.12 {
            self = .init()
            lastTarget = target
        }
        let duration = (0...0.12).contains(deltaTime) ? deltaTime : 0
        guard let estimate, estimate.confidence >= 0.82,
              estimate.frequencyHz.isFinite, estimate.frequencyHz > 0
        else {
            missingSeconds += duration
            guard missingSeconds <= 0.12, let lastFrame else {
                frequencies.removeAll(keepingCapacity: true)
                heldSeconds = 0
                self.lastFrame = nil
                return nil
            }
            heldSeconds = max(0, heldSeconds - duration * 0.5)
            let faded = SmoothedPitchFrame(
                frequencyHz: lastFrame.frequencyHz,
                centsOffset: lastFrame.centsOffset,
                isTargetMatched: false,
                lockProgress: heldSeconds / Self.requiredHoldSeconds
            )
            self.lastFrame = faded
            return faded
        }

        missingSeconds = 0
        frequencies.append(estimate.frequencyHz)
        if frequencies.count > 5 { frequencies.removeFirst() }
        let median = frequencies.sorted()[frequencies.count / 2]
        let cents = 1200 * log2(median / target.frequency())
        let matched = abs(cents) <= Self.toleranceCents
        heldSeconds = matched ? min(Self.requiredHoldSeconds, heldSeconds + duration) : 0
        let frame = SmoothedPitchFrame(
            frequencyHz: median,
            centsOffset: cents,
            isTargetMatched: matched,
            lockProgress: heldSeconds / Self.requiredHoldSeconds
        )
        lastFrame = frame
        return frame
    }
}
