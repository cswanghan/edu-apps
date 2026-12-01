import EduStore
import PoemSproutCore
import SwiftUI

struct SpringVerseSheet: View {
    let theme: SongPaper
    let store: EntitlementManager
    let report: WeeklyPoemReport

    @Environment(\.dismiss) private var dismiss
    @State private var round = SpringVerseRound()
    @State private var withComputer = false
    @State private var entry = ""
    @State private var lockedTheme: SpringVerseRound.Theme?
    @State private var showsParentAccess = false
    @State private var result: SpringVerseRound.Submission?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        Text(verbatim: round.theme.rawValue)
                            .font(.system(.largeTitle, design: .serif))
                            .foregroundStyle(theme.seal)
                            .padding(12)
                            .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(theme.seal) }
                        VStack(alignment: .leading, spacing: 6) {
                            Text("poem.challenge.title")
                                .font(.system(.title2, design: .serif).weight(.semibold))
                                .accessibilityAddTraits(.isHeader)
                            Text("poem.challenge.instruction \(round.theme.rawValue)")
                                .font(.subheadline)
                                .foregroundStyle(theme.secondary)
                        }
                    }
                    Menu {
                        ForEach(SpringVerseRound.Theme.allCases, id: \.self) { choice in
                            Button {
                                if choice.isAvailable(hasMembership: store.snapshot.isPro) {
                                    start(choice)
                                } else {
                                    lockedTheme = choice
                                    showsParentAccess = true
                                }
                            } label: {
                                if choice.isAvailable(hasMembership: store.snapshot.isPro) {
                                    Text(verbatim: choice.rawValue)
                                } else {
                                    Label(choice.rawValue, systemImage: "lock")
                                }
                            }
                        }
                    } label: {
                        Label("poem.challenge.theme", systemImage: "chevron.up.chevron.down")
                    }
                    .frame(minHeight: 44)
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
        .sheet(isPresented: $showsParentAccess, onDismiss: {
            if store.snapshot.isPro, let lockedTheme { start(lockedTheme) }
            lockedTheme = nil
        }) {
            PoemMembershipSheet(report: report, theme: theme, store: store)
        }
        .onChange(of: store.snapshot.isPro) { _, hasMembership in
            start(round.theme.isAvailable(hasMembership: hasMembership) ? round.theme : .spring)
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

    private func reset() { start(round.theme) }

    private func start(_ choice: SpringVerseRound.Theme) {
        round = SpringVerseRound(theme: choice, hasMembership: store.snapshot.isPro)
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
        case .missingTheme: "poem.challenge.missing \(round.theme.rawValue)"
        case .unknownVerse: "poem.challenge.unknown"
        case .repeated: "poem.challenge.repeated"
        }
    }
}


struct PoemMembershipSheet: View {
    let report: WeeklyPoemReport
    let theme: SongPaper
    let store: EntitlementManager
    @State private var parentApproved = false

    var body: some View {
        if parentApproved {
            PoemReportSheet(report: report, theme: theme, store: store, membershipOnly: true)
        } else {
            PoemGuardianCheck { parentApproved = true }
        }
    }
}
