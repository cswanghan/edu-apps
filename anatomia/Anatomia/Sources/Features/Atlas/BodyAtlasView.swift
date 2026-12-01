import AnatomiaCore
import EduStore
import SwiftUI

@MainActor
struct BodyAtlasView: View {
    private enum Sheet: Identifiable {
        case index, detail, quiz, review, upgrade, sources, thorax
        case model(BodyAtlasModel)

        var id: String {
            switch self {
            case .index: "index"
            case .detail: "detail"
            case .quiz: "quiz"
            case .review: "review"
            case .upgrade: "upgrade"
            case .sources: "sources"
            case .thorax: "thorax"
            case .model(let model): model.rawValue
            }
        }
    }

    let atlas: BodyAtlas
    @Environment(\.locale) private var locale
    @State private var system = AnatomySystem.skeletal
    @State private var angle = ThoraxProjection.anterior
    @State private var selected: Int?
    @State private var focus: Int?
    @State private var depth = 0.0
    @State private var xray = false
    @State private var isolate = false
    @State private var showContext = false
    @State private var route: Sheet?
    @State private var reviews = ThoraxReviewStore()
    @State private var store = EntitlementManager(catalog: [
        .init(id: "com.hanwang.anatomia.pro.lifetime", kind: .lifetime, grantsPro: true),
    ])

    private let productID = "com.hanwang.anatomia.pro.lifetime"
    private var pro: Bool {
        #if DEBUG
        if ProcessInfo.processInfo.environment["ANATOMIA_TEST_ATLAS_ACCESS"] == "1" { return true }
        #endif
        return store.snapshot.isPro
    }

    private var allowedSystems: Set<AnatomySystem> { pro ? Set(AnatomySystem.allCases) : [.skeletal] }
    private var visibleSystems: Set<AnatomySystem> { showContext ? allowedSystems : [system] }
    private var selection: BodyAtlasStructure? { selected.flatMap(atlas.structure) }

