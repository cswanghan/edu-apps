import PoemSproutCore
import SwiftUI

struct RecitationSheet: View {
    let poem: Poem
    let theme: SongPaper
    let didFinish: (Int) throws -> Date

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var session = LocalRecitation()
    @State private var checked: Set<Int> = []
    @State private var nextDue: Date?
    @State private var failed = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    switch session.state {
                    case .ready, .manualFallback, .review:
                        Button("poem.recite.start", systemImage: "mic") {
                            checked = []
                            Task { await session.begin() }
                        }
                    case .askingPermission:
                        ProgressView("poem.recite.wait")
                    case .listening:
                        Button("poem.recite.stop", systemImage: "stop.circle") { session.stop() }
                    }
                    if session.state == .manualFallback {
                        Text("poem.recite.manual").foregroundStyle(theme.secondary)
                    }
                }
                Section("poem.recite.lines") {
                    ForEach(poem.lines.indices, id: \.self) { index in
                        Toggle(isOn: Binding(
                            get: { checked.contains(index) },
                            set: { value in
                                if value {
                                    checked.insert(index)
                                } else {
                                    checked.remove(index)
                                }
                            }
                        )) { Text(poem.lines[index].text).font(.body) }
                        .disabled(nextDue != nil)
                    }
                }
                Section {
                    if let nextDue {
                        Text("poem.review.next \(nextDue.formatted(date: .abbreviated, time: .shortened))")
                            .foregroundStyle(theme.blue)
                    } else {
                        Button("poem.recite.save") {
                            do {
                                nextDue = try didFinish(poem.lines.count - checked.count)
                            } catch {
                                failed = true
                            }
                        }
                        .disabled(session.state == .askingPermission || session.state == .listening || checked.isEmpty)
                    }
                }
            }
            .tint(theme.blue)
            .navigationTitle("poem.recite")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("poem.done") { dismiss() } }
        }
        .onChange(of: session.state) { _, state in
            if state == .review {
                let prompt = RecitationEvaluator.evaluate(session.transcript, against: poem)
                checked = Set(poem.lines.indices.filter {
                    prompt.matchedByLine[$0] == prompt.charactersByLine[$0]
                })
            }
        }
        .onChange(of: phase) { _, value in
            if value != .active && session.state == .listening { session.stop() }
        }
        .onDisappear { session.stop() }
        .alert("poem.study.saveError", isPresented: $failed) {
            Button("poem.done", role: .cancel) {}
        }
    }
}
