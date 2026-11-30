import EduPDF
import InkHanziCore
import PDFKit
import SwiftUI
import UniformTypeIdentifiers

struct CopybookSheet: View {
    let lessons: [InkLesson]
    let canExport: Bool
    let didExport: () -> Void

    private enum Export: String, Identifiable {
        case save
        case print

        var id: Self { self }
    }

    @Environment(\.dismiss) private var dismiss
    @State private var grid: PDFGridStyle = .rice
    @State private var columns = 10
    @State private var parentAction: Export?
    @State private var authorizedAction: Export?
    @State private var saving = false
    @State private var failed = false

    var body: some View {
        let data = document
        NavigationStack {
            VStack(spacing: 12) {
                if let data {
                    InkPDFPreview(data: data)
                } else {
                    ContentUnavailableView("ink.pdf.error", systemImage: "doc.badge.ellipsis")
                }
                HStack {
                    Picker("ink.pdf.grid", selection: $grid) {
                        Text("ink.grid.square").tag(PDFGridStyle.field)
                        Text("ink.grid.diagonal").tag(PDFGridStyle.rice)
                    }
                    .pickerStyle(.segmented)
                    Picker("ink.pdf.columns", selection: $columns) {
                        ForEach([8, 10, 12], id: \.self) { count in
                            Text(count, format: .number).tag(count)
                        }
                    }
                    .pickerStyle(.menu)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { exportControls(disabled: data == nil) }
                    VStack(spacing: 12) { exportControls(disabled: data == nil) }
                }
                .buttonStyle(.bordered)
                if !canExport {
                    Text("ink.pdf.dailyLimit").font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .navigationTitle("ink.pdf.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("ink.close", role: .cancel) { dismiss() } }
        }
        .sheet(item: $parentAction, onDismiss: { continueAfterGate(data) }) { action in
            InkParentGate {
                authorizedAction = action
                parentAction = nil
            }
            .presentationDetents([.medium, .large])
        }
        .fileExporter(
            isPresented: $saving, document: data.map(InkPDFFile.init(data:)),
            contentType: .pdf, defaultFilename: "InkHanzi-Copybook"
        ) { outcome in
            switch outcome {
            case .success: didExport()
            case .failure: failed = true
            }
        }
        .alert("ink.pdf.error", isPresented: $failed) {
            Button("ink.ok", role: .cancel) {}
        }
    }

    private var document: Data? {
        try? CopybookPDF.render(
            lessons, title: String(localized: "ink.pdf.title"),
            nameLine: String(localized: "ink.pdf.nameLine"), dateLine: String(localized: "ink.pdf.dateLine"),
            grid: grid, columns: columns
        )
    }

    @ViewBuilder private func exportControls(disabled: Bool) -> some View {
        Button("ink.pdf.save", systemImage: "square.and.arrow.down") { parentAction = .save }
            .disabled(disabled || !canExport)
        Button("ink.pdf.print", systemImage: "printer") { parentAction = .print }
            .disabled(disabled || !canExport || !UIPrintInteractionController.isPrintingAvailable)
    }

    private func continueAfterGate(_ data: Data?) {
        guard let action = authorizedAction, let data, canExport else { return }
        authorizedAction = nil
        switch action {
        case .save:
            saving = true
        case .print:
            let printer = UIPrintInteractionController.shared
            let info = UIPrintInfo(dictionary: nil)
            info.jobName = String(localized: "ink.pdf.title")
            info.outputType = .general
            printer.printInfo = info
            printer.printingItem = data
            let completion: UIPrintInteractionController.CompletionHandler = { _, completed, error in
                if completed { didExport() }
                if error != nil { failed = true }
            }
            let presented: Bool
            if UIDevice.current.userInterfaceIdiom == .pad,
               let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
                   .flatMap(\.windows).first(where: \.isKeyWindow),
               let view = window.rootViewController?.view {
                let anchor = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
                presented = printer.present(from: anchor, in: view, animated: true, completionHandler: completion)
            } else {
                presented = printer.present(animated: true, completionHandler: completion)
            }
            if !presented { failed = true }
        }
    }
}

private struct InkPDFPreview: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        if view.document?.dataRepresentation() != data {
            view.document = PDFDocument(data: data)
        }
    }
}

private struct InkPDFFile: FileDocument {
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
