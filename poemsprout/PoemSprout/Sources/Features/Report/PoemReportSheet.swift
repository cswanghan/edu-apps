import EduStore
import PDFKit
import PoemSproutCore
import SwiftUI
import UniformTypeIdentifiers

struct PoemReportSheet: View {
    let report: WeeklyPoemReport
    let theme: SongPaper
    let store: EntitlementManager
    var membershipOnly = false

    private enum ParentAction: String, Identifiable {
        case export
        case products
        case restore
        case privacy
        case terms

        var id: Self { self }
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL
    @State private var pending: ParentAction?
    @State private var authorized: ParentAction?
    @State private var showingProducts = false
    @State private var exporting = false
    @State private var document: ReportPDFFile?
    @State private var message: LocalizedStringKey?

    var body: some View {
        NavigationStack {
            Group {
                if membershipOnly || showingProducts {
                    products
                } else {
                    reportContents
                }
            }
            .navigationTitle(Text((membershipOnly || showingProducts) ? "poem.report.pro" : "poem.report.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("poem.done") {
                    if showingProducts { showingProducts = false } else { dismiss() }
                }
            }
        }
        .tint(theme.blue)
        .sheet(item: $pending, onDismiss: proceed) { action in
            PoemGuardianCheck {
                authorized = action
                pending = nil
            }
            .presentationDetents([.medium, .large])
        }
        .fileExporter(
            isPresented: $exporting, document: document, contentType: .pdf, defaultFilename: "PoemSprout-Weekly"
        ) { result in
            if case .failure = result { message = "poem.report.failed" }
        }
        .alert("poem.report.title", isPresented: Binding(
            get: { message != nil }, set: { if !$0 { message = nil } }
        )) {
            Button("poem.done", role: .cancel) {}
        } message: {
            if let message { Text(message) }
        }
    }

    private var reportContents: some View {
        List {
            Section {
                LabeledContent("poem.report.new", value: "\(report.newPoems)")
                LabeledContent("poem.report.reviews", value: "\(report.reviews)")
                LabeledContent("poem.report.streak", value: "\(report.streak)")
            }
            if report.entries.isEmpty {
                Text("poem.report.empty").foregroundStyle(theme.secondary)
            } else {
                ForEach(report.entries) { entry in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(entry.title).font(.system(.headline, design: .serif))
                        if let due = entry.nextDue {
                            Text("poem.review.next \(due.formatted(date: .abbreviated, time: .shortened))")
                                .font(.subheadline)
                                .foregroundStyle(theme.secondary)
                        }
                    }
                }
            }
            Section {
                if store.snapshot.isPro {
                    Button("poem.report.export", systemImage: "square.and.arrow.up") { pending = .export }
                } else {
                    Button("poem.report.pro", systemImage: "lock") { pending = .products }
                }
                Button("poem.report.restore") { pending = .restore }
                    .disabled(store.isBusy)
            }
        }
    }

    private var products: some View {
        List {
            Text("poem.report.proDescription").foregroundStyle(theme.secondary)
            Text("poem.membership.renewal").font(.footnote).foregroundStyle(theme.secondary)
            ForEach(store.products) { product in
                Button {
                    Task { await purchase(product.id) }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(product.name)
                            let cadence: LocalizedStringKey = product.id.hasSuffix(".monthly") ? "poem.membership.monthly" :
                                product.id.hasSuffix(".yearly") ? "poem.membership.yearly" : "poem.membership.lifetime"
                            Text(cadence).font(.caption).foregroundStyle(theme.secondary)
                        }
                        Spacer()
                        Text(product.displayPrice)
                            .monospacedDigit()
                    }
                }
                .disabled(store.isBusy)
                .accessibilityIdentifier("poem.purchase." + product.id)
            }
            if store.products.isEmpty {
                Text("poem.report.productUnavailable").foregroundStyle(theme.secondary)
            }
            Section {
                if membershipOnly { Button("poem.report.restore") { pending = .restore } }
                Button("Privacy policy") { pending = .privacy }
                Button("Terms of use") { pending = .terms }
            }
        }
        .task { try? await store.loadProducts() }
    }

    private func proceed() {
        guard let authorized else { return }
        self.authorized = nil
        switch authorized {
        case .products:
            showingProducts = true
        case .privacy, .terms:
            let page: PoemExternalPage = authorized == .privacy ? .privacy : .terms
            if let url = page.url(for: locale) { openURL(url) }
        case .restore:
            Task {
                do {
                    try await store.restorePurchases()
                    message = store.snapshot.isPro ? "poem.report.restored" : "poem.report.noPurchase"
                } catch {
                    message = "poem.report.failed"
                }
            }
        case .export:
            guard store.snapshot.isPro else { return }
            do {
                let data = try report.pdf(
                    title: String(localized: "poem.report.title"),
                    newLabel: String(localized: "poem.report.new"),
                    reviewsLabel: String(localized: "poem.report.reviews"),
                    streakLabel: String(localized: "poem.report.streak"),
                    emptyLabel: String(localized: "poem.report.empty")
                )
                document = ReportPDFFile(data: data)
                exporting = true
            } catch {
                message = "poem.report.failed"
            }
        }
    }

    private func purchase(_ id: String) async {
        do {
            switch try await store.purchase(id) {
            case .purchased:
                if membershipOnly { dismiss() } else { showingProducts = false }
            case .pending: message = "poem.report.pending"
            case .cancelled: break
            }
        } catch {
            message = "poem.report.failed"
        }
    }
}

struct PoemGuardianCheck: View {
    let allow: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var first = Int.random(in: 2...9)
    @State private var second = Int.random(in: 2...9)
    @State private var answer = ""
    @State private var incorrect = false

    var body: some View {
        NavigationStack {
            Form {
                Text("poem.parent.prompt")
                TextField("\(first) × \(second) =", text: $answer)
                    .keyboardType(.numberPad)
                    .accessibilityIdentifier("poem.guardian.answer")
                if incorrect { Text("poem.parent.retry").foregroundStyle(.secondary) }
                Button("poem.parent.continue") {
                    if Int(answer.trimmingCharacters(in: .whitespacesAndNewlines)) == first * second {
                        allow()
                    } else {
                        incorrect = true
                        first = .random(in: 2...9)
                        second = .random(in: 2...9)
                        answer = ""
                    }
                }
                .disabled(answer.isEmpty)
            }
            .navigationTitle("poem.parent.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("poem.done", role: .cancel) { dismiss() } }
        }
    }
}

private struct ReportPDFFile: FileDocument {
    static let readableContentTypes: [UTType] = [.pdf]
    let data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.init(data: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
