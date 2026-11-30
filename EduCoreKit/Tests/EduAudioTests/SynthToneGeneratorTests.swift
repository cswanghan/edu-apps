import Foundation
import Testing
import EduAudio

struct SynthToneGeneratorTests {
    @Test func createsBoundedPolyphonicWaveformWithARelease() throws {
        let sampleRate = 8_000.0
        let samples = SynthToneGenerator.samples(frequencies: [220, 330], duration: 0.25, sampleRate: sampleRate)
        #expect(samples.count == 2_000)
        #expect(samples.first == 0)
        #expect(samples.last == 0)
        #expect(samples.allSatisfy { $0.isFinite && abs($0) <= 0.72 })
        let firstPeak = try #require(samples.prefix(800).map { abs($0) }.max())
        let releasePeak = try #require(samples.suffix(80).map { abs($0) }.max())
        #expect(firstPeak > 0.15)
        #expect(firstPeak > releasePeak)
        func energyAt(_ frequency: Double) -> Double {
            let energy = samples.enumerated().reduce(into: (real: 0.0, imaginary: 0.0)) { result, element in
                let angle = 2 * Double.pi * frequency * Double(element.offset) / sampleRate
                result.real += Double(element.element) * cos(angle)
                result.imaginary += Double(element.element) * sin(angle)
            }
            return hypot(energy.real, energy.imaginary)
        }
        #expect(energyAt(220) > energyAt(270) * 8)
        #expect(energyAt(330) > energyAt(270) * 8)
    }

    @Test func handlesInvalidRequestsAndRemovesUltrasonicPartials() {
        #expect(SynthToneGenerator.samples(frequencies: [], duration: 0.25, sampleRate: 8_000).isEmpty)
        #expect(SynthToneGenerator.samples(frequencies: [440], duration: .nan, sampleRate: 8_000).isEmpty)
        #expect(SynthToneGenerator.samples(frequencies: [440], duration: 0.25, sampleRate: .infinity).isEmpty)
        #expect(SynthToneGenerator.samples(frequencies: [0, .nan, 4_000], duration: 0.25, sampleRate: 8_000).isEmpty)
        let samples = SynthToneGenerator.samples(frequencies: [3_900], duration: 0.25, sampleRate: 8_000)
        #expect(samples.contains { abs($0) > 0.1 })
    }
}
