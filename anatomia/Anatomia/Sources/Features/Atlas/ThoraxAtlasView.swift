import AnatomiaCore
import SwiftUI

struct ThoraxAtlasView: View {
    @Environment(\.locale) private var locale
    @State private var depth = 0.0
    @State private var xray = false
    @State private var isolate = false
    @State private var selectedID = 1129
    @State private var sheet: Sheet?

    private let atlas = ThoraxAtlas.anterior

    private enum Sheet: String, Identifiable {
        case structures, detail, sources
        var id: String { rawValue }
    }

    private var selection: ThoraxStructure? {
        atlas.structures.first { $0.id == selectedID }
    }

    var body: some View {
        GeometryReader { geometry in
            let sideBySide = geometry.size.width >= 660 && geometry.size.width > geometry.size.height
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    if sideBySide {
                        HStack(alignment: .center, spacing: 20) {
                            viewport
                            VStack(alignment: .leading, spacing: 14) {
                                controls
                                inspector
                            }
                            .frame(width: min(geometry.size.width * 0.35, 370), alignment: .leading)
                        }
                    } else {
                        viewport
                            .frame(maxHeight: min(geometry.size.height * 0.54, 480))
                        controls
                        inspector
                    }
                }
                .frame(maxWidth: 940)
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
                .frame(maxWidth: .infinity)
            }
        }
        .background(AnatomiaPalette.void.ignoresSafeArea())
        .foregroundStyle(AnatomiaPalette.primary)
        .tint(AnatomiaPalette.cyan)
        .sheet(item: $sheet) { sheet in
            NavigationStack {
                switch sheet {
                case .structures:
                    ThoraxIndex { structure in
                        selectedID = structure.id
                        depth = Double(structure.layer.rawValue)
                        isolate = false
                        self.sheet = nil
                    }
                case .detail:
                    if let selection {
                        Form {
                            Section {
                                Text(selection.displayName(locale))
                                    .font(.title2.weight(.semibold))
                                Text(selection.latin)
                                    .font(.system(.body, design: .serif).italic())
                                Text("TA2-\(selection.id, format: .number.grouping(.never))")
                                    .font(.footnote.monospaced())
                                Text(locale.isChinese ? selection.chineseDescription : selection.englishDescription)
                            }
                            Section {
                                Text("app.medicalDisclaimer")
                                    .foregroundStyle(AnatomiaPalette.secondary)
                            }
                        }
                        .navigationTitle("Structure")
                        .navigationBarTitleDisplayMode(.inline)
                    }
                case .sources:
                    Form {
                        Section("Educational use") {
                            Text("app.medicalDisclaimer")
                        }
                        Section("Sources and licenses") {
                            if let source = URL(string: "https://ifaa.net/committees/anatomical-terminology-fipat/fipat-ifaa-terminologies/") {
                                Link("Terminologia Anatomica, 2nd edition", destination: source)
                            }
                            if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                               let contents = try? String(contentsOf: url, encoding: .utf8) {
                                NavigationLink("Open-source notices") {
                                    ScrollView {
                                        Text(contents)
                                            .textSelection(.enabled)
                                            .padding()
                                    }
                                    .navigationTitle("Open-source notices")
                                }
                            }
                        }
                    }
                    .navigationTitle("Sources")
                    .navigationBarTitleDisplayMode(.inline)
                }
            }
            .tint(AnatomiaPalette.cyan)
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Anterior · 2D illustration")
                    .font(.footnote)
                    .foregroundStyle(AnatomiaPalette.secondary)
                Text("Thorax")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer()
            toolbarButton("Find a structure", icon: "magnifyingglass", sheet: .structures)
            toolbarButton("Sources", icon: "info.circle", sheet: .sources)
        }
        .padding(.vertical, 8)
    }

    private var viewport: some View {
        Canvas { context, size in
            for structure in atlas.structures.reversed() {
                let opacity = atlas.renderingOpacity(
                    for: structure, depth: depth, selectedID: selectedID, xray: xray, isolate: isolate
                )
                guard opacity > 0 else { continue }
                let selected = structure.id == selectedID
                let color = AnatomiaPalette.color(for: structure.layer)
                for contour in structure.contours {
                    let path = Path { path in
                        path.addLines(contour.points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) })
                        if contour.isClosed { path.closeSubpath() }
                    }
                    if contour.isClosed && (!xray || selected) {
                        context.fill(path, with: .color(color.opacity(opacity * (selected ? 0.40 : 0.17))))
                    }
                    context.stroke(
                        path, with: .color((selected ? AnatomiaPalette.cyan : color).opacity(opacity)),
                        style: StrokeStyle(lineWidth: selected ? 2.5 : 1.4, lineCap: .round, lineJoin: .round)
                    )
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 530)
        .frame(maxWidth: .infinity)
        .background(AnatomiaPalette.slice, in: RoundedRectangle(cornerRadius: 8))
        .overlay(alignment: .top) {
            HStack {
                Text("R")
                Spacer()
                Text("L")
            }
            .font(.caption.monospaced())
            .foregroundStyle(AnatomiaPalette.secondary)
            .padding(12)
            .allowsHitTesting(false)
        }
        .overlay {
            GeometryReader { geometry in
                let length = min(geometry.size.width, geometry.size.height)
                Rectangle()
                    .fill(.clear)
                    .contentShape(.rect)
                    .frame(width: length, height: length)
                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                    .gesture(SpatialTapGesture().onEnded { value in
                        guard length > 0 else { return }
                        let point = AnatomyPoint(x: value.location.x / length, y: value.location.y / length)
                        if let structure = atlas.hit(at: point, depth: depth, selectedID: selectedID, isolate: isolate) {
                            selectedID = structure.id
                        }
                    })
            }
        }
        .accessibilityHidden(true)
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Layers")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(currentLayerLabel)
                    .font(.footnote)
                    .foregroundStyle(AnatomiaPalette.secondary)
            }
            Slider(value: $depth, in: 0...2)
                .accessibilityLabel("Peel depth")
                .accessibilityValue(Text(currentLayerLabel))
                .disabled(isolate)
                .onChange(of: depth) { _, newValue in
                    if let selection, selection.layer.opacity(at: newValue) < 0.25,
                       let visible = atlas.structures.first(where: { $0.layer.opacity(at: newValue) >= 0.25 }) {
                        selectedID = visible.id
                    }
                }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 14) { displayToggles }
                VStack(alignment: .leading, spacing: 4) { displayToggles }
            }
            .font(.subheadline)
        }
    }

    @ViewBuilder
    private var displayToggles: some View {
        Toggle("X-ray", isOn: $xray)
        Toggle("Isolate", isOn: $isolate)
    }

    private var currentLayerLabel: LocalizedStringKey {
        switch depth.rounded() {
        case 0: "Skeleton"
        case 1: "Vessels"
        default: "Organs"
        }
    }

    private var inspector: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let selection {
                Button {
                    sheet = .detail
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(selection.displayName(locale))
                                .font(.headline)
                            Text(selection.latin)
                                .font(.system(.subheadline, design: .serif).italic())
                                .foregroundStyle(AnatomiaPalette.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(AnatomiaPalette.cyan)
                    }
                    .padding(12)
                    .frame(minHeight: 44)
                    .background(AnatomiaPalette.slice, in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
            Text("app.medicalDisclaimer")
                .font(.footnote)
                .foregroundStyle(AnatomiaPalette.secondary)
        }
    }

    private func toolbarButton(_ label: LocalizedStringKey, icon: String, sheet: Sheet) -> some View {
        Button {
            self.sheet = sheet
        } label: {
            Image(systemName: icon)
                .font(.headline)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .foregroundStyle(AnatomiaPalette.cyan)
        .accessibilityLabel(Text(label))
    }
}

private struct ThoraxIndex: View {
    @Environment(\.locale) private var locale
    @State private var query = ""
    let select: (ThoraxStructure) -> Void

    var body: some View {
        let results = ThoraxAtlas.anterior.search(query)
        List(results) { structure in
            Button {
                select(structure)
            } label: {
                LabeledContent(structure.displayName(locale), value: structure.latin)
            }
        }
        .overlay {
            if results.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
        .navigationTitle("Thorax structures")
        .searchable(text: $query, prompt: "Name or TA2 number")
    }
}

private enum AnatomiaPalette {
    static let void = Color(red: 14/255, green: 17/255, blue: 22/255)
    static let slice = Color(red: 27/255, green: 33/255, blue: 43/255)
    static let primary = Color(red: 248/255, green: 250/255, blue: 252/255)
    static let secondary = Color(red: 148/255, green: 163/255, blue: 184/255)
    static let cyan = Color(red: 34/255, green: 211/255, blue: 238/255)

    static func color(for layer: ThoraxLayer) -> Color {
        switch layer {
        case .bone: Color(red: 226/255, green: 232/255, blue: 240/255)
        case .vessels: Color(red: 239/255, green: 68/255, blue: 68/255)
        case .organs: Color(red: 20/255, green: 184/255, blue: 166/255)
        }
    }
}

private extension Locale {
    var isChinese: Bool { language.languageCode?.identifier == "zh" }
}

private extension ThoraxStructure {
    func displayName(_ locale: Locale) -> String {
        locale.isChinese ? chinese : english
    }
}
