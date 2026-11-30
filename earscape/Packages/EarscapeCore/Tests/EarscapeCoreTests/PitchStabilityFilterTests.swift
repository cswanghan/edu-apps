import EduAudio
import Foundation
import Testing
import EarscapeCore

@Test func pitchStabilityNeedsAContinuousTargetHold() {
    var filter = PitchStabilityFilter()
    let target = PitchNote(69)
    for _ in 0..<10 {
        #expect(filter.ingest(pitch(440), target: target, deltaTime: 0.05)?.isLocked == false)
    }
    #expect(filter.ingest(pitch(440), target: target, deltaTime: 0.05)?.isLocked == false)
    #expect(filter.ingest(pitch(440), target: target, deltaTime: 0.06)?.isLocked == true)
    #expect(filter.ingest(pitch(440), target: target, deltaTime: 0.7)?.lockProgress == 0)
    #expect(filter.ingest(pitch(440), target: PitchNote(68), deltaTime: 0.05)?.isTargetMatched == false)
}

@Test func pitchStabilityRejectsOctaveGlitchesAndLongDropouts() {
    var filter = PitchStabilityFilter()
    let target = PitchNote(69)
    for _ in 0..<5 { _ = filter.ingest(pitch(440), target: target, deltaTime: 0.1) }
    #expect(filter.ingest(pitch(880), target: target, deltaTime: 0.05)?.centsOffset == 0)
    let grace = filter.ingest(nil, target: target, deltaTime: 0.05)
    #expect(grace?.isTargetMatched == false)
    #expect(grace?.lockProgress ?? 0 > 0.5)
    #expect(filter.ingest(nil, target: target, deltaTime: 0.1) == nil)
    #expect(filter.ingest(pitch(880), target: target, deltaTime: 0.05)?.centsOffset == 1200)
}

private func pitch(_ frequency: Double) -> PitchEstimate {
    PitchEstimate(frequencyHz: frequency, midiNote: 69, centsOffset: 0, confidence: 0.95)
}
