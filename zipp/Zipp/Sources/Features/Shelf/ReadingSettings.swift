import SwiftUI

struct ReadingSettings: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var theme: ReadingTheme

    var body: some View {
        NavigationStack {
            Form {
                Picker("zipp.theme", selection: $theme) {
                    ForEach(ReadingTheme.allCases) { theme in
                        Text(theme.label).tag(theme)
                    }
                }
                if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                   let notice = try? String(contentsOf: url, encoding: .utf8) {
                    NavigationLink("zipp.notices") {
                        ScrollView { Text(notice).frame(maxWidth: 640).padding() }
                            .navigationTitle("zipp.notices")
                    }
                }
            }
            .navigationTitle("zipp.settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("zipp.done") { dismiss() } }
        }
    }
}
