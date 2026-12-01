import AnatomiaCore
import SwiftUI

struct ThoraxAtlasView: View {
    @Environment(\.locale) private var locale
    @State private var projection = ThoraxProjection.anterior
    @State private var depth = 0.0
    @State private var xray = false
    @State private var isolate = false
    @State private var selectedID = 1129
    @State private var sheet: Sheet?
    @State private var reviews = ThoraxReviewStore()

    private var atlas: ThoraxAtlas { ThoraxAtlas.view(projection) }

    private enum Sheet: String, Identifiable {
        case structures, detail, sources, quiz, review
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
                    projectionSelector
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
        .onChange(of: projection) {
            if atlas.structures.contains(where: { $0.id == selectedID }) == false {
                selectedID = atlas.structures.first?.id ?? -1
            }
            if let selection {
                depth = Double(selection.layer.rawValue)
            }
            isolate = false
        }
        .sheet(item: $sheet) { sheet in
            NavigationStack {
                Group {
                    switch sheet {
                    case .structures:
                        ThoraxIndex(projection: projection) { result in
                            projection = result.projection
                            selectedID = result.structure.id
                            depth = Double(result.structure.layer.rawValue)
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
                                    Button("Add to review") { reviews.enqueue(selection.id) }
                                }
                                Section {
                                    Text("app.medicalDisclaimer")
                                        .foregroundStyle(AnatomiaPalette.secondary)
                                }
                            }
                            .navigationTitle("Structure")
                            .navigationBarTitleDisplayMode(.inline)
                        }
                    case .quiz:
                        ThoraxQuizView(atlas: atlas, reviews: reviews)
                    case .review:
                        ThoraxReviewView(atlas: atlas, reviews: reviews)
                    case .sources:
                        Form {
                            Section("Educational use") {
                                Text("app.medicalDisclaimer")
                            }
                            Section {
                                let language = locale.language.languageCode?.identifier == "zh" ? "" : "#english"
                                if let privacy = URL(string: "https://eduapps-support.pages.dev/anatomia/privacy" + language),
                                   let support = URL(string: "https://eduapps-support.pages.dev/anatomia/" + language) {
                                    Link("Privacy policy", destination: privacy)
                                    Link("Technical support", destination: support)
                                }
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
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Done") { self.sheet = nil }
                    }
                }
            }
            .tint(AnatomiaPalette.cyan)
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Text("2D illustration")
                    .font(.footnote)
                    .foregroundStyle(AnatomiaPalette.secondary)
                Text("Thorax")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer()
            toolbarButton("Find a structure", icon: "magnifyingglass", sheet: .structures)
            studyMenu
        }
        .padding(.vertical, 8)
    }

    private var projectionSelector: some View {
        Picker("View", selection: $projection) {
            Text("Anterior").tag(ThoraxProjection.anterior)
            Text("Posterior").tag(ThoraxProjection.posterior)
            Text("Right lateral").tag(ThoraxProjection.rightLateral)
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 430)
    }

    private var studyMenu: some View {
        Menu {
            Button("Structure quiz", systemImage: "checklist") { sheet = .quiz }
            Button("Review", systemImage: "clock.arrow.circlepath") { sheet = .review }
            Button("Sources", systemImage: "info.circle") { sheet = .sources }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.headline)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .foregroundStyle(AnatomiaPalette.cyan)
        .accessibilityLabel("Study and settings")
        .accessibilityIdentifier("anatomia.thoraxMenu")
    }

    private var viewport: some View {
        ThoraxDiagram(atlas: atlas, depth: depth, selectedID: selectedID, xray: xray, isolate: isolate) {
            selectedID = $0
        }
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
                .accessibilityIdentifier("anatomiaStructureDetails")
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
        .accessibilityIdentifier("anatomia.thoraxSearch")
    }
}

private struct ThoraxIndex: View {
    @Environment(\.locale) private var locale
    @State private var query = ""
    let projection: ThoraxProjection
    let select: (ThoraxSearchResult) -> Void

    var body: some View {
        let results = ThoraxSearch.results(query, preferring: projection)
        VStack(spacing: 0) {
            TextField("Name or TA2 number", text: $query)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding()
                .accessibilityIdentifier("anatomiaIndexSearch")
            List(results) { result in
                Button {
                    select(result)
                } label: {
                    LabeledContent(result.structure.displayName(locale), value: result.structure.latin)
                }
            }
            .overlay {
                if results.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
        }
        .navigationTitle("Thorax structures")
    }
}

enum AnatomiaPalette {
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

extension Locale {
    var isChinese: Bool { language.languageCode?.identifier == "zh" }
}

extension ThoraxStructure {
    func displayName(_ locale: Locale) -> String {
        locale.isChinese ? chinese : english
    }
}