    var body: some View {
        GeometryReader { space in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    projection
                    if space.size.width >= 680 {
                        HStack(alignment: .top, spacing: 20) {
                            diagram(height: max(520, min(space.size.height - 150, 820)))
                            VStack(alignment: .leading, spacing: 12) { layers; inspector }
                                .frame(width: min(310, space.size.width * 0.34))
                        }
                    } else {
                        diagram(height: max(310, min(space.size.height * 0.58, 520)))
                        layers
                        inspector
                    }
                }
                .frame(maxWidth: 1060)
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
                .frame(maxWidth: .infinity)
            }
        }
        .background(AnatomiaPalette.void.ignoresSafeArea())
        .tint(AnatomiaPalette.cyan)
        .foregroundStyle(AnatomiaPalette.primary)
        .sheet(item: $route, content: sheet)
        .task { try? await store.refresh() }
        .task { await store.watchTransactions() }
        .onChange(of: pro) { _, enabled in
            if !enabled && system != .skeletal { choose(.skeletal) }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Menu {
                ForEach(AnatomySystem.allCases) { candidate in
                    Button(candidate.title, systemImage: allowedSystems.contains(candidate) ? candidate.icon : "lock") {
                        choose(candidate)
                    }
                    .accessibilityIdentifier("anatomia.system." + candidate.rawValue)
                }
            } label: {
                Label(system.title, systemImage: system.icon)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .accessibilityIdentifier("anatomia.system-menu")
            Spacer()
            Button("Find a structure", systemImage: "magnifyingglass") { route = .index }
                .labelStyle(.iconOnly)
                .accessibilityIdentifier("anatomia.bodySearch")
            Menu {
                Button("Structure quiz", systemImage: "checklist") { route = .quiz }
                Button("Review", systemImage: "clock.arrow.circlepath") { route = .review }
                let models = BodyAtlasModel.allCases.filter { $0.resource != nil }
                if !models.isEmpty {
                    Menu("Local 3D models", systemImage: "cube") {
                        ForEach(models) { model in
                            Button(model.title, systemImage: model.requiresPro && !pro ? "lock" : "cube") {
                                route = model.requiresPro && !pro ? .upgrade : .model(model)
                            }
                            .accessibilityIdentifier("anatomia.model." + model.rawValue)
                        }
                    }
                }
                Button("Thorax illustration", systemImage: "figure.stand") { route = .thorax }
                Button("Sources", systemImage: "info.circle") { route = .sources }
            } label: {
                Image(systemName: "ellipsis.circle").frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Study and settings")
        }
        .padding(.vertical, 5)
    }

    private var projection: some View {
        Picker("View", selection: $angle) {
            Text("Anterior").tag(ThoraxProjection.anterior)
            Text("Posterior").tag(ThoraxProjection.posterior)
            Text("Right lateral").tag(ThoraxProjection.rightLateral)
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 440)
    }

    private func diagram(height: CGFloat) -> some View {
        Group {
            if let viewport = atlas.viewport(projection: angle, systems: visibleSystems) {
                BodyAtlasDiagram(
                    viewport: viewport, depth: depth, selected: selected,
                    focus: focus, xray: xray, isolated: isolate, onSelect: { id in
                        selected = id
                        if let item = atlas.structure(id) { system = item.system }
                    }
                )
            }
        }
        .frame(height: height)
    }

    private var layers: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("Layers").font(.headline)
                Spacer()
                Text(depthTitle).font(.footnote).foregroundStyle(AnatomiaPalette.secondary)
            }
            Slider(value: $depth, in: 0...4)
                .accessibilityLabel("Peel depth")
                .accessibilityValue(Text(depthTitle))
                .disabled(isolate)
            ViewThatFits(in: .horizontal) {
                HStack { toggles }
                VStack { toggles }
            }
            if pro {
                Toggle("Show other systems", isOn: $showContext).font(.subheadline)
            }
        }
    }

    @ViewBuilder private var toggles: some View {
        Toggle("X-ray", isOn: $xray)
        Toggle("Isolate", isOn: $isolate).disabled(selected == nil)
    }

    private var depthTitle: LocalizedStringKey {
        switch AnatomyDepthLayer(rawValue: Int(depth.rounded())) {
        case .integumentary: "Skin"
        case .muscular: "Muscles"
        case .neurovascular: "Vessels and nerves"
        case .skeletal: "Skeleton"
        default: "Organs"
        }
    }

    private var inspector: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let selection {
                HStack {
                    Button {
                        route = .detail
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(selection.displayName(chinese: locale.isChinese)).font(.headline)
                            Text(selection.latin).font(.system(.subheadline, design: .serif).italic())
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("anatomia.bodyStructure")
                    Button {
                        focus = focus == selection.id ? nil : selection.id
                    } label: {
                        Image(systemName: focus == selection.id ? "arrow.up.left.and.arrow.down.right" : "scope")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel(focus == selection.id ? "Whole body" : "Locate on diagram")
                }
                .padding(12)
                .background(AnatomiaPalette.slice, in: RoundedRectangle(cornerRadius: 9))
            } else {
                Text("Tap a structure or find one by name.")
                    .font(.subheadline)
            }
            Text("app.medicalDisclaimer")
                .font(.footnote)
                .foregroundStyle(AnatomiaPalette.secondary)
        }
    }

    private func choose(_ requested: AnatomySystem) {
        guard allowedSystems.contains(requested) else { route = .upgrade; return }
        system = requested
        selected = nil
        focus = nil
        depth = 0
        isolate = false
    }

    private func locate(_ structure: BodyAtlasStructure) {
        guard allowedSystems.contains(structure.system) else { route = .upgrade; return }
        system = structure.system
        selected = structure.id
        focus = structure.id
        depth = Double(structure.system.layer.rawValue)
        isolate = false
        route = nil
    }

    private func sheet(_ sheet: Sheet) -> some View {
        NavigationStack {
            sheetContent(sheet)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Done") { route = nil }
                    }
                }
        }
        .tint(AnatomiaPalette.cyan)
    }

    @ViewBuilder private func sheetContent(_ sheet: Sheet) -> some View {
        switch sheet {
        case .index:
            BodyAtlasIndex(atlas: atlas, unlocked: allowedSystems, locate: locate)
        case .detail:
            if let selection {
                Form {
                    Section {
                        Text(selection.displayName(chinese: locale.isChinese)).font(.title2.bold())
                        if locale.isChinese { Text(selection.english) }
                        Text(selection.latin).font(.system(.body, design: .serif).italic())
                        LabeledContent("Terminologia Anatomica", value: "TA2-\(selection.ta2)")
                        if selection.termRelation == "paired" {
                            Text("The TA2 entry names the corresponding paired structure.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        LabeledContent("BodyParts3D structure", value: "FMA\(selection.id)")
                    }
                    Section {
                        Button("Add to review") { reviews.enqueue(selection.studyID); route = nil }
                        Button("Locate on diagram") { locate(selection) }
                    }
                    Section { Text("app.medicalDisclaimer").foregroundStyle(.secondary) }
                }
                .navigationTitle("Structure")
            }
        case .quiz:
            BodyAtlasQuiz(atlas: atlas, system: system, projection: angle, reviews: reviews)
        case .review:
            BodyAtlasReview(atlas: atlas, allowedSystems: allowedSystems, reviews: reviews)
        case .upgrade:
            BodyAtlasPurchase(store: store, productID: productID)
        case .sources:
            BodyAtlasSources()
        case .thorax:
            ThoraxAtlasView().navigationTitle("Thorax illustration")
        case .model(let model):
            BodyAtlasModelView(model: model) { route = nil }
        }
    }
}

private struct BodyAtlasIndex: View {
    @Environment(\.locale) private var locale
    @State private var query = ""
    let atlas: BodyAtlas
    let unlocked: Set<AnatomySystem>
    let locate: (BodyAtlasStructure) -> Void

    var body: some View {
        let matches = atlas.search(query)
        List {
            ForEach(AnatomySystem.allCases) { system in
                let entries = matches.filter { $0.system == system }
                if !entries.isEmpty {
                    Section(system.title) {
                        ForEach(entries) { structure in
                            Button {
                                locate(structure)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(structure.displayName(chinese: locale.isChinese))
                                        Text(structure.latin).font(.footnote).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if !unlocked.contains(system) { Image(systemName: "lock") }
                                }
                            }
                            .accessibilityIdentifier("anatomia.bodyIndex.\(structure.id)")
                        }
                    }
                }
            }
        }
        .overlay { if matches.isEmpty { ContentUnavailableView.search(text: query) } }
        .searchable(text: $query, prompt: "Name, TA2 or FMA number")
        .navigationTitle("Body atlas index")
    }
}

