import AnatomiaCore
import EduSRS
import SwiftUI

@MainActor
@Observable
final class ThoraxReviewStore {
    private(set) var queue: AnatomyReviewQueue
    private(set) var writeFailed = false

    private let file = URL.applicationSupportDirectory
        .appending(path: "Anatomia", directoryHint: .isDirectory)
        .appending(path: "thorax-review.json", directoryHint: .notDirectory)

    init() {
        if let data = try? Data(contentsOf: file),
           let saved = try? JSONDecoder().decode(AnatomyReviewQueue.self, from: data) {
            queue = saved
        } else {
            queue = AnatomyReviewQueue()
        }
    }

    func enqueue(_ id: Int) {
        queue.enqueue(id)
        save()
    }

    func review(_ id: Int, rating: FSRSRating) {
        if queue.review(id, rating: rating, now: .now) { save() }
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(queue).write(to: file, options: .atomic)
            writeFailed = false
        } catch {
            writeFailed = true
        }
    }
}

struct ThoraxQuizView: View {
    @Environment(\.locale) private var locale
    @State private var mode: AnatomyQuestionMode = .identify
    @State private var round: AnatomyQuizRound?

    let atlas: ThoraxAtlas
    let reviews: ThoraxReviewStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let round {
                    question(round)
                } else {
                    Picker("Quiz mode", selection: $mode) {
                        Text("Find the structure").tag(AnatomyQuestionMode.pin)
                        Text("Identify the label").tag(AnatomyQuestionMode.identify)
                    }
                    .pickerStyle(.inline)
                    Button("Start quiz") { start() }
                        .buttonStyle(.borderedProminent)
                }
                if reviews.writeFailed {
                    Text("Review progress could not be saved.")
                        .foregroundStyle(.orange)
                }
            }
            .frame(maxWidth: 620, alignment: .leading)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Structure quiz")
        .navigationBarTitleDisplayMode(.inline)
        .background(AnatomiaPalette.void)
    }

    @ViewBuilder
    private func question(_ round: AnatomyQuizRound) -> some View {
        if let id = round.target, let expected = structure(id) {
            currentQuestion(round, expected: expected)
        } else {
            Text("Quiz complete").font(.title2.weight(.semibold))
            Text("\(round.correct) of \(round.count) correct").monospacedDigit()
            Button("Choose a quiz") { self.round = nil }.buttonStyle(.borderedProminent)
        }
    }

    private func currentQuestion(_ round: AnatomyQuizRound, expected: ThoraxStructure) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Question \(round.completed + 1) of \(round.count)")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(AnatomiaPalette.secondary)
            if mode == .pin {
                Text("Find \(expected.displayName(locale))").font(.headline)
            } else {
                Text("Which structure is highlighted?").font(.headline)
            }
            quizDiagram(round, expected: expected)
                .frame(maxHeight: 380)
            if mode == .identify {
                choiceButtons(round)
            }
            if let result = round.lastAnswer {
                if result.isCorrect {
                    Label("Correct", systemImage: "checkmark.circle")
                } else {
                    Label("Answer: \(expected.displayName(locale))", systemImage: "arrow.uturn.backward")
                }
                Button("Continue") { self.round?.advance() }
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    @ViewBuilder
    private func quizDiagram(_ round: AnatomyQuizRound, expected: ThoraxStructure) -> some View {
        let depth = Double(expected.layer.rawValue)
        if mode == .pin, round.lastAnswer == nil {
            ThoraxDiagram(atlas: atlas, depth: depth, selectedID: nil) { id in submit(id) }
        } else {
            ThoraxDiagram(atlas: atlas, depth: depth, selectedID: expected.id)
        }
    }

    private func choiceButtons(_ round: AnatomyQuizRound) -> some View {
        ForEach(round.choices, id: \.self) { choice in
            if let item = structure(choice) {
                Button {
                    submit(choice)
                } label: {
                    Text(item.displayName(locale)).frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .disabled(round.lastAnswer != nil)
            }
        }
    }

    private func start() {
        round = AnatomyQuizRound(mode: mode, structureIDs: atlas.structures.map(\.id).shuffled())
    }

    private func submit(_ id: Int) {
        if let answer = round?.submit(id), !answer.isCorrect {
            reviews.enqueue(answer.expected)
        }
    }

    private func structure(_ id: Int) -> ThoraxStructure? {
        atlas.structures.first { $0.id == id }
    }
}

struct ThoraxReviewView: View {
    @Environment(\.locale) private var locale
    @State private var revealed = false

    let atlas: ThoraxAtlas
    let reviews: ThoraxReviewStore

    var body: some View {
        let due = reviews.queue.dueIDs(at: .now)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let id = due.first(where: { $0 > 0 }),
                   let diagram = ThoraxAtlas.containing(id, preferring: atlas.projection),
                   let structure = diagram.structures.first(where: { $0.id == id }) {
                    Text("Recall the highlighted structure.").font(.headline)
                    ThoraxDiagram(atlas: diagram, depth: Double(structure.layer.rawValue), selectedID: structure.id)
                        .frame(maxHeight: 390)
                    if revealed {
                        Text(structure.displayName(locale)).font(.title2.weight(.semibold))
                        Text(structure.latin).font(.system(.body, design: .serif).italic())
                        let ratings: [(LocalizedStringKey, FSRSRating)] = [
                            ("Again", .again), ("Hard", .hard), ("Good", .good), ("Easy", .easy)
                        ]
                        LazyVGrid(columns: [.init(.adaptive(minimum: 110))]) {
                            ForEach(ratings.indices, id: \.self) { index in
                                Button(ratings[index].0) {
                                    reviews.review(structure.id, rating: ratings[index].1)
                                    revealed = false
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    } else {
                        Button("Reveal name") { revealed = true }.buttonStyle(.borderedProminent)
                    }
                } else {
                    ContentUnavailableView(
                        "No structures due",
                        systemImage: "checkmark.circle",
                        description: Text("Add a structure from its details or complete a quiz.")
                    )
                }
                if reviews.writeFailed {
                    Text("Review progress could not be saved.")
                        .foregroundStyle(.orange)
                }
            }
            .frame(maxWidth: 620, alignment: .leading)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Review")
        .navigationBarTitleDisplayMode(.inline)
        .background(AnatomiaPalette.void)
    }
}
