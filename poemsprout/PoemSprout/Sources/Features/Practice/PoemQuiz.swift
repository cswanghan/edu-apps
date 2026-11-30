import PoemSproutCore
import SwiftUI

struct PoemQuiz: View {
    @Environment(\.dismiss) private var dismiss
    @State private var choice: String?
    let poem: Poem
    let theme: SongPaper
    let didFinish: () -> Void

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
                            if isCorrect { didFinish() }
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
                        .accessibilityAddTraits(choice == option ? .isSelected : [])
                    }
                    if choice != nil {
                        Text(isCorrect ? "poem.correct" : "poem.retry")
                            .foregroundStyle(theme.blue)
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
        }
    }
}