private struct BodyAtlasSources: View {
    @Environment(\.locale) private var locale

    var body: some View {
        Form {
            Section("Educational use") { Text("app.medicalDisclaimer") }
            Section("Sources and licenses") {
                Link("BodyParts3D official archive", destination: URL(string: "https://dbarchive.biosciencedbc.jp/en/bodyparts3d/download.html")!)
                Link("BodyParts3D license", destination: URL(string: "https://dbarchive.biosciencedbc.jp/en/bodyparts3d/lic.html")!)
                if let file = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                   let contents = try? String(contentsOf: file, encoding: .utf8) {
                    NavigationLink("Open-source notices") {
                        ScrollView { Text(verbatim: contents).textSelection(.enabled).padding() }
                    }
                }
            }
            Section {
                let fragment = locale.isChinese ? "" : "#english"
                Link("Privacy policy", destination: URL(string: "https://eduapps-support.pages.dev/anatomia/privacy" + fragment)!)
                Link("Technical support", destination: URL(string: "https://eduapps-support.pages.dev/anatomia/" + fragment)!)
            }
        }
        .navigationTitle("Sources")
    }
}

private struct BodyAtlasPurchase: View {
    let store: EntitlementManager
    let productID: String
    @State private var status: LocalizedStringKey?

    var body: some View {
        Form {
            Section("Anatomia Pro") {
                Text("Unlock the complete atlas, quizzes and review across all eight systems.")
                if store.snapshot.isPro {
                    Label("Anatomia Pro is active", systemImage: "checkmark.seal")
                } else if let product = store.products.first(where: { $0.id == productID }) {
                    Button("Unlock for \(product.displayPrice)") {
                        Task {
                            do {
                                switch try await store.purchase(productID) {
                                case .pending: status = "Purchase awaiting confirmation"
                                case .purchased: status = "Anatomia Pro is active"
                                case .cancelled: break
                                }
                            } catch { status = "Purchase unavailable" }
                        }
                    }
                    .disabled(store.isBusy)
                    .accessibilityIdentifier("anatomia.bodyPurchase")
                } else {
                    Button("Load purchase options") { Task { await load() } }
                }
                Button("Restore purchases") {
                    Task {
                        do {
                            try await store.restorePurchases()
                            status = store.snapshot.isPro ? "Anatomia Pro is active" : "No purchase found"
                        } catch { status = "Purchase unavailable" }
                    }
                }
                .disabled(store.isBusy)
                if let status { Text(status).foregroundStyle(.secondary) }
            }
        }
        .navigationTitle("Anatomia Pro")
        .task { await load() }
    }

    private func load() async {
        do { try await store.loadProducts() } catch { status = "Purchase unavailable" }
    }
}

extension AnatomySystem {
    var title: LocalizedStringKey { LocalizedStringKey("atlas.system." + rawValue) }

    var icon: String {
        switch self {
        case .skeletal: "figure.stand"
        case .muscular: "figure.strengthtraining.traditional"
        case .circulatory: "heart"
        case .nervous: "brain"
        case .respiratory: "lungs"
        case .digestive: "fork.knife"
        case .urinary: "drop"
        case .endocrine: "circle.hexagonpath"
        }
    }
}
