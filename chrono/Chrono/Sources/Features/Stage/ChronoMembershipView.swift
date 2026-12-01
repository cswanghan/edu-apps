import EduStore
import SwiftUI

struct ChronoMembershipView: View {
    static let catalog: [StoreProductDescriptor] = [
        .init(id: "com.hanwang.chrono.pro.lifetime", kind: .lifetime, grantsPro: true),
        .init(id: "com.hanwang.chrono.pro.yearly", kind: .subscriptionYearly, grantsPro: true),
        .init(id: "com.hanwang.chrono.pro.monthly", kind: .subscriptionMonthly, grantsPro: true),
    ]

    let store: EntitlementManager
    @Environment(\.locale) private var locale
    @State private var message: LocalizedStringKey?

    var body: some View {
        List {
            Section {
                Text("chrono.pro.benefits")
                if store.snapshot.isPro {
                    Label("chrono.pro.active", systemImage: "checkmark.circle")
                } else if store.products.isEmpty {
                    Text("chrono.pro.unavailable")
                    Button("chrono.pro.reload") { Task { await load() } }
                } else {
                    ForEach(store.products) { product in
                        Button {
                            Task { await buy(product.id) }
                        } label: {
                            HStack {
                                Text(term(for: product.id))
                                Spacer()
                                Text(verbatim: product.displayPrice).monospacedDigit()
                            }
                            .frame(minHeight: 44)
                            .accessibilityIdentifier(product.id)
                        }
                        .disabled(store.isBusy)
                    }
                }
            } footer: {
                Text("chrono.pro.renewal")
            }
            Section {
                Button("chrono.pro.restore") {
                    Task {
                        do {
                            try await store.restorePurchases()
                            message = store.snapshot.isPro ? "chrono.pro.restored" : "chrono.pro.none"
                        } catch {
                            message = "chrono.pro.failed"
                        }
                    }
                }
                .disabled(store.isBusy)
                if let message { Text(message).accessibilityAddTraits(.updatesFrequently) }
            }
            Section {
                let anchor = locale.language.languageCode?.identifier == "zh" ? "" : "#english"
                if let privacy = URL(string: "https://eduapps-support.pages.dev/chrono/privacy" + anchor) {
                    Link("Privacy policy", destination: privacy)
                }
                if let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
                    Link("chrono.pro.terms", destination: terms)
                }
            }
        }
        .navigationTitle("Chrono Pro")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func term(for id: String) -> LocalizedStringKey {
        if id.hasSuffix(".monthly") { return "chrono.pro.monthly" }
        if id.hasSuffix(".yearly") { return "chrono.pro.yearly" }
        return "chrono.pro.lifetime"
    }

    private func load() async {
        do {
            try await store.loadProducts()
            message = nil
        } catch {
            message = "chrono.pro.unavailable"
        }
    }

    private func buy(_ id: String) async {
        do {
            switch try await store.purchase(id) {
            case .purchased: message = nil
            case .pending: message = "chrono.pro.pending"
            case .cancelled: break
            }
        } catch {
            message = "chrono.pro.failed"
        }
    }
}
