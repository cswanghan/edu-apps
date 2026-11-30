import Foundation

/// Small, time-bounded additive synthesis for instrument and reference notes.
public enum SynthToneGenerator {
    public static func samples(frequencies: [Double], duration: TimeInterval, sampleRate: Double) -> [Float] {
        guard (0.01...15).contains(duration), (8_000...192_000).contains(sampleRate) else { return [] }
        let weights = [1.0, 0.42, 0.18, 0.08, 0.035, 0.015]
        let partials: [(omega: Double, weight: Double)] = frequencies
            .filter { $0 > 0 && $0 < sampleRate / 2 }
            .flatMap { base in
                weights.enumerated().compactMap { index, weight in
                    let harmonic = base * Double(index + 1)
                    guard harmonic < sampleRate / 2 else { return nil }
                    return (2 * Double.pi * harmonic, weight)
                }
            }
        let weightSum = partials.reduce(0) { $0 + $1.weight }
        guard weightSum > 0 else { return [] }
        let frameCount = Int((duration * sampleRate).rounded())
        let endTime = Double(frameCount - 1) / sampleRate
        let attack = min(0.008, endTime * 0.25)
        let release = min(0.18, endTime * 0.40)
        return (0..<frameCount).map { sample in
            let time = Double(sample) / sampleRate
            let air = min(time / attack, 1) * min((endTime - time) / release, 1)
            let decay = 0.22 + 0.78 * exp(-2.8 * time)
            let wave = partials.reduce(0.0) { $0 + sin($1.omega * time) * $1.weight }
            return Float(0.72 * air * decay * wave / weightSum)
        }
    }
}
