import AnatomiaCore
import EduSRS
import SwiftUI

struct BodyAtlasQuiz: View {
    let atlas: BodyAtlas
    let system: AnatomySystem
    let projection: ThoraxProjection
    let reviews: ThoraxReviewStore

    @Environment(\.locale) private var locale
    @State private var mode = AnatomyQuestionMode.identify
    @State private var round: AnatomyQuizRound?
    @State private var enqueueMisses = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let round {
                    if let id = round.target, let expected = atlas.structure(id) {
                        question(round: round, expected: expected)
                    } else {
                        Text("Quiz complete").font(.title2.bold())
                        Text("\(round.correct) of \(round.count) correct").monospacedDigit()
                        Button("Choose a quiz") { self.round = nil }.buttonStyle(.borderedProminent)
                    }
                } else {
                    Text(system.title).font(.headline)
                    Picker("Quiz mode", selection: $mode) {
                        Text("Find the structure").tag(AnatomyQuestionMode.pin)
                        Text("Identify the label").tag(AnatomyQuestionMode.identify)
                    }
                    .pickerStyle(.inline)
                    Toggle("Add missed structures to review", isOn: $enqueueMisses)
                        .padding(.vertical, 10)
                    Button("Start quiz", action: start)
                    .buttonStyle(.borderedProminent)
                }
                if reviews.writeFailed {
                    Text("Review progress could not be saved.").foregroundStyle(.orange)
                }
            }
            .frame(maxWidth: 640, alignment: .leading)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .background(AnatomiaPalette.void)
        .navigationTitle("Structure quiz")
    }

    @ViewBuilder private func question(round: AnatomyQuizRound, expected: BodyAtlasStructure) -> some View {
        Text("Question \(round.completed + 1) of \(round.count)")
            .font(.footnote.monospacedDigit()).foregroundStyle(AnatomiaPalette.secondary)
        if mode == .pin {
            Text("Find \(name(expected))").font(.headline)
        } else {
            Text("Which structure is highlighted?").font(.headline)
        }
        if let viewport = quizViewport(target: expected.id) {
            let targets = Set(viewport.quizChoices(for: expected.id, limit: 4))
            let isAnswering = mode == .pin && round.lastAnswer == nil
            BodyAtlasDiagram(
                viewport: viewport, depth: Double(system.layer.rawValue),
                selected: isAnswering ? nil : expected.id, focus: expected.id,
                only: mode == .pin ? targets : nil, onSelect: isAnswering ? { id in submit(id, allowed: targets) } : nil
            )
            .frame(height: 325)
            .id(expected.id)
        }
        if mode == .identify {
            let choices = namedChoices(for: round, expected: expected)
            ForEach(choices) { candidate in
                Button {
                    submit(candidate.id, allowed: Set(choices.map(\.id)))
                } label: {
                    Text(name(candidate)).frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .disabled(round.lastAnswer != nil)
                .accessibilityIdentifier("anatomia.bodyAnswer.\(candidate.id)")
            }
        }
        if let answer = round.lastAnswer {
            if answer.isCorrect {
                Label("Correct", systemImage: "checkmark.circle").foregroundStyle(.mint)
            } else {
                Label("Answer: \(name(expected))", systemImage: "arrow.uturn.backward").foregroundStyle(AnatomiaPalette.cyan)
            }
            Button("Continue") { self.round?.advance() }
                .buttonStyle(.borderedProminent)
        }
    }

    private func start() {
        var identities = atlas.search("", in: system).map(\.id).shuffled()
        #if DEBUG
        if let fixture = ProcessInfo.processInfo.environment["ANATOMIA_TEST_FIRST_FMA"],
           let target = Int(fixture), let index = identities.firstIndex(of: target) {
            identities.swapAt(0, index)
        }
        #endif
        round = AnatomyQuizRound(mode: mode, structureIDs: Array(identities.prefix(10)))
    }

    private func quizViewport(target: Int) -> BodyAtlasViewport? {
        let angles = [projection] + ThoraxProjection.allCases.filter { $0 != projection }
        let options = angles.compactMap { atlas.viewport(projection: $0, systems: [system]) }
        return options.first { $0.quizChoices(for: target).count >= 3 } ?? options.first
    }

    private func namedChoices(for round: AnatomyQuizRound, expected: BodyAtlasStructure) -> [BodyAtlasStructure] {
        let order = round.choices.compactMap(atlas.structure)
        let alternatives = system == .skeletal ? atlas.search("", in: .skeletal) : atlas.structures
        var distinct = Set<String>()
        var choices = (order + alternatives).filter { distinct.insert(name($0)).inserted }
        if !choices.prefix(4).contains(expected) {
            choices.insert(expected, at: 0)
        }
        return Array(choices.prefix(4))
    }

    private func name(_ structure: BodyAtlasStructure) -> String {
        structure.displayName(chinese: locale.isChinese)
    }

    private func submit(_ id: Int, allowed: Set<Int>) {
        if let answer = round?.submit(id, allowed: allowed), !answer.isCorrect, enqueueMisses,
           let target = atlas.structure(answer.expected) {
            reviews.enqueue(target.studyID)
        }
    }
}

struct BodyAtlasReview: View {
    let atlas: BodyAtlas
    let allowedSystems: Set<AnatomySystem>
    let reviews: ThoraxReviewStore

    @Environment(\.locale) private var locale
    @State private var revealed = false

    private var due: BodyAtlasStructure? {
        reviews.queue.dueIDs(at: .now)
            .filter { $0 < 0 }
            .compactMap { atlas.structure(-$0) }
            .first { allowedSystems.contains($0.system) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let structure = due {
                    Text("Recall the highlighted structure.").font(.headline)
                    if let viewport = atlas.viewport(projection: .anterior, systems: [structure.system]) {
                        BodyAtlasDiagram(viewport: viewport, depth: 0, selected: structure.id,
                                         focus: structure.id, xray: true)
                            .id(structure.id)
                            .frame(height: 360)
                    }
                    if revealed {
                        answer(structure)
                    } else {
                        Button("Reveal name") { revealed = true }.buttonStyle(.borderedProminent)
                    }
                } else {
                    ContentUnavailableView("No structures due", systemImage: "checkmark.circle",
                                           description: Text("Add a structure from its details or complete a quiz."))
                }
                if reviews.writeFailed {
                    Text("Review progress could not be saved.").foregroundStyle(.orange)
                }
            }
            .frame(maxWidth: 640, alignment: .leading)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .background(AnatomiaPalette.void)
        .navigationTitle("Review")
    }

    private func answer(_ structure: BodyAtlasStructure) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(structure.displayName(chinese: locale.isChinese)).font(.title2.bold())
            Text(structure.latin).font(.system(.body, design: .serif).italic())
            Text("TA2-\(structure.ta2, format: .number.grouping(.never))").font(.caption.monospaced())
            LazyVGrid(columns: [.init(.adaptive(minimum: 105))]) {
                rating("Again", value: .again, structure: structure)
                rating("Hard", value: .hard, structure: structure)
                rating("Good", value: .good, structure: structure)
                rating("Easy", value: .easy, structure: structure)
            }
        }
    }

    private func rating(_ title: LocalizedStringKey, value: FSRSRating, structure: BodyAtlasStructure) -> some View {
        Button(title) {
            reviews.review(structure.studyID, rating: value)
            revealed = false
        }
        .buttonStyle(.bordered)
    }
}
