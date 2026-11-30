import EduStore
import SwiftUI

struct PracticePassView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    let purchases: EntitlementManager
    @State private var feedback: LocalizedStringKey?
    @State private var loaded = false

    static let catalog: [StoreProductDescriptor] = [
        .init(id: "com.hanwang.earscape.pro.monthly", kind: .subscriptionMonthly, grantsPro: true),
        .init(id: "com.hanwang.earscape.pro.yearly", kind: .subscriptionYearly, grantsPro: true),
        .init(id: "com.hanwang.earscape.pro.lifetime", kind: .lifetime, grantsPro: true),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    Text("ears.pass.scope")
                    if purchases.products.isEmpty {
                        if loaded {
                            Text("ears.pass.unavailable")
                            Button("ears.pass.retry") { Task { await reload() } }
                                .frame(minHeight: 44)
                        } else {
                            ProgressView()
                        }
                    }
                    ForEach(Self.catalog, id: \.id) { descriptor in
                        if let product = purchases.products.first(where: { $0.id == descriptor.id }) {
                            Button {
                                Task { await buy(product.id) }
                            } label: {
                                HStack {
                                    Text(product.name)
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 3) {
                                        Text(product.displayPrice)
                                            .monospacedDigit()
                                            .foregroundStyle(EarscapeConsole.amber)
                                        Text(LocalizedStringKey("ears.pass.price." + descriptor.kind.rawValue))
                                            .font(.footnote)
                                    }
                                }
                                .padding(14)
                                .modifier(ConsolePanel())
                            }
                            .buttonStyle(.plain)
                            .disabled(purchases.isBusy)
                        }
                    }
                    Text("ears.pass.renewal")
                        .font(.footnote)
                        .foregroundStyle(EarscapeConsole.muted)
                    Button("ears.pass.restore") { Task { await restore() } }
                        .frame(minHeight: 44)
                        .disabled(purchases.isBusy)
                    if let privacy = EarscapeHelpPage.privacy.url(for: locale) {
                        Link("Privacy policy", destination: privacy).frame(minHeight: 44)
                    }
                    if let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
                        Link("ears.pass.terms", destination: terms).frame(minHeight: 44)
                    }
                    if let feedback { Text(feedback).foregroundStyle(EarscapeConsole.muted) }
                }
                .frame(maxWidth: 600)
                .padding(22)
                .frame(maxWidth: .infinity)
            }
            .background(EarscapeConsole.walnut.ignoresSafeArea())
            .foregroundStyle(EarscapeConsole.ivory)
            .tint(EarscapeConsole.amber)
            .navigationTitle("ears.pass.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("ears.done") { dismiss() } }
            .task { await reload() }
        }
    }

    private func reload() async {
        loaded = false
        try? await purchases.loadProducts()
        loaded = true
    }

    private func buy(_ id: String) async {
        feedback = nil
        do {
            switch try await purchases.purchase(id) {
            case .purchased:
                if purchases.snapshot.isPro { dismiss() } else { feedback = "ears.pass.pending" }
            case .pending: feedback = "ears.pass.pending"
            case .cancelled: break
            }
        } catch {
            feedback = "ears.pass.error"
        }
    }

    private func restore() async {
        feedback = nil
        do {
            try await purchases.restorePurchases()
            if purchases.snapshot.isPro { dismiss() } else { feedback = "ears.pass.none" }
        } catch {
            feedback = "ears.pass.error"
        }
    }
}

enum EarscapeHelpPage: String {
    case privacy
    case support = ""

    func url(for locale: Locale) -> URL? {
        let language = locale.language.languageCode?.identifier == "zh" ? "" : "#english"
        return URL(string: "https://eduapps-support.pages.dev/earscape/" + rawValue + language)
    }
}
