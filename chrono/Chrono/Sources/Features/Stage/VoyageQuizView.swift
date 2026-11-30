import ChronoCore
import SwiftUI

struct VoyageQuizView: View {
    @Environment(\.locale) private var locale
    @AppStorage("chrono.voyage-quiz-best-v1") private var bestScore = 0
    @State private var index = 0
    @State private var answer: [String] = []
    @State private var result: Bool?
    @State private var score = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if VoyageQuiz.questions.isEmpty {
                    ContentUnavailableView("Quiz unavailable", systemImage: "clock")
                } else if VoyageQuiz.questions.indices.contains(index) {
                    question(VoyageQuiz.questions[index])
                } else {
                    Text("Quiz complete")
                        .font(.system(.title, design: .serif, weight: .semibold))
                    Text("\(score) of \(VoyageQuiz.questions.count) correct")
                    Text("Personal best: \(bestScore)")
                    Button("Try again") {
                        index = 0
                        score = 0
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .frame(maxWidth: 560, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .navigationTitle("Age of Exploration quiz")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func question(_ question: VoyageQuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Question \(index + 1) of \(VoyageQuiz.questions.count)")
                .font(.subheadline.monospacedDigit())
            switch question.kind {
            case .chronologicalOrder:
                Text("Tap the events from earliest to latest.")
                    .font(.title3.weight(.semibold))
            case let .cause(effect, _):
                Text("Which event directly influenced \(effect.title.localized(locale))?")
                    .font(.title3.weight(.semibold))
            }

            ForEach(question.choices) { option in
                Button {
                    if let position = answer.firstIndex(of: option.id) {
                        answer.remove(at: position)
                    } else if question.answerCount == 1 {
                        answer = [option.id]
                    } else {
                        answer.append(option.id)
                    }
                } label: {
                    HStack {
                        Text(option.title.localized(locale))
                        Spacer()
                        if let position = answer.firstIndex(of: option.id) {
                            Text("\(position + 1)")
                                .font(.body.monospacedDigit())
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .disabled(result != nil)
                .accessibilityAddTraits(answer.contains(option.id) ? .isSelected : [])
            }

            if let result {
                feedback(question, result: result)
                Button("Continue") {
                    index += 1
                    self.result = nil
                    answer = []
                    if index == VoyageQuiz.questions.count { bestScore = max(bestScore, score) }
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button("Check answer") {
                    result = question.evaluate(answer)
                    if result == true { score += 1 }
                }
                .buttonStyle(.borderedProminent)
                .disabled(answer.count != question.answerCount)
            }
        }
    }

    private func feedback(_ question: VoyageQuizQuestion, result: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(result ? "Correct" : "Correct answer", systemImage: result ? "checkmark.circle" : "arrowshape.turn.up.right")
                .font(.headline)
            let events = question.correctIDs.compactMap { id in question.choices.first { $0.id == id } }
            if case let .cause(_, edge) = question.kind {
                ForEach(events) { event in Text(event.title.localized(locale)) }
                Text(edge.explanation.localized(locale))
                Link("Connection source", destination: edge.sourceURL)
            } else {
                ForEach(events) { event in
                    Text("\(event.year, format: .number.grouping(.never)) · \(event.title.localized(locale))")
                }
            }
        }
    }
}
