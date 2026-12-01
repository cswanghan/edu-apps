import CardSeqCore
import SwiftUI
import UniformTypeIdentifiers

struct CardExchangeView: View {
    private enum ImportKind {
        case exchange, pack

        var allowedTypes: [UTType] {
            switch self {
            case .exchange: [.json, .commaSeparatedText]
            case .pack: [UTType(importedAs: "com.hanwang.cardseq.apkg", conformingTo: .zip)]
            }
        }
    }

    private struct PackPreview {
        let name: String
        let data: APKGImport
    }

    let store: IndexStore
    let theme: SwissTheme
    @State private var showingMembership = false
    @State var deck: CardDeck

    @State private var reading = false
    @State private var importKind = ImportKind.exchange
    @State private var scan: Task<Void, Never>?
    @State private var preview: PackPreview?
    @State private var keepSpacing = false
    @State private var exporting = false
    @State private var document: ExchangeFile?
    @State private var contentType: UTType = .json
    @State private var imported: Int?
    @State private var failure: LocalizedStringKey?

    var body: some View {
        List {
            Section {
                Picker("cardseq.decks.csv", selection: $deck) {
                    ForEach(store.library.decks, id: \.self) { option in
                        CardDeckTitle(deck: option).tag(option)
                    }
                }
                Button("cardseq.exchange.import", systemImage: "square.and.arrow.down") { choose(.exchange) }
                    .disabled(scan != nil)
                if let imported {
                    Text("cardseq.exchange.imported \(imported)").foregroundStyle(theme.secondary)
                }
            }
            Section {
                Button("cardseq.apkg.choose", systemImage: "archivebox") { choose(.pack) }
                    .disabled(scan != nil)
                if scan != nil {
                    ProgressView("cardseq.apkg.reading")
                    Button("cardseq.apkg.cancel", role: .cancel) { scan?.cancel() }
                }
                if let preview {
                    packSummary(preview)
                }
            } footer: {
                Text("cardseq.apkg.help")
            }
            Section {
                Button("cardseq.exchange.csv", systemImage: "tablecells") { prepare(.csv) }
                Button("cardseq.exchange.json", systemImage: "doc.text") { prepare(.json) }
            }
        }
        .tint(theme.ink)
        .sheet(isPresented: $showingMembership) { NavigationStack { CardMembershipView(store: store.entitlements) } }
        .navigationTitle("cardseq.exchange")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $reading, allowedContentTypes: importKind.allowedTypes) { result in
            do {
                let url = try result.get()
                if importKind == .pack {
                    scanPack(url)
                    return
                }
                let acquired = url.startAccessingSecurityScopedResource()
                defer { if acquired { url.stopAccessingSecurityScopedResource() } }
                let data = try Data(contentsOf: url, options: .mappedIfSafe)
                let format: CardExchangeFormat = url.pathExtension.lowercased() == "csv" ? .csv : .json
                imported = try store.importCards(data, format: format, csvDeck: deck)
            } catch CardLibraryError.capacityReached {
                showingMembership = true
            } catch {
                failure = "cardseq.exchange.failure"
            }
        }
        .onDisappear { scan?.cancel() }
        .fileExporter(
            isPresented: $exporting, document: document,
            contentType: contentType, defaultFilename: "CardSeq"
        ) { result in
            if case .failure = result { failure = "cardseq.exchange.failure" }
        }
        .alert("cardseq.exchange", isPresented: Binding(
            get: { failure != nil }, set: { if !$0 { failure = nil } }
        )) {
            Button("cardseq.ok", role: .cancel) {}
        } message: {
            if let failure { Text(failure) }
        }
    }

    private func choose(_ kind: ImportKind) {
        importKind = kind
        reading = true
    }

    @ViewBuilder private func packSummary(_ preview: PackPreview) -> some View {
        Text(preview.name).font(.headline)
        Text("cardseq.apkg.summary \(preview.data.deckPaths.count) \(preview.data.cardCount) \(preview.data.images.count)")
            .font(.system(.footnote, design: .monospaced))
            .foregroundStyle(theme.secondary)
        ForEach(Array(preview.data.deckPaths.prefix(4)), id: \.self) { name in
            Text(name.replacingOccurrences(of: "::", with: " › "))
                .font(.subheadline)
        }
        if preview.data.deckPaths.count > 4 {
            Text("cardseq.apkg.otherDecks \(preview.data.deckPaths.count - 4)")
                .font(.footnote)
        }
        if preview.data.skippedCount > 0 {
            Text("cardseq.apkg.skipped \(preview.data.skippedCount)")
                .foregroundStyle(theme.secondary)
        }
        if preview.data.restorableCount > 0 {
            Toggle("cardseq.apkg.keepSpacing", isOn: $keepSpacing)
            Text("cardseq.apkg.spacingDetail")
                .font(.footnote)
                .foregroundStyle(theme.secondary)
        }
        Button(store.entitlements.snapshot.isPro ? "cardseq.apkg.confirm" : "cardseq.apkg.unlock") {
            do {
                imported = try store.importPack(preview.data, keepSpacing: keepSpacing)
                self.preview = nil
            } catch CardLibraryError.capacityReached {
                showingMembership = true
            } catch {
                failure = "cardseq.exchange.failure"
            }
        }
        Button("cardseq.apkg.discard", role: .cancel) { self.preview = nil }
    }

    private func scanPack(_ url: URL) {
        preview = nil
        imported = nil
        keepSpacing = false
        let worker = Task.detached(priority: .userInitiated) {
            let acquired = url.startAccessingSecurityScopedResource()
            defer { if acquired { url.stopAccessingSecurityScopedResource() } }
            guard url.pathExtension.lowercased() == "apkg" else { throw APKGImportError.invalidArchive }
            return try APKGImporter.read(url)
        }
        scan = Task {
            defer { scan = nil }
            do {
                let ready = try await withTaskCancellationHandler {
                    try await worker.value
                } onCancel: {
                    worker.cancel()
                }
                try Task.checkCancellation()
                preview = PackPreview(name: url.lastPathComponent, data: ready)
            } catch is CancellationError {
                return
            } catch let issue as APKGImportError {
                switch issue {
                case .invalidArchive, .unsafeArchive: failure = "cardseq.apkg.invalid"
                case .unsupportedCollection, .unsupportedCompressedSchema: failure = "cardseq.apkg.unsupported"
                case .sizeLimit: failure = "cardseq.apkg.limit"
                case .noSupportedCards: failure = "cardseq.apkg.empty"
                }
            } catch {
                failure = "cardseq.exchange.failure"
            }
        }
    }

    private func prepare(_ format: CardExchangeFormat) {
        do {
            let media = format == .json ? try store.media.backup(for: store.library) : [:]
            document = ExchangeFile(data: try CardExchange.encode(store.library, format: format, csvDeck: deck, media: media))
            contentType = format == .csv ? .commaSeparatedText : .json
            exporting = true
        } catch {
            failure = "cardseq.exchange.failure"
        }
    }
}

private struct ExchangeFile: FileDocument {
    static let readableContentTypes: [UTType] = [.json, .commaSeparatedText]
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
