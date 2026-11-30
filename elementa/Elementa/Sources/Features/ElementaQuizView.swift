import ElementaCore
import SwiftUI

struct ElementaQuizView: View {
    let questions: [VariantQuestion]
    let palette: BlueprintPalette
    let onGrade: (Int, VariantQuestion, Bool) async throws -> Void

    @State private var index = 0
    @State private var answer: Int?
    @State private var totalCorrect = 0
    @State private var saving = false
    @State private var saveFailed = false

    var body: some View {
        if questions.indices.contains(index) {
            let question = questions[index]
            VStack(alignment: .leading, spacing: 14) {
                Text("quiz.progress \(index + 1) \(questions.count)")
                    .font(.subheadline.monospacedDigit())
                ProgressView(value: Double(index + (answer == nil ? 0 : 1)), total: Double(questions.count))
                Text(verbatim: question.equation)
                    .font(.system(.title3, design: .monospaced).weight(.semibold))
                prompt(question.prompt)
                    .font(.headline)

                ForEach(question.choices.indices, id: \.self) { choice in
                    Button {
                        submit(choice, for: question)
                    } label: {
                        HStack {
                            choiceText(question.choices[choice])
                            Spacer()
                            if answer != nil && choice == question.correctIndex {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(palette.accent)
                            } else if answer == choice {
                                Image(systemName: "xmark.circle")
                                    .foregroundStyle(palette.warning)
                            }
                        }
                        .padding(12)
                        .frame(minHeight: 48)
                        .background(palette.key, in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .disabled(answer != nil)
                }
                if let answer {
                    Text(answer == question.correctIndex ? "quiz.correct" : "quiz.incorrect")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(answer == question.correctIndex ? palette.accent : palette.warning)
                    if saveFailed {
                        Text("quiz.saveFailed").foregroundStyle(palette.warning)
                    }
                    Button("quiz.next") {
                        index += 1
                        self.answer = nil
                        saveFailed = false
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(saving)
                }
            }
            .blueprintPanel(palette)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Label("quiz.finished", systemImage: "checkmark.circle")
                    .font(.title2.weight(.semibold))
                Text("quiz.score \(totalCorrect) \(questions.count)")
            }
            .blueprintPanel(palette)
        }
    }

    private func submit(_ choice: Int, for question: VariantQuestion) {
        guard answer == nil else { return }
        answer = choice
        let correct = choice == question.correctIndex
        if correct { totalCorrect += 1 }
        let index = index
        saving = true
        Task {
            do {
                try await onGrade(index, question, correct)
            } catch {
                saveFailed = true
            }
            saving = false
        }
    }

    private func prompt(_ prompt: VariantQuestion.Prompt) -> Text {
        switch prompt {
        case .coefficient(let formula):
            Text("quiz.coefficient \(formula)")
        case .amount(let reactant, let moles, let product):
            Text("quiz.amount \(moles.formatted(.number)) \(reactant) \(product)")
        case .product:
            Text("quiz.product")
        case .solid:
            Text("quiz.solid")
        }
    }

    private func choiceText(_ choice: VariantQuestion.Choice) -> Text {
        if let quantity = choice.quantity {
            return Text(quantity.formatted(.number.precision(.significantDigits(1...6))) + " mol")
        }
        return Text(verbatim: choice.display)
    }
}

struct ElementaMistakesView: View {
    let store: MistakeQueueStore
    let isPro: Bool
    let palette: BlueprintPalette
    let openReview: ([QuizMistake]) -> Void
    let showPro: () -> Void
    @State private var mistakes: [QuizMistake] = []
    @State private var loadFailed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if loadFailed {
                Text("quiz.loadFailed")
                    .foregroundStyle(palette.warning)
            } else if mistakes.isEmpty {
                ContentUnavailableView("quiz.emptyMistakes", systemImage: "tray")
            } else {
                let displayed = isPro ? mistakes : Array(mistakes.prefix(3))
                ForEach(displayed) { item in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(verbatim: item.question.equation)
                            .font(.system(.subheadline, design: .monospaced))
                        Text(item.dueAt, format: .dateTime.month().day().hour().minute())
                            .font(.caption)
                            .foregroundStyle(palette.muted)
                    }
                    .blueprintPanel(palette)
                }
                if isPro {
                    let due = mistakes.filter { $0.dueAt <= .now }
                    Button("quiz.reviewDue", systemImage: "arrow.clockwise") {
                        openReview(due)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(due.isEmpty)
                }
            }
            if !isPro {
                Button("quiz.unlockReview", systemImage: "lock", action: showPro)
                    .buttonStyle(.bordered)
            }
        }
        .task {
            do { mistakes = Array(try await store.all().reversed()) }
            catch { loadFailed = true }
        }
    }
}
