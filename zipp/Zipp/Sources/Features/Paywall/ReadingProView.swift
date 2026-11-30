import EduStore
import SwiftUI

struct ReadingProView: View {
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    let purchases: EntitlementManager
    @State private var didLoad = false
    @State private var purchaseStatus: LocalizedStringKey?

    var body: some View {
        NavigationStack {
            List {
                Section("zipp.pro.benefits") {
                    Label("zipp.pro.library", systemImage: "books.vertical")
                    Label("zipp.pro.import", systemImage: "doc.badge.plus")
                    Label("zipp.pro.speed", systemImage: "speedometer")
                    Label("zipp.pro.history", systemImage: "chart.line.uptrend.xyaxis")
                }
                Section("zipp.pro.options") {
                    if purchases.products.isEmpty {
                        if didLoad {
                            Text("zipp.pro.unavailable")
                            Button("zipp.pro.retry") { Task { await load() } }
                        } else {
                            ProgressView()
                        }
                    }
                    ForEach(Self.orderedIDs, id: \.self) { identifier in
                        if let product = purchases.products.first(where: { $0.id == identifier }) {
                            Button {
                                Task { await buy(product.id) }
                            } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(alignment: .firstTextBaseline) {
                                        Text(product.name)
                                        Spacer()
                                        Text(product.displayPrice).monospacedDigit()
                                    }
                                    Text(product.description)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .disabled(purchases.isBusy)
                        }
                    }
                }
                Section {
                    Button("zipp.pro.restore") { Task { await restore() } }
                        .disabled(purchases.isBusy)
                    if let privacy = ZippHelpPage.privacy.url(for: locale) {
                        Link("Privacy policy", destination: privacy)
                    }
                    if let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
                        Link("zipp.pro.terms", destination: terms)
                    }
                    if let purchaseStatus {
                        Text(purchaseStatus)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("zipp.pro.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("zipp.done") { dismiss() } }
            .task { await load() }
        }
    }

    static let catalog: [StoreProductDescriptor] = [
        .init(id: "com.hanwang.zipp.pro.yearly", kind: .subscriptionYearly, grantsPro: true),
        .init(id: "com.hanwang.zipp.pro.monthly", kind: .subscriptionMonthly, grantsPro: true),
        .init(id: "com.hanwang.zipp.pro.lifetime", kind: .lifetime, grantsPro: true),
    ]

    private static let orderedIDs = catalog.map(\.id)

    private func load() async {
        didLoad = false
        try? await purchases.loadProducts()
        didLoad = true
    }

    private func buy(_ id: String) async {
        purchaseStatus = nil
        do {
            switch try await purchases.purchase(id) {
            case .purchased:
                if purchases.snapshot.isPro { dismiss() } else { purchaseStatus = "zipp.pro.pending" }
            case .pending:
                purchaseStatus = "zipp.pro.pending"
            case .cancelled:
                break
            }
        } catch {
            purchaseStatus = "zipp.pro.purchaseFailed"
        }
    }

    private func restore() async {
        purchaseStatus = nil
        do {
            try await purchases.restorePurchases()
            if purchases.snapshot.isPro { dismiss() } else { purchaseStatus = "zipp.pro.none" }
        } catch {
            purchaseStatus = "zipp.pro.restoreFailed"
        }
    }
}
