import EarscapeCore
import SwiftUI

extension HearingAnswer {
    var displayLabel: LocalizedStringKey {
        switch self {
        case .interval(let interval): LocalizedStringKey("ears.interval." + interval.abbreviation)
        case .chord(let chord): LocalizedStringKey("ears.chord." + chord.rawValue)
        case .scale(let scale): LocalizedStringKey("ears.scale." + scale.rawValue)
        }
    }
}

struct HearingModes: View {
    let mode: HearingMode
    let select: (HearingMode) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(HearingMode.allCases, id: \.self) { item in
                Button {
                    select(item)
                } label: {
                    Text(LocalizedStringKey("ears.mode." + item.rawValue))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                .tint(mode == item ? EarscapeConsole.amber : EarscapeConsole.muted)
                .accessibilityAddTraits(mode == item ? .isSelected : [])
            }
        }
    }
}

struct HearingChoices: View {
    let exercise: HearingRound
    let selection: HearingAnswer?
    let canAnswer: Bool
    let select: (HearingAnswer) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 137), spacing: 10)], spacing: 10) {
            ForEach(exercise.options, id: \.self) { item in
                Button {
                    select(item)
                } label: {
                    VStack(alignment: .leading, spacing: 7) {
                        if let code = answerCode(item) {
                            Text(code)
                                .font(.system(.caption, design: .monospaced, weight: .medium))
                                .foregroundStyle(EarscapeConsole.amber)
                        }
                        Text(item.displayLabel).font(.body.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
                    .padding(10)
                    .modifier(ConsolePanel())
                }
                .buttonStyle(.plain)
                .disabled(!canAnswer || selection != nil)
                .accessibilityAddTraits(selection == item ? .isSelected : [])
            }
        }
        if let selection {
            if selection == exercise.answer {
                Label("ears.correct", systemImage: "checkmark").foregroundStyle(EarscapeConsole.mint)
            } else {
                HStack {
                    Text("ears.correct.response")
                    Text(exercise.answer.displayLabel).fontWeight(.semibold)
                }
                .foregroundStyle(EarscapeConsole.amber)
            }
        }
    }

    private func answerCode(_ value: HearingAnswer) -> String? {
        switch value {
        case .interval(let interval): interval.abbreviation
        case .chord(let chord): chord.shorthand
        case .scale: nil
        }
    }
}

struct EarscapePiano: View {
    let octave: Int
    let showSharps: Bool
    let highlight: PitchNote?
    let play: (PitchNote) -> Void

    var body: some View {
        let root = (octave + 1) * 12
        let white = [0, 2, 4, 5, 7, 9, 11]
        let black = [1, 3, 6, 8, 10]
        GeometryReader { geometry in
            let keyWidth = geometry.size.width / 7
            ZStack(alignment: .topLeading) {
                HStack(spacing: 2) {
                    ForEach(white, id: \.self) { offset in
                        key(.init(root + offset), dark: false)
                    }
                }
                if showSharps {
                    ForEach(black, id: \.self) { offset in
                        let after = white.filter { $0 < offset }.count
                        key(.init(root + offset), dark: true)
                            .frame(width: keyWidth * 0.65)
                            .offset(x: keyWidth * (Double(after) - 0.325))
                    }
                }
            }
        }
        .frame(height: 101)
    }

    private func key(_ note: PitchNote, dark: Bool) -> some View {
        Button {
            play(note)
        } label: {
            Text(note.name)
                .font((dark ? Font.caption2 : Font.footnote).monospaced().weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: dark ? 55 : 96, alignment: .bottom)
                .padding(.bottom, 5)
                .foregroundStyle(dark && highlight != note ? EarscapeConsole.ivory : EarscapeConsole.walnut)
                .background(highlight == note ? EarscapeConsole.amber : dark ? EarscapeConsole.panel : EarscapeConsole.ivory,
                            in: .rect(cornerRadius: 5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(note.name))
        .accessibilityAddTraits(highlight == note ? .isSelected : [])
    }
}
