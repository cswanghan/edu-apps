import PoemSproutCore
import SwiftUI

struct SpringVerseSheet: View {
    let theme: SongPaper

    @Environment(\.dismiss) private var dismiss
    @State private var round = SpringVerseRound()
    @State private var withComputer = false
    @State private var entry = ""
    @State private var result: SpringVerseRound.Submission?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        Text("春")
                            .font(.system(.largeTitle, design: .serif))
                            .foregroundStyle(theme.seal)
                            .padding(12)
                            .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(theme.seal) }
                        VStack(alignment: .leading, spacing: 6) {
                            Text("poem.challenge.title")
                                .font(.system(.title2, design: .serif).weight(.semibold))
                                .accessibilityAddTraits(.isHeader)
                            Text("poem.challenge.instruction")
                                .font(.subheadline)
                                .foregroundStyle(theme.secondary)
                        }
                    }
                    Picker("poem.challenge.mode", selection: $withComputer) {
                        Text("poem.challenge.together").tag(false)
                        Text("poem.challenge.computer").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: withComputer) { _, _ in reset() }

                    if !round.remaining.isEmpty {
                        Text(role(at: round.used.count))
                            .font(.headline)
                        TextField("poem.challenge.entry", text: $entry)
                            .textFieldStyle(.roundedBorder)
                            .submitLabel(.go)
                            .onSubmit(submit)
                        ViewThatFits(in: .horizontal) {
                            HStack { actions }
                            VStack(alignment: .leading) { actions }
                        }
                        if let result, let feedback = message(for: result) {
                            Text(feedback).foregroundStyle(theme.seal)
                        }
                    } else {
                        Text("poem.challenge.complete").foregroundStyle(theme.seal)
                        Button("poem.challenge.restart", action: reset).buttonStyle(.bordered)
                    }

                    ForEach(Array(round.used.enumerated()), id: \.element.id) { index, verse in
                        VStack(alignment: .leading, spacing: 5) {
                            Rectangle().fill(theme.line).frame(height: 1)
                            Text(role(at: index)).font(.caption).foregroundStyle(theme.secondary)
                            Text(verse.text).font(.system(.title3, design: .serif))
                            Text(verse.source).font(.subheadline).foregroundStyle(theme.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(18)
                .frame(maxWidth: 620, alignment: .leading)
                .background(theme.paper, in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(theme.line) }
                .padding()
                .frame(maxWidth: .infinity)
            }
            .background(theme.canvas)
            .foregroundStyle(theme.ink)
            .tint(theme.blue)
            .navigationTitle("poem.challenge.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("poem.done") { dismiss() } }
        }
    }

    @ViewBuilder private var actions: some View {
        Button("poem.challenge.submit", action: submit)
            .buttonStyle(.borderedProminent)
            .disabled(entry.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        Menu("poem.challenge.choose") {
            ForEach(round.remaining) { verse in
                Button(verse.text) {
                    entry = verse.text
                    result = nil
                }
            }
        }
        .buttonStyle(.bordered)
    }

    private func submit() {
        guard !entry.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let submission = round.submit(entry)
        result = submission
        if submission == .accepted {
            entry = ""
            if withComputer { round.takeComputerTurn() }
        }
    }

    private func reset() {
        round = SpringVerseRound()
        entry = ""
        result = nil
    }

    private func role(at index: Int) -> LocalizedStringKey {
        if index.isMultiple(of: 2) { return "poem.challenge.child" }
        return withComputer ? "poem.challenge.opponent" : "poem.challenge.parent"
    }

    private func message(for submission: SpringVerseRound.Submission) -> LocalizedStringKey? {
        switch submission {
        case .accepted: nil
        case .missingTheme: "poem.challenge.missing"
        case .unknownVerse: "poem.challenge.unknown"
        case .repeated: "poem.challenge.repeated"
        }
    }
}
