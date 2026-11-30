import PhonixCore
import Testing

@Test func waveformTrimsSilenceAndIsIndependentOfRecordingGain() {
    let quiet: [Float] = [0, 0.1, -0.2, 0.4, -0.6, 0]
    let loud: [Float] = [0, 0, 0, 0.15, -0.3, 0.6, -0.9, 0]
    let lowBars = WaveformEnvelope.levels(for: quiet, count: 4)
    let highBars = WaveformEnvelope.levels(for: loud, count: 4)
    #expect(lowBars.count == 4)
    #expect(zip(lowBars, highBars).allSatisfy { abs($0 - $1) < 0.0001 })
    #expect(lowBars.first ?? 0 < lowBars.last ?? 0)
    #expect(WaveformEnvelope.levels(for: [0, 0.00003, .nan, 0]).isEmpty)
    #expect(WaveformEnvelope.levels(for: [0.1]).count == 48)
}
