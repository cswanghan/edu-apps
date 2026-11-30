import Foundation

/// A detected fundamental frequency in the twelve-tone equal-tempered scale.
public struct PitchEstimate: Equatable, Sendable {
    public let frequencyHz: Double
    public let midiNote: Int
    public let centsOffset: Double
    public let confidence: Double

    public init(frequencyHz: Double, midiNote: Int, centsOffset: Double, confidence: Double) {
        self.frequencyHz = frequencyHz
        self.midiNote = midiNote
        self.centsOffset = centsOffset
        self.confidence = confidence
    }
}

/// YIN fundamental frequency estimation (de Cheveigné and Kawahara, JASA 2002).
public enum YINPitchDetector {
    public static func estimate(
        samples: [Float],
        sampleRate: Double,
        minFrequency: Double = 65,
        maxFrequency: Double = 1_100,
        threshold: Float = 0.15
    ) -> PitchEstimate? {
        guard (8_000...192_000).contains(sampleRate),
              minFrequency.isFinite, maxFrequency.isFinite,
              minFrequency > 0, maxFrequency > minFrequency,
              maxFrequency < sampleRate / 2, (0..<1).contains(threshold)
        else { return nil }

        // Bound work per callback; average adjacent samples before downsampling.
        let frame = samples.suffix(4_096)
        guard frame.count >= 64, frame.allSatisfy(\.isFinite) else { return nil }
        let divisor = sampleRate >= 32_000 && maxFrequency * 6 <= sampleRate ? 2 : 1
        let rate = sampleRate / Double(divisor)
        let signal: [Float]
        if divisor == 2 {
            signal = stride(from: frame.startIndex, to: frame.endIndex - 1, by: 2).map {
                frame[$0] * 0.5 + frame[$0 + 1] * 0.5
            }
        } else {
            signal = Array(frame)
        }
        let mean = signal.reduce(0) { $0 + Double($1) } / Double(signal.count)
        let meanSquare = signal.reduce(0.0) { result, sample in
            let offset = Double(sample) - mean
            return result + offset * offset
        } / Double(signal.count)
        guard meanSquare >= 0.002 * 0.002 else { return nil }

        let lagLimit = min(Double(signal.count / 2), (rate / minFrequency).rounded(.up) + 1)
        let maximumLag = Int(lagLimit)
        guard maximumLag >= 4 else { return nil }

        let comparisonCount = signal.count - maximumLag
        var normalized = [Float](repeating: 1, count: maximumLag + 1)
        var cumulative: Float = 0
        signal.withUnsafeBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return }
            for lag in 1...maximumLag {
                var difference: Float = 0
                for index in 0..<comparisonCount {
                    let delta = base[index] - base[index + lag]
                    difference += delta * delta
                }
                cumulative += difference
                if cumulative > 0, cumulative.isFinite {
                    normalized[lag] = difference * Float(lag) / cumulative
                }
            }
        }

        // Consider the first confident trough, including those above the supported pitch band.
        // Skipping these would allow a repetition at twice the true period to look valid.
        var trough = 2
        while trough < maximumLag {
            if normalized[trough] < threshold {
                while trough < maximumLag && normalized[trough + 1] < normalized[trough] {
                    trough += 1
                }
                break
            }
            trough += 1
        }
        guard trough < maximumLag, normalized[trough] < threshold else { return nil }

        let left = Double(normalized[trough - 1])
        let center = Double(normalized[trough])
        let right = Double(normalized[trough + 1])
        let curvature = left - 2 * center + right
        let correction = curvature > 0 ? (left - right) / (2 * curvature) : 0
        let period = Double(trough) + min(0.5, max(-0.5, correction))
        let frequency = rate / period
        guard (minFrequency * 0.999 ... maxFrequency * 1.001).contains(frequency) else { return nil }

        let note = 69 + 12 * log2(frequency / 440)
        let midi = Int(note.rounded())
        return PitchEstimate(
            frequencyHz: frequency,
            midiNote: midi,
            centsOffset: 100 * (note - Double(midi)),
            confidence: min(1, max(0, 1 - center))
        )
    }
}
