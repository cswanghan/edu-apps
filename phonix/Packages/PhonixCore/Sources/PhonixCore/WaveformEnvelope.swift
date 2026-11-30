public enum WaveformEnvelope {
    public static func levels(for samples: [Float], count: Int = 48) -> [Double] {
        guard !samples.isEmpty, count > 0 else { return [] }
        let peak = samples.lazy.filter(\.isFinite).map { abs($0) }.max() ?? 0
        let threshold = max(0.003, peak * 0.04)
        let active: (Float) -> Bool = { $0.isFinite && abs($0) >= threshold }
        guard let start = samples.firstIndex(where: active), let end = samples.lastIndex(where: active) else { return [] }
        let length = end - start + 1
        return (0..<count).map { bar in
            let lower = start + bar * length / count
            let upper = max(lower + 1, start + (bar + 1) * length / count)
            let squared = samples[lower..<upper].reduce(0.0) { sum, sample in
                let amplitude = sample.isFinite ? Double(sample / peak) : 0
                return sum + amplitude * amplitude
            }
            return (squared / Double(upper - lower)).squareRoot()
        }
    }
}
