import CardSeqCore
import SwiftUI
import UniformTypeIdentifiers

struct CardExchangeView: View {
    let store: IndexStore
    let theme: SwissTheme
    @State private var showingMembership = false
    @State var deck: CardDeck

    @State private var reading = false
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
                Button("cardseq.exchange.import", systemImage: "square.and.arrow.down") { reading = true }
                if let imported {
                    Text("cardseq.exchange.imported \(imported)").foregroundStyle(theme.secondary)
                }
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
        .fileImporter(isPresented: $reading, allowedContentTypes: [.json, .commaSeparatedText]) { result in
            do {
                let url = try result.get()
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

    private func prepare(_ format: CardExchangeFormat) {
        do {
            document = ExchangeFile(data: try CardExchange.encode(store.library, format: format, csvDeck: deck))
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
