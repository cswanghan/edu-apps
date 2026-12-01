import PoemSproutCore
import SwiftUI

struct PoemQuiz: View {
    @Environment(\.dismiss) private var dismiss
    @State private var choice: String?
    @State private var mistakes = 0
    @State private var nextReview: Date?
    @State private var saveFailed = false
    let poem: Poem
    let theme: SongPaper
    let didFinish: (Int) throws -> Date

    private var isCorrect: Bool { choice.map(poem.question.accepts) == true }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(poem.question.prompt)
                        .font(.system(.title2, design: .serif).weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    ForEach(poem.question.options, id: \.self) { option in
                        Button {
                            choice = option
                            if isCorrect {
                                do {
                                    nextReview = try didFinish(mistakes)
                                } catch {
                                    saveFailed = true
                                }
                            } else {
                                mistakes += 1
                            }
                        } label: {
                            HStack {
                                Text(option).font(.title3)
                                Spacer()
                                if choice == option {
                                    Image(systemName: isCorrect ? "checkmark" : "arrow.counterclockwise")
                                }
                            }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 48)
                            .background(choice == option ? theme.highlight : theme.paper)
                            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(theme.line) }
                        }
                        .buttonStyle(.plain)
                        .disabled(nextReview != nil)
                        .accessibilityAddTraits(choice == option ? .isSelected : [])
                        .accessibilityIdentifier("poem.quiz.option." + option)
                    }
                    if choice != nil {
                        Text(isCorrect ? "poem.correct" : "poem.retry")
                            .foregroundStyle(theme.blue)
                    }
                    if let nextReview {
                        Text("poem.review.next \(nextReview.formatted(date: .abbreviated, time: .shortened))")
                            .font(.subheadline)
                            .foregroundStyle(theme.secondary)
                    }
                }
                .frame(maxWidth: 560)
                .padding(22)
                .frame(maxWidth: .infinity)
            }
            .foregroundStyle(theme.ink)
            .background(theme.canvas)
            .navigationTitle("poem.practice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("poem.done") { dismiss() } }
            .alert("poem.study.saveError", isPresented: $saveFailed) {
                Button("poem.done", role: .cancel) {}
            }
        }
    }
}
