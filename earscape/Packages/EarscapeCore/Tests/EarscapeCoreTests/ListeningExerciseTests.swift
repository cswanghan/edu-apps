import Testing
import EarscapeCore

struct ListeningExerciseTests {
    @Test func followsEqualTemperamentAndMIDIOrder() {
        #expect(PitchNote(69).frequency() == 440)
        #expect(PitchNote(81).frequency(a4: 442) == 884)
        #expect(PitchNote(60).name == "C4")
        #expect(PitchNote(61).name == "C♯4")
        #expect(PitchNote(62) > PitchNote(61))
    }

    @Test func preparesDirectionalAndHarmonicIntervals() {
        for interval in MusicalInterval.allCases {
            let exercise = ListeningExercise(root: PitchNote(60), interval: interval, options: [interval])
            let first = PitchNote(60)
            let second = PitchNote(60 + interval.rawValue)
            #expect(exercise.notes(for: .ascending) == [[first], [second]])
            #expect(exercise.notes(for: .descending) == [[second], [first]])
            #expect(exercise.notes(for: .harmonic) == (interval == .unison ? [[first]] : [[first, second]]))
        }
        let beginner = ListeningExercise.beginner()
        #expect(beginner.options.count == 4)
        #expect(beginner.options.contains(beginner.interval))
    }

    @Test func laysOutTrebleStavesAndLedgerLines() {
        #expect(TrebleStaffPosition(PitchNote(60)).ledgerLines == [-2])
        #expect(TrebleStaffPosition(PitchNote(76)).step == 7)
        #expect(TrebleStaffPosition(PitchNote(81)).ledgerLines == [10])
        #expect(TrebleStaffPosition(PitchNote(83)).ledgerLines == [10])
        #expect(TrebleStaffPosition(PitchNote(61)).sharp)
        #expect(TrebleStaffPosition(PitchNote(71)).stemUp == false)
        #expect(TrebleStaffPosition.beginnerKeys.count == 7)
    }
}
