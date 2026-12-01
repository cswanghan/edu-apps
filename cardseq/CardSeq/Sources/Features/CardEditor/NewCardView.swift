import CardSeqCore
import SwiftUI

struct NewCardView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showingMembership = false
    @State private var front = ""
    @State private var back = ""
    @State private var isCloze = false
    @State private var noteSource = ""
    @State private var selection = NSRange(location: 0, length: 0)
    @State private var error: LocalizedStringKey?
    @State var deck: CardDeck
    let store: IndexStore

    var body: some View {
        NavigationStack {
            Form {
                Picker("cardseq.cardType", selection: $isCloze) {
                    Text("cardseq.basic").tag(false)
                    Text("cardseq.cloze").tag(true)
                }
                .pickerStyle(.segmented)
                .onChange(of: isCloze) { _, _ in error = nil }
                if isCloze {
                    clozeEditor
                } else {
                    basicEditor
                }
                Picker("cardseq.decks.selection", selection: $deck) {
                    ForEach(store.library.decks, id: \.self) { option in
                        CardDeckTitle(deck: option).tag(option)
                    }
                }
                if let error {
                    Text(error).foregroundStyle(.red)
                        .accessibilityAddTraits(.updatesFrequently)
                }
            }
            .sheet(isPresented: $showingMembership) { NavigationStack { CardMembershipView(store: store.entitlements) } }
            .navigationTitle("cardseq.add")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("cardseq.cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("cardseq.save") { save() } }
            }
        }
    }

    @ViewBuilder private var basicEditor: some View {
        Section("cardseq.front") {
            TextField("cardseq.front", text: $front, axis: .vertical).lineLimit(2...7)
        }
        Section("cardseq.back") {
            TextField("cardseq.back", text: $back, axis: .vertical).lineLimit(2...7)
        }
    }

    private var clozeEditor: some View {
        let parsed = ClozeNote(noteSource)
        return Section {
            ClozeTextEditor(text: $noteSource, selection: $selection).frame(minHeight: 115)
            Menu("cardseq.cloze.wrap") {
                if let next = (1...99).first(where: { !parsed.groups.contains($0) }) {
                    Button("cardseq.cloze.newGroup \(next)") { wrapSelection(group: next) }
                }
                ForEach(parsed.groups, id: \.self) { group in
                    Button("cardseq.cloze.sameGroup \(group)") { wrapSelection(group: group) }
                }
            }
            .disabled(selection.length == 0)
            if parsed.hasEmptyAnswers {
                Text("cardseq.cloze.empty").foregroundStyle(.red)
            }
            Text("cardseq.cloze.count \(parsed.groups.count)")
                .font(.subheadline.monospacedDigit())
        } header: {
            Text("cardseq.cloze.source")
        } footer: {
            Text("cardseq.cloze.help")
        }
    }

    private func wrapSelection(group: Int) {
        guard selection.length > 0, let range = Range(selection, in: noteSource) else { return }
        let selected = String(noteSource[range])
        guard !selected.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !selected.contains("{"), !selected.contains("}") else { return }
        let replacement = "{{c" + String(group) + "::" + selected + "}}"
        selection = NSRange(location: selection.location + (replacement as NSString).length, length: 0)
        noteSource.replaceSubrange(range, with: replacement)
    }

    private func save() {
        do {
            if isCloze {
                try store.addCloze(noteSource, in: deck)
            } else {
                try store.add(front: front, back: back, in: deck)
            }
            dismiss()
        } catch CardLibraryError.invalidCloze {
            error = "cardseq.cloze.invalid"
        } catch CardLibraryError.missingText {
            error = "cardseq.missing"
        } catch CardLibraryError.capacityReached {
            error = "cardseq.capacity"
            showingMembership = true
        } catch {
            self.error = "cardseq.saveError"
        }
    }
}
