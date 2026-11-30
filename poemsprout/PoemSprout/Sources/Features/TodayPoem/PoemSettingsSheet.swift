import SwiftUI

struct PoemSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL
    @State private var requestedPage: PoemExternalPage?
    @State private var approvedURL: URL?

    var body: some View {
        NavigationStack {
            List {
                Button("Privacy policy") { requestedPage = .privacy }
                Button("Technical support") { requestedPage = .support }
                if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                   let notice = try? String(contentsOf: url, encoding: .utf8) {
                    NavigationLink("poem.notices") {
                        ScrollView { Text(notice).padding() }
                            .navigationTitle("poem.notices")
                    }
                }
            }
            .navigationTitle("poem.settings")
            .toolbar { Button("poem.done") { dismiss() } }
        }
        .sheet(item: $requestedPage, onDismiss: openApprovedPage) { page in
            PoemGuardianCheck {
                approvedURL = page.url(for: locale)
                requestedPage = nil
            }
            .presentationDetents([.medium, .large])
        }
    }

    private func openApprovedPage() {
        guard let url = approvedURL else { return }
        approvedURL = nil
        openURL(url)
    }
}

enum PoemExternalPage: String, Identifiable {
    case privacy
    case support = ""
    case terms

    var id: Self { self }

    func url(for locale: Locale) -> URL? {
        if self == .terms {
            return URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")
        }
        let language = locale.language.languageCode?.identifier == "zh" ? "" : "#english"
        return URL(string: "https://eduapps-support.pages.dev/poemsprout/" + rawValue + language)
    }
}
