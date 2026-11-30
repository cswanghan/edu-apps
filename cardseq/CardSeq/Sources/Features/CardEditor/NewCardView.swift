import CardSeqCore
import SwiftUI

struct NewCardView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var front = ""
    @State private var back = ""
    @State private var error: LocalizedStringKey?
    let store: IndexStore

    var body: some View {
        NavigationStack {
            Form {
                Section("cardseq.front") {
                    TextField("cardseq.front", text: $front, axis: .vertical)
                        .lineLimit(2...7)
                }
                Section("cardseq.back") {
                    TextField("cardseq.back", text: $back, axis: .vertical)
                        .lineLimit(2...7)
                }
                if let error {
                    Text(error).foregroundStyle(.red)
                        .accessibilityAddTraits(.updatesFrequently)
                }
            }
            .navigationTitle("cardseq.add")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("cardseq.cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("cardseq.save") { save() } }
            }
        }
    }

    private func save() {
        do {
            try store.add(front: front, back: back)
            dismiss()
        } catch CardLibraryError.missingText {
            error = "cardseq.missing"
        } catch CardLibraryError.capacityReached {
            error = "cardseq.capacity"
        } catch {
            self.error = "cardseq.saveError"
        }
    }
}
