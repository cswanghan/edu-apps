import EduStore
import SwiftUI

struct ElementaPurchaseView: View {
    static let productID = "com.hanwang.elementa.pro.lifetime"

    let store: EntitlementManager
    let palette: BlueprintPalette
    @State private var notice: LocalizedStringKey?
    @State private var loading = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("store.pro").font(.largeTitle.weight(.semibold))
            Label("store.stepBenefit", systemImage: "tablecells")
            Label("store.matrixBenefit", systemImage: "square.grid.3x3")
            Label("store.quizBenefit", systemImage: "list.bullet.rectangle.portrait")

            if store.snapshot.isPro {
                Label("store.active", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(palette.accent)
            } else if let product = store.products.first(where: { $0.id == Self.productID }) {
                Button("store.buy \(product.displayPrice)") {
                    Task { await purchase() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(store.isBusy || loading)
                .accessibilityIdentifier("elementaBuy")
            } else if loading {
                ProgressView()
            } else {
                Button("store.retry") { Task { await load() } }
                    .buttonStyle(.bordered)
            }

            Button("store.restore") { Task { await restore() } }
                .disabled(store.isBusy)
                .accessibilityIdentifier("elementaRestore")

            if let notice {
                Text(notice).foregroundStyle(palette.muted).font(.footnote)
            }
        }
        .blueprintPanel(palette)
        .task { await load() }
    }

    private func load() async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        do {
            try await store.loadProducts()
            notice = store.products.isEmpty ? "store.unavailable" : nil
        } catch {
            notice = "store.unavailable"
        }
    }

    private func purchase() async {
        do {
            switch try await store.purchase(Self.productID) {
            case .purchased: notice = "store.active"
            case .pending: notice = "store.pending"
            case .cancelled: notice = nil
            }
        } catch {
            notice = "store.failed"
        }
    }

    private func restore() async {
        do {
            try await store.restorePurchases()
            notice = store.snapshot.isPro ? "store.active" : "store.none"
        } catch {
            notice = "store.failed"
        }
    }
}
