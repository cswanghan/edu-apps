public enum StaffClef: String, Codable, CaseIterable, Sendable {
    case treble, bass, grand
}

public enum StaffAccidental: Sendable {
    case none, sharp, flat
}

public struct StaffPlacement: Equatable, Sendable {
    public let clef: StaffClef
    public let step: Int
    public let ledgers: [Int]
    public let stemUp: Bool
    public let accidental: StaffAccidental
}

public enum StaffLayout {
    public static func place(_ note: PitchNote, clef: StaffClef, preferFlats: Bool = false) -> StaffPlacement {
        let assigned = clef == .grand ? (note.midi >= 60 ? StaffClef.treble : .bass) : clef
        let pitchClass = note.midi % 12
        let steps = preferFlats ? [0, 1, 1, 2, 2, 3, 4, 4, 5, 5, 6, 6] : [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6]
        let letter = (note.midi / 12 - 1) * 7 + steps[pitchClass]
        let bottomLine = assigned == .treble ? 30 : 18
        let step = letter - bottomLine
        let ledgers: [Int]
        if step <= -2 {
            ledgers = Array(stride(from: -2, through: step, by: -2))
        } else if step >= 10 {
            ledgers = Array(stride(from: 10, through: step, by: 2))
        } else {
            ledgers = []
        }
        let accidental: StaffAccidental = [1, 3, 6, 8, 10].contains(pitchClass)
            ? (preferFlats ? .flat : .sharp) : .none
        return StaffPlacement(clef: assigned, step: step, ledgers: ledgers, stemUp: step < 4, accidental: accidental)
    }
}
