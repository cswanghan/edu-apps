import EduStore
import SwiftUI

struct PhonixSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    let purchases: EntitlementManager
    @State private var showsPurchase = false

    var body: some View {
        NavigationStack {
            Form {
                Button("phonix.purchase.title") { showsPurchase = true }
                let fragment = locale.language.languageCode?.identifier == "zh" ? "" : "#english"
                if let privacy = URL(string: "https://eduapps-support.pages.dev/phonix/privacy" + fragment),
                   let support = URL(string: "https://eduapps-support.pages.dev/phonix/" + fragment) {
                    Link("phonix.privacy", destination: privacy)
                    Link("phonix.support", destination: support)
                }
                if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                   let notice = try? String(contentsOf: url, encoding: .utf8) {
                    NavigationLink("phonix.notices") {
                        ScrollView {
                            Text(notice)
                                .frame(maxWidth: 680, alignment: .leading)
                                .padding(22)
                                .frame(maxWidth: .infinity)
                        }
                        .navigationTitle("phonix.notices")
                        .navigationBarTitleDisplayMode(.inline)
                    }
                }
            }
            .navigationTitle("phonix.appSettings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("phonix.close") { dismiss() } }
            .sheet(isPresented: $showsPurchase) { PhonixPurchaseView(purchases: purchases) }
        }
    }
}

struct PhonixPurchaseView: View {
    static let productID = "com.hanwang.phonix.pro.lifetime"

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    let purchases: EntitlementManager
    @State private var status: LocalizedStringKey?
    @State private var loaded = false

    private var palette: PhonixPalette { PhonixPalette(scheme: scheme) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("phonix.purchase.scope")
                        .font(.title3.weight(.semibold))
                    if purchases.snapshot.isPro {
                        Label("phonix.purchase.active", systemImage: "checkmark.circle")
                            .foregroundStyle(palette.jade)
                    } else if let product = purchases.products.first(where: { $0.id == Self.productID }) {
                        Button {
                            Task { await purchase() }
                        } label: {
                            Text("phonix.purchase.unlock \(product.displayPrice)")
                        }
                        .buttonStyle(PhonixPrimaryButton(palette: palette))
                        .disabled(purchases.isBusy)
                    } else if loaded {
                        Text("phonix.purchase.unavailable")
                        Button("phonix.purchase.retry") { Task { await load() } }
                            .frame(minHeight: 44)
                    } else {
                        ProgressView()
                    }
                    Button("phonix.purchase.restore") { Task { await restore() } }
                        .frame(minHeight: 44)
                        .disabled(purchases.isBusy)
                    if let status { Text(status).foregroundStyle(palette.secondary) }
                }
                .frame(maxWidth: 540, alignment: .leading)
                .padding(22)
                .frame(maxWidth: .infinity)
            }
            .background(palette.canvas)
            .foregroundStyle(palette.ink)
            .tint(palette.indigo)
            .navigationTitle("phonix.purchase.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("phonix.close") { dismiss() } }
            .task { await load() }
        }
    }

    private func load() async {
        loaded = false
        try? await purchases.loadProducts()
        loaded = true
    }

    private func purchase() async {
        status = nil
        do {
            switch try await purchases.purchase(Self.productID) {
            case .purchased:
                if purchases.snapshot.isPro { dismiss() } else { status = "phonix.purchase.pending" }
            case .pending: status = "phonix.purchase.pending"
            case .cancelled: break
            }
        } catch {
            status = "phonix.purchase.error"
        }
    }

    private func restore() async {
        status = nil
        do {
            try await purchases.restorePurchases()
            if purchases.snapshot.isPro { dismiss() } else { status = "phonix.purchase.none" }
        } catch {
            status = "phonix.purchase.error"
        }
    }
}
