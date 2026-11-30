import Foundation
import Testing
import EduAudio

@Test(arguments: [44_100.0, 48_000.0])
func yinAccuracyForSyntheticNotes(_ rate: Double) throws {
    for (frequency, midi) in [(65.41, 36), (164.8138, 52), (261.6256, 60), (440, 69), (1046.502, 84)] {
        let estimate = try #require(YINPitchDetector.estimate(samples: sine(frequency, rate: rate), sampleRate: rate))
        #expect(estimate.midiNote == midi)
        #expect(abs(1200 * log2(estimate.frequencyHz / frequency)) < 2)
        #expect(estimate.confidence > 0.95)
    }
}

@Test func yinFindsTheFundamentalUnderHarmonics() throws {
    let rate = 48_000.0
    let frequency = 220.0
    let signal = (0..<2048).map { index -> Float in
        let phase = Double(index) / rate * 2 * .pi * frequency
        return Float(0.35 * sin(phase) + 0.6 * sin(2 * phase) + 0.12 * cos(3 * phase))
    }
    let estimate = try #require(YINPitchDetector.estimate(samples: signal, sampleRate: rate))
    #expect(estimate.midiNote == 57)
    #expect(abs(estimate.centsOffset) < 2)
}

@Test func yinRejectsSilenceNoiseAndInvalidFrames() {
    let rate = 48_000.0
    #expect(YINPitchDetector.estimate(samples: .init(repeating: 0, count: 2048), sampleRate: rate) == nil)
    #expect(YINPitchDetector.estimate(samples: .init(repeating: 0.25, count: 2048), sampleRate: rate) == nil)
    #expect(YINPitchDetector.estimate(samples: sine(440, rate: rate, amplitude: 0.001), sampleRate: rate) == nil)
    #expect(YINPitchDetector.estimate(samples: sine(1600, rate: rate), sampleRate: rate) == nil)
    var state: UInt32 = 48271
    let noise = (0..<2048).map { _ in
        state = state &* 1_664_525 &+ 1_013_904_223
        return Float(Int32(bitPattern: state)) / Float(Int32.max)
    }
    #expect(YINPitchDetector.estimate(samples: noise, sampleRate: rate) == nil)
    #expect(YINPitchDetector.estimate(samples: [.nan, .infinity], sampleRate: rate) == nil)
    #expect(YINPitchDetector.estimate(samples: sine(440, rate: rate), sampleRate: .nan) == nil)
    #expect(YINPitchDetector.estimate(samples: sine(440, rate: rate), sampleRate: rate, minFrequency: 0) == nil)
}

private func sine(_ frequency: Double, rate: Double, amplitude: Double = 0.6) -> [Float] {
    (0..<2048).map { Float(amplitude * sin(Double($0) * 2 * .pi * frequency / rate)) }
}
