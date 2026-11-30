import EduStore
import InkHanziCore
import SwiftUI

struct InkSettingsSheet: View {
    let store: EntitlementManager
    let palette: InkPalette

    private enum ParentAction: Identifiable {
        case pro
        case restore
        case export

        var id: Self { self }
    }

    @State private var parentAction: ParentAction?
    @State private var showingPro = false
    @State private var message: LocalizedStringKey?
    @State private var archiveExport = false

    var body: some View {
        NavigationStack {
            if showingPro {
                purchaseOptions
            } else if archiveExport, let archive = HanziArchive.bundled {
                List {
                    ShareLink(item: archive.fileURL) { Text("ink.settings.data") }
                }
                .navigationTitle("ink.settings.arphic")
                .toolbar { Button("ink.close") { archiveExport = false } }
            } else {
                List {
                    Section("ink.settings.licenses") {
                        if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                           let notice = try? String(contentsOf: url, encoding: .utf8) {
                            NavigationLink("ink.settings.licenses") { licensePage(notice) }
                        }
                        if let license = HanziArchive.licenseText {
                            NavigationLink("ink.settings.arphic") { licensePage(license) }
                        }
                        if HanziArchive.bundled != nil {
                            Button("ink.settings.data") { parentAction = .export }
                        }
                    }
                    Section("ink.settings.purchases") {
                        if store.snapshot.isPro {
                            Text("ink.pro.active")
                        } else {
                            Button("ink.pro.title") { parentAction = .pro }
                        }
                        Button("ink.pro.restore") { parentAction = .restore }
                            .disabled(store.isBusy)
                    }
                }
                .navigationTitle("ink.settings")
            }
        }
        .tint(palette.cinnabar)
        .sheet(item: $parentAction) { action in
            InkParentGate {
                parentAction = nil
                switch action {
                case .pro: showingPro = true
                case .restore: Task { await restore() }
                case .export: archiveExport = true
                }
            }
            .presentationDetents([.medium, .large])
        }
        .alert("ink.settings.purchases", isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )) {
            Button("ink.ok", role: .cancel) {}
        } message: {
            if let message { Text(message) }
        }
    }

    private func licensePage(_ text: String) -> some View {
        ScrollView { Text(verbatim: text).frame(maxWidth: .infinity, alignment: .leading).padding() }
            .navigationTitle("ink.settings.licenses")
            .navigationBarTitleDisplayMode(.inline)
    }

    private var purchaseOptions: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("ink.pro.description").foregroundStyle(palette.secondary)
                ForEach(store.products) { product in
                    Button {
                        Task { await purchase(product.id) }
                    } label: {
                        HStack {
                            Text(product.name)
                            Spacer()
                            Text(product.displayPrice).monospacedDigit()
                        }
                    }
                    .buttonStyle(InkPrimaryButtonStyle(palette: palette))
                    .disabled(store.isBusy)
                }
                if store.products.isEmpty {
                    Text("ink.pro.unavailable").foregroundStyle(palette.secondary)
                }
                Button("ink.pro.restore") { Task { await restore() } }
                    .disabled(store.isBusy)
            }
            .padding(24)
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
        }
        .background(palette.canvas.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        .navigationTitle("ink.pro.title")
        .toolbar {
            Button("ink.close") { showingPro = false }
        }
        .task {
            do { try await store.loadProducts() } catch {}
        }
    }

    private func purchase(_ id: String) async {
        do {
            switch try await store.purchase(id) {
            case .purchased:
                showingPro = false
            case .pending:
                message = "ink.pro.pending"
            case .cancelled:
                break
            }
        } catch {
            message = "ink.pro.error"
        }
    }

    private func restore() async {
        do {
            try await store.restorePurchases()
            message = store.snapshot.isPro ? "ink.pro.active" : "ink.pro.noPurchase"
        } catch {
            message = "ink.pro.error"
        }
    }
}

struct InkParentGate: View {
    let allow: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var first = Int.random(in: 2...9)
    @State private var second = Int.random(in: 2...9)
    @State private var answer = ""
    @State private var wrong = false

    var body: some View {
        NavigationStack {
            Form {
                Text("ink.parent.instructions")
                TextField("\(first) × \(second) =", text: $answer)
                    .keyboardType(.numberPad)
                if wrong { Text("ink.parent.wrong").foregroundStyle(.secondary) }
                Button("ink.parent.continue") {
                    if Int(answer.trimmingCharacters(in: .whitespacesAndNewlines)) == first * second {
                        allow()
                    } else {
                        answer = ""
                        first = .random(in: 2...9)
                        second = .random(in: 2...9)
                        wrong = true
                    }
                }
                .disabled(answer.isEmpty)
            }
            .navigationTitle("ink.parent.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("ink.close", role: .cancel) { dismiss() } }
        }
    }
}
