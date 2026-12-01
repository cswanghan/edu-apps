import EduStore
import SwiftUI

struct CardMembershipView: View {
    let store: EntitlementManager

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.locale) private var locale
    @State private var message: LocalizedStringKey?
    private var theme: SwissTheme { SwissTheme(isDark: colorScheme == .dark) }

    var body: some View {
        List {
            Section {
                Text("cardseq.pro.benefits")
                if store.snapshot.isPro {
                    Label("cardseq.pro.active", systemImage: "checkmark")
                } else {
                    ForEach(store.products) { product in
                        Button {
                            Task { await purchase(product.id) }
                        } label: {
                            HStack {
                                Text(term(for: product.id))
                                Spacer()
                                Text(verbatim: product.displayPrice).monospacedDigit()
                            }
                            .frame(minHeight: 44)
                        }
                        .disabled(store.isBusy)
                    }
                    if store.products.isEmpty {
                        Text("cardseq.pro.unavailable").foregroundStyle(theme.secondary)
                        Button("cardseq.pro.reload") { Task { await load() } }
                    }
                }
            } footer: {
                Text("cardseq.pro.renewal")
            }
            Section {
                Button("cardseq.pro.restore") {
                    Task {
                        do {
                            try await store.restorePurchases()
                            message = store.snapshot.isPro ? "cardseq.pro.restored" : "cardseq.pro.none"
                        } catch {
                            message = "cardseq.pro.failed"
                        }
                    }
                }
                .disabled(store.isBusy)
                if let message { Text(message).accessibilityAddTraits(.updatesFrequently) }
            }
            Section {
                if let url = URL(string: "https://eduapps-support.pages.dev/cardseq/privacy" + (locale.language.languageCode?.identifier == "en" ? "#english" : "")) {
                    Link("Privacy policy", destination: url)
                }
                if let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
                    Link("cardseq.pro.terms", destination: terms)
                }
            }
        }
        .tint(theme.ink)
        .navigationTitle("CardSeq Pro")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func term(for id: String) -> LocalizedStringKey {
        if id.hasSuffix(".monthly") { return "cardseq.pro.monthly" }
        if id.hasSuffix(".yearly") { return "cardseq.pro.yearly" }
        return "cardseq.pro.lifetime"
    }

    private func load() async {
        do {
            try await store.loadProducts()
        } catch {
            message = "cardseq.pro.unavailable"
        }
    }

    private func purchase(_ id: String) async {
        do {
            switch try await store.purchase(id) {
            case .purchased: message = "cardseq.pro.active"
            case .pending: message = "cardseq.pro.pending"
            case .cancelled: break
            }
        } catch {
            message = "cardseq.pro.failed"
        }
    }
}
