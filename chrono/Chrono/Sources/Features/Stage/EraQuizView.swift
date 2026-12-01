import ChronoCore
import SwiftUI

struct EraQuizView: View {
    @Environment(\.locale) private var locale
    @AppStorage private var bestScore: Int
    let era: HistoricalEra

    init(era: HistoricalEra) {
        self.era = era
        _bestScore = AppStorage(wrappedValue: 0, "chrono.quiz.best.\(era.id)")
    }

    private var questions: [EraQuizQuestion] { EraQuiz.questions(in: era) }
    @State private var index = 0
    @State private var answer: [String] = []
    @State private var result: Bool?
    @State private var score = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if questions.isEmpty {
                    ContentUnavailableView("Quiz unavailable", systemImage: "clock")
                } else if questions.indices.contains(index) {
                    question(questions[index])
                } else {
                    Text("Quiz complete")
                        .font(.system(.title, design: .serif, weight: .semibold))
                    Text("\(score) of \(questions.count) correct")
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
        .navigationTitle(era.title.localized(locale))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func question(_ question: EraQuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Question \(index + 1) of \(questions.count)")
                .font(.subheadline.monospacedDigit())
            Text(question.prompt.localized(locale)).font(.title3.weight(.semibold))
            if question.kind == .order {
                Text("Tap the events from earliest to latest.").font(.subheadline)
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
                    if index == questions.count { bestScore = max(bestScore, score) }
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

    private func feedback(_ question: EraQuizQuestion, result: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(result ? "Correct" : "Correct answer", systemImage: result ? "checkmark.circle" : "arrowshape.turn.up.right")
                .font(.headline)
            let events = question.correctIDs.compactMap { id in question.choices.first { $0.id == id } }
            ForEach(events) { event in
                Text("\(chronoDate(event, locale: locale)) · \(event.title.localized(locale))")
            }
            Text(question.explanation.localized(locale))
            ForEach(question.sources, id: \.self) { source in
                Link(source.host() ?? String(localized: "Source"), destination: source).font(.caption)
            }
        }
    }
}
