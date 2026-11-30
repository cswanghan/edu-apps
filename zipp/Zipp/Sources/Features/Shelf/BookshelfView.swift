import SwiftUI
import ZippCore

struct BookshelfView: View {
    @State private var selection: ReadingPassage?
    @State private var theme: ReadingTheme = .paper
    @State private var presentsSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("zipp.shelf")
                        .font(.largeTitle.bold())
                        .padding(.vertical, 24)
                        .accessibilityAddTraits(.isHeader)

                    ForEach(ReadingPassage.library) { passage in
                        Rectangle().fill(theme.rule).frame(height: 1)
                        Button {
                            selection = passage
                        } label: {
                            HStack(spacing: 20) {
                                VStack(alignment: .leading, spacing: 7) {
                                    Text(passage.title)
                                        .font(.title3.weight(.semibold))
                                    Text(passage.attribution)
                                        .font(.subheadline)
                                        .foregroundStyle(theme.secondary)
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.subheadline.weight(.medium))
                                    .accessibilityHidden(true)
                            }
                            .padding(.vertical, 19)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    Rectangle().fill(theme.rule).frame(height: 1)
                }
                .frame(maxWidth: 640)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity)
            }
            .background(theme.canvas)
            .foregroundStyle(theme.ink)
            .navigationTitle("app.name")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("zipp.settings", systemImage: "textformat.size") { presentsSettings = true }
                }
            }
            .toolbarBackground(theme.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .preferredColorScheme(theme == .dark ? .dark : .light)
            .fullScreenCover(item: $selection) { passage in
                ReadingStage(passage: passage, theme: $theme)
            }
            .sheet(isPresented: $presentsSettings) {
                ReadingSettings(theme: $theme)
            }
        }
    }
}
