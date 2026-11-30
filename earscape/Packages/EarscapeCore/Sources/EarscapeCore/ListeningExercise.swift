import Foundation

public struct PitchNote: Comparable, Hashable, Sendable {
    public let midi: Int

    public init(_ midi: Int) {
        self.midi = min(max(midi, 0), 127)
    }

    public var name: String {
        let names = ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"]
        return names[midi % 12] + String(midi / 12 - 1)
    }

    public func frequency(a4: Double = 440) -> Double {
        a4 * pow(2, Double(midi - 69) / 12)
    }

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.midi < rhs.midi }
}

public enum MusicalInterval: Int, Codable, CaseIterable, Sendable {
    case unison, minorSecond, majorSecond, minorThird, majorThird, fourth, tritone
    case fifth, minorSixth, majorSixth, minorSeventh, majorSeventh, octave

    public var abbreviation: String {
        ["P1", "m2", "M2", "m3", "M3", "P4", "TT", "P5", "m6", "M6", "m7", "M7", "P8"][rawValue]
    }
}

public enum IntervalDirection: String, CaseIterable, Sendable {
    case ascending, descending, harmonic
}

public struct ListeningExercise: Sendable {
    public let root: PitchNote
    public let interval: MusicalInterval
    public let options: [MusicalInterval]

    public init(root: PitchNote, interval: MusicalInterval, options: [MusicalInterval]) {
        self.root = root
        self.interval = interval
        self.options = options
    }

    public func notes(for direction: IntervalDirection) -> [[PitchNote]] {
        let high = PitchNote(root.midi + interval.rawValue)
        switch direction {
        case .ascending: return [[root], [high]]
        case .descending: return [[high], [root]]
        case .harmonic: return [interval == .unison ? [root] : [root, high]]
        }
    }

    public static func beginner() -> Self {
        let options = [MusicalInterval.majorSecond, .minorThird, .majorThird, .fourth, .fifth, .octave]
            .shuffled()
            .prefix(4)
            .sorted { $0.rawValue < $1.rawValue }
        return Self(
            root: PitchNote(Int.random(in: 57...64)),
            interval: options.randomElement() ?? .fifth,
            options: options
        )
    }
}

public struct TrebleStaffPosition: Equatable, Sendable {
    public let step: Int
    public let ledgerLines: [Int]
    public let stemUp: Bool
    public let sharp: Bool

    public init(_ note: PitchNote) {
        let noteSteps = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6]
        let pitchClass = note.midi % 12
        let relative = (note.midi / 12 - 5) * 7 + noteSteps[pitchClass] - 2
        step = relative
        stemUp = relative < 4
        sharp = [1, 3, 6, 8, 10].contains(pitchClass)
        if relative <= -2 {
            ledgerLines = Array(stride(from: -2, through: relative, by: -2))
        } else if relative >= 10 {
            ledgerLines = Array(stride(from: 10, through: relative, by: 2))
        } else {
            ledgerLines = []
        }
    }

    public static let beginnerKeys = [60, 62, 64, 65, 67, 69, 71].map(PitchNote.init)
}
