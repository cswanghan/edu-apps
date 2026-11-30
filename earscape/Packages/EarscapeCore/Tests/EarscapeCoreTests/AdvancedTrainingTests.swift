import EarscapeCore
import Testing

@Test func singingTargetsAndChordLabelsMatchTheNotesLearnersHear() {
    let root = PitchNote(60)
    #expect(SingingMode.single.notes(root: root).map(\.midi) == [60])
    #expect(SingingMode.interval.notes(root: root).map(\.midi) == [60, 64])
    #expect(SingingMode.scale.notes(root: root).map(\.midi) == [60, 62, 64, 65, 67, 69, 71, 72])
    #expect(ChordQuality.allCases.map(\.shorthand) == ["maj", "min", "aug", "dim", "7", "maj7", "min7"])
}

@Test func chordAndScaleIntervalsFollowStandardTheory() {
    #expect(ChordQuality.allCases.map(\.semitones) == [
        [0, 4, 7], [0, 3, 7], [0, 4, 8], [0, 3, 6], [0, 4, 7, 10], [0, 4, 7, 11], [0, 3, 7, 10]
    ])
    #expect(ScaleType.dorian.semitones == [0, 2, 3, 5, 7, 9, 10, 12])
    #expect(ScaleType.phrygian.semitones == [0, 1, 3, 5, 7, 8, 10, 12])
    #expect(ScaleType.lydian.semitones == [0, 2, 4, 6, 7, 9, 11, 12])
    #expect(ScaleType.mixolydian.semitones == [0, 2, 4, 5, 7, 9, 10, 12])
    #expect(ScaleType.naturalMinor.semitones == [0, 2, 3, 5, 7, 8, 10, 12])
    #expect(ScaleType.majorPentatonic.semitones == [0, 2, 4, 7, 9, 12])
    #expect(ScaleType.minorPentatonic.semitones == [0, 3, 5, 7, 10, 12])
    #expect(SingingMode.single.notes(root: PitchNote(60)).map(\.midi) == [60])
}

@Test(arguments: HearingMode.allCases)
func drillsUseDistinctOptionsAndDoNotRepeatThePreviousAnswer(_ mode: HearingMode) {
    let first = HearingRound.make(mode, advanced: true)
    let next = HearingRound.make(mode, advanced: true, avoiding: first.answer)
    #expect(Set(first.options).count == 4)
    #expect(first.options.contains(first.answer))
    #expect(next.answer != first.answer)
    let notes = first.notes(for: .ascending)
    switch first.answer {
    case .interval(let interval):
        #expect(notes.flatMap { $0 }.map(\.midi) == [first.root.midi, first.root.midi + interval.rawValue])
    case .chord(let quality):
        #expect(notes.count == 1)
        #expect(notes[0].map(\.midi) == quality.semitones.map { first.root.midi + $0 })
    case .scale(let type):
        #expect(notes.allSatisfy { $0.count == 1 })
        #expect(notes.flatMap { $0 }.map(\.midi) == type.semitones.map { first.root.midi + $0 })
    }
}

@Test func staffLayoutSupportsBothClefsAccidentalsAndLedgers() {
    #expect(StaffLayout.place(PitchNote(64), clef: .treble).step == 0)
    #expect(StaffLayout.place(PitchNote(43), clef: .bass).step == 0)
    #expect(StaffLayout.place(PitchNote(60), clef: .grand).ledgers == [-2])
    #expect(StaffLayout.place(PitchNote(59), clef: .grand).clef == .bass)
    #expect(StaffLayout.place(PitchNote(81), clef: .treble).ledgers == [10])
    #expect(StaffLayout.place(PitchNote(63), clef: .treble).accidental == .sharp)
    #expect(StaffLayout.place(PitchNote(63), clef: .treble, preferFlats: true).accidental == .flat)
}

@Test func parsesMIDI1UniversalNoteMessages() throws {
    let pressed = try #require(MIDINoteEvent.decodeMIDI1Word(0x2392_3C64))
    #expect(pressed.note == PitchNote(60))
    #expect(pressed.channel == 2)
    #expect(pressed.velocity == 100)
    #expect(pressed.isPressed)
    #expect(MIDINoteEvent.decodeMIDI1Word(0x2090_3C00)?.isPressed == false)
    #expect(MIDINoteEvent.decodeMIDI1Word(0x2080_3C40)?.isPressed == false)
    #expect(MIDINoteEvent.decodeMIDI1Word(0x20B0_3C40) == nil)
    #expect(MIDINoteEvent.decodeMIDI1Word(0x4090_3C40) == nil)
    #expect(MIDINoteEvent.decodeMIDI1Word(0x2090_8040) == nil)
}
