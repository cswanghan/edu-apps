public enum ChordQuality: String, Codable, CaseIterable, Sendable {
    case majorTriad, minorTriad, augmentedTriad, diminishedTriad
    case dominantSeventh, majorSeventh, minorSeventh

    public var semitones: [Int] {
        switch self {
        case .majorTriad: [0, 4, 7]
        case .minorTriad: [0, 3, 7]
        case .augmentedTriad: [0, 4, 8]
        case .diminishedTriad: [0, 3, 6]
        case .dominantSeventh: [0, 4, 7, 10]
        case .majorSeventh: [0, 4, 7, 11]
        case .minorSeventh: [0, 3, 7, 10]
        }
    }

    public var shorthand: String {
        switch self {
        case .majorTriad: "maj"
        case .minorTriad: "min"
        case .augmentedTriad: "aug"
        case .diminishedTriad: "dim"
        case .dominantSeventh: "7"
        case .majorSeventh: "maj7"
        case .minorSeventh: "min7"
        }
    }
}

public enum ScaleType: String, Codable, CaseIterable, Sendable {
    case major, naturalMinor, majorPentatonic, minorPentatonic
    case dorian, phrygian, lydian, mixolydian

    public var semitones: [Int] {
        switch self {
        case .major: [0, 2, 4, 5, 7, 9, 11, 12]
        case .naturalMinor: [0, 2, 3, 5, 7, 8, 10, 12]
        case .majorPentatonic: [0, 2, 4, 7, 9, 12]
        case .minorPentatonic: [0, 3, 5, 7, 10, 12]
        case .dorian: [0, 2, 3, 5, 7, 9, 10, 12]
        case .phrygian: [0, 1, 3, 5, 7, 8, 10, 12]
        case .lydian: [0, 2, 4, 6, 7, 9, 11, 12]
        case .mixolydian: [0, 2, 4, 5, 7, 9, 10, 12]
        }
    }
}

public enum HearingMode: String, CaseIterable, Sendable {
    case interval, chord, scale
}

public enum HearingAnswer: Codable, Hashable, Sendable {
    case interval(MusicalInterval)
    case chord(ChordQuality)
    case scale(ScaleType)

    public var mode: HearingMode {
        switch self {
        case .interval: .interval
        case .chord: .chord
        case .scale: .scale
        }
    }
}

public struct HearingRound: Sendable {
    public let root: PitchNote
    public let options: [HearingAnswer]
    public let answer: HearingAnswer

    public static func make(
        _ mode: HearingMode,
        advanced: Bool,
        avoiding previousAnswer: HearingAnswer? = nil,
        assessing target: HearingAnswer? = nil
    ) -> Self {
        let beginner: [MusicalInterval] = [.unison, .majorSecond, .majorThird, .fourth, .fifth, .octave]
        let all: [HearingAnswer]
        switch mode {
        case .interval:
            all = (advanced ? MusicalInterval.allCases : beginner).map(HearingAnswer.interval)
        case .chord:
            all = ChordQuality.allCases.map(HearingAnswer.chord)
        case .scale:
            all = ScaleType.allCases.map(HearingAnswer.scale)
        }
        let focused = target.flatMap { all.contains($0) ? $0 : nil }
        let correct = focused ?? all.filter { $0 != previousAnswer }.randomElement() ?? all[0]
        let alternatives = all.filter { $0 != correct }.shuffled().prefix(3)
        return HearingRound(root: PitchNote(Int.random(in: 57...64)), options: ([correct] + alternatives).shuffled(), answer: correct)
    }

    public func notes(for direction: IntervalDirection) -> [[PitchNote]] {
        switch answer {
        case .interval(let interval):
            return ListeningExercise(root: root, interval: interval, options: []).notes(for: direction)
        case .chord(let chord):
            return [notes(at: chord.semitones)]
        case .scale(let scale):
            return notes(at: scale.semitones).map { [$0] }
        }
    }

    private func notes(at semitones: [Int]) -> [PitchNote] {
        semitones.map { PitchNote(root.midi + $0) }
    }
}

public enum SingingMode: String, CaseIterable, Sendable {
    case single, interval, scale

    public func notes(root: PitchNote) -> [PitchNote] {
        let offsets: [Int]
        switch self {
        case .single: offsets = [0]
        case .interval: offsets = [0, 4]
        case .scale: offsets = ScaleType.major.semitones
        }
        return offsets.map { PitchNote(root.midi + $0) }
    }
}
