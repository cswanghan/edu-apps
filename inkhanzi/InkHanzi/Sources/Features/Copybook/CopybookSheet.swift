import EduPDF
import InkHanziCore
import PDFKit
import SwiftUI
import UniformTypeIdentifiers

struct CopybookSheet: View {
    let lessons: [InkLesson]
    let canExport: Bool
    var lockedReason: LocalizedStringKey = "ink.pdf.dailyLimit"
    let didExport: () -> Void

    private enum Export: String, Identifiable {
        case save
        case print

        var id: Self { self }
    }

    private struct PreviewOptions: Equatable {
        let glyphs: [String]
        let grid: PDFGridStyle
        let columns: Int
    }

    @Environment(\.dismiss) private var dismiss
    @State private var grid: PDFGridStyle = .rice
    @State private var columns = 10
    @State private var parentAction: Export?
    @State private var authorizedAction: Export?
    @State private var saving = false
    @State private var failed = false
    @State private var renderedOptions: PreviewOptions?
    @State private var renderedPDF: Data?

    var body: some View {
        let options = PreviewOptions(glyphs: lessons.map(\.glyph), grid: grid, columns: columns)
        let data = renderedOptions == options ? renderedPDF : nil
        NavigationStack {
            VStack(spacing: 12) {
                if let data {
                    InkPDFPreview(data: data)
                } else if renderedOptions != options {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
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
                    Text(lockedReason).font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .navigationTitle("ink.pdf.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("ink.close", role: .cancel) { dismiss() } }
        }
        .task(id: options) {
            let lessons = lessons
            let title = String(localized: "ink.pdf.title")
            let nameLine = String(localized: "ink.pdf.nameLine")
            let dateLine = String(localized: "ink.pdf.dateLine")
            let data = await Task.detached(priority: .userInitiated) {
                try? CopybookPDF.render(
                    lessons, title: title, nameLine: nameLine, dateLine: dateLine,
                    grid: options.grid, columns: options.columns
                )
            }.value
            guard !Task.isCancelled else { return }
            renderedPDF = data
            renderedOptions = options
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

    final class Coordinator {
        var displayedData: Data?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        guard context.coordinator.displayedData != data else { return }
        context.coordinator.displayedData = data
        view.document = PDFDocument(data: data)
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
