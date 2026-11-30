import AtlasGoCore
import SwiftUI

struct AtlasFlagPracticeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var questions = Self.makeQuestions()
    @State private var index = 0
    @State private var choice: AtlasCatalogEntry?
    @State private var correctCount = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if questions.isEmpty {
                    ContentUnavailableView("Flags unavailable", systemImage: "flag")
                } else if questions.indices.contains(index) {
                    let question = questions[index]
                    Text("Question \(index + 1) of \(questions.count)")
                        .font(.subheadline.monospacedDigit())
                    Text(verbatim: question.target.flag ?? "")
                        .font(.system(size: 66))
                        .accessibilityHidden(true)
                    Text("Which country uses this flag?")
                        .font(.title2.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    ForEach(question.choices) { option in
                        Button {
                            choice = option
                            if option == question.target { correctCount += 1 }
                        } label: {
                            HStack {
                                Text(name(option))
                                Spacer()
                                if choice != nil && option == question.target {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(AtlasPalette.emerald)
                                } else if choice == option {
                                    Image(systemName: "xmark.circle").foregroundStyle(AtlasPalette.brick)
                                }
                            }
                            .frame(minHeight: 44)
                            .padding(.horizontal, 10)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .disabled(choice != nil)
                        .accessibilityIdentifier("atlas.flag.choice." + option.id)
                    }
                    if let choice {
                        Text(choice == question.target ? "Correct" : "Answer: \(name(question.target))")
                        Button("Next question") {
                            index += 1
                            self.choice = nil
                        }
                        .buttonStyle(AtlasActionStyle())
                    }
                } else {
                    Text("Round complete")
                        .font(.title2.weight(.semibold))
                    Text("\(correctCount) of \(questions.count) identified")
                    Button("Practice again") {
                        questions = Self.makeQuestions()
                        choice = nil
                        index = 0
                        correctCount = 0
                    }
                    .buttonStyle(AtlasActionStyle())
                }
            }
            .padding(20)
            .frame(maxWidth: 520, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(AtlasPalette.ink)
        .background(AtlasPalette.paper)
        .navigationTitle("Flags")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
    }

    private static func makeQuestions() -> [FlagQuestion] {
        var random = SystemRandomNumberGenerator()
        return FlagQuiz.questions(from: AtlasCatalog.countries, count: 5, using: &random)
    }

    private func name(_ country: AtlasCatalogEntry) -> String {
        locale.language.languageCode?.identifier == "zh" ? country.chinese : country.english
    }
}
