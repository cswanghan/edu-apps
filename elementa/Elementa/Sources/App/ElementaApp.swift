import EduStore
import ElementaCore
import SwiftUI

@main
struct ElementaApp: App {
    var body: some Scene {
        WindowGroup {
            WorkbenchShell()
        }
    }
}

private struct WorkbenchShell: View {
    private enum LabTheme: String, CaseIterable {
        case blueprint, notebook, system

        var title: LocalizedStringKey { LocalizedStringKey("theme." + rawValue) }

        var colorScheme: ColorScheme? {
            switch self {
            case .blueprint: .dark
            case .notebook: .light
            case .system: nil
            }
        }
    }

    private enum Section: Hashable {
        case equation
        case periodicTable
    }

    private enum Route: Identifiable {
        case calculator(String), solubility, steps(BalancedEquation), quiz([VariantQuestion])
        case mistakes, review([QuizMistake]), pro, settings, license

        var id: String {
            switch self {
            case .calculator: "calculator"
            case .solubility: "solubility"
            case .steps: "steps"
            case .quiz: "quiz"
            case .mistakes: "mistakes"
            case .review: "review"
            case .pro: "pro"
            case .settings: "settings"
            case .license: "license"
            }
        }

        var title: LocalizedStringKey { LocalizedStringKey("lab." + id) }
    }

    @State private var section: Section = .equation
    @State private var workbench = EquationWorkbenchState()
    @State private var store = EntitlementManager(catalog: [
        .init(id: ElementaPurchaseView.productID, kind: .lifetime, grantsPro: true),
    ])
    @State private var route: Route?
    @State private var confirmClearHistory = false
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.locale) private var locale
    @AppStorage("elementa.theme") private var theme: LabTheme = .blueprint
    @AppStorage("elementa.atomicWeightDigits") private var atomicWeightDigits = 4
    @AppStorage("elementa.equationHistory") private var historyData = Data()
    @AppStorage("elementa.dailyQuizTime") private var lastFreeQuiz: Double = 0

    private let mistakes = MistakeQueueStore(
        file: URL.applicationSupportDirectory.appending(path: "Elementa-mistakes.json")
    )

    private var history: [String] {
        (try? JSONDecoder().decode([String].self, from: historyData)) ?? []
    }

    var body: some View {
        let notebook = (theme.colorScheme ?? systemColorScheme) == .light
        let palette = BlueprintPalette(notebook: notebook)
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text("app.name")
                            .font(.largeTitle.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button {
                            theme = notebook ? .blueprint : .notebook
                        } label: {
                            Image(systemName: notebook ? "moon" : "sun.max")
                                .font(.body.weight(.semibold))
                                .frame(minWidth: 44, minHeight: 44)
                        }
                        .accessibilityLabel(notebook ? Text("theme.blueprint") : Text("theme.notebook"))
                        Button {
                            route = .settings
                        } label: {
                            Image(systemName: "gearshape")
                                .font(.body.weight(.semibold))
                                .frame(minWidth: 44, minHeight: 44)
                        }
                        .accessibilityLabel("lab.settings")
                    }

                    Picker("section.label", selection: $section) {
                        Text("section.equation").tag(Section.equation)
                        Text("section.periodicTable").tag(Section.periodicTable)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 400)

                    if section == .equation {
                        EquationWorkbenchView(
                            model: workbench, palette: palette, wide: geometry.size.width >= 760,
                            history: history, saveHistory: saveHistory,
                            showSteps: { route = .steps($0) },
                            showMass: { route = .calculator($0) },
                            showQuiz: { startQuiz(with: $0) }
                        )
                    } else {
                        PeriodicTableView(palette: palette, atomicWeightDigits: atomicWeightDigits)
                    }
                }
                .frame(maxWidth: 1080)
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background { BlueprintGridBackground(palette: palette).ignoresSafeArea() }
        .safeAreaInset(edge: .bottom, spacing: 0) { dock(palette) }
        .foregroundStyle(palette.ink)
        .tint(palette.accent)
        .preferredColorScheme(theme.colorScheme)
        .sheet(item: $route) { route in
            NavigationStack {
                ScrollView {
                    panel(route, palette: palette)
                        .frame(maxWidth: 900, alignment: .leading)
                        .padding(18)
                        .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
                .background { BlueprintGridBackground(palette: palette).ignoresSafeArea() }
                .foregroundStyle(palette.ink)
                .navigationTitle(route.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("table.done") { self.route = nil }
                    }
                }
            }
            .tint(palette.accent)
        }
        .task { try? await store.refresh() }
        .task { await store.watchTransactions() }
    }

    private func dock(_ palette: BlueprintPalette) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                Button("lab.calculator", systemImage: "function") { route = .calculator("CuSO₄·5H₂O") }
                Button("lab.solubility", systemImage: "square.grid.3x3") { route = .solubility }
                Button("lab.quiz", systemImage: "list.bullet.rectangle") { startQuiz(with: nil) }
                    .accessibilityIdentifier("dockQuiz")
                Button("lab.mistakes", systemImage: "arrow.clockwise") { route = .mistakes }
            }
            .buttonStyle(.bordered)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
        }
        .scrollIndicators(.hidden)
        .background(palette.panel)
        .overlay(alignment: .top) {
            Rectangle().fill(palette.rule).frame(height: 1).allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private func panel(_ route: Route, palette: BlueprintPalette) -> some View {
        switch route {
        case .calculator(let formula):
            ChemicalCalculatorsView(palette: palette, formula: formula)
        case .solubility:
            SolubilityMatrixView(palette: palette, isPro: store.snapshot.isPro) { self.route = .pro }
        case .steps(let equation):
            BalanceTraceView(equation: equation, palette: palette, isPro: store.snapshot.isPro) { self.route = .pro }
        case .quiz(let questions):
            ElementaQuizView(questions: questions, palette: palette) { _, question, correct in
                if !correct { try await mistakes.record(question) }
            }
        case .mistakes:
            ElementaMistakesView(
                store: mistakes, isPro: store.snapshot.isPro, palette: palette,
                openReview: { self.route = .review($0) }, showPro: { self.route = .pro }
            )
        case .review(let entries):
            ElementaQuizView(questions: entries.map(\.question), palette: palette) { index, _, correct in
                try await mistakes.grade(entries[index].id, correct: correct)
            }
        case .pro:
            ElementaPurchaseView(store: store, palette: palette)
        case .settings:
            VStack(alignment: .leading, spacing: 15) {
                Picker("theme.label", selection: $theme) {
                    ForEach(LabTheme.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                Picker("table.weightPrecision", selection: $atomicWeightDigits) {
                    Text("table.weightPrecision.digits \(2)").tag(2)
                    Text("table.weightPrecision.digits \(4)").tag(4)
                }
                Button("equation.history.clear", systemImage: "trash", role: .destructive) {
                    confirmClearHistory = true
                }
                .disabled(history.isEmpty)
                Button("lab.pro", systemImage: "cart") { self.route = .pro }
                Button("lab.license", systemImage: "text.document") { self.route = .license }
                let english = locale.language.languageCode?.identifier != "zh"
                let policy = english ? "https://elementa-support.pages.dev/privacy#english" : "https://elementa-support.pages.dev/privacy"
                let support = english ? "https://elementa-support.pages.dev/#english" : "https://elementa-support.pages.dev/"
                Link(destination: URL(string: policy)!) {
                    Label("lab.privacy", systemImage: "hand.raised")
                }
                Link(destination: URL(string: support)!) {
                    Label("lab.support", systemImage: "questionmark.circle")
                }
            }
            .buttonStyle(.bordered)
            .blueprintPanel(palette)
            .confirmationDialog("equation.history.clear", isPresented: $confirmClearHistory, titleVisibility: .visible) {
                Button("equation.history.clear", role: .destructive) { historyData = Data() }
            }
        case .license:
            if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
               let text = try? String(contentsOf: url, encoding: .utf8) {
                Text(verbatim: text).textSelection(.enabled)
            } else {
                ContentUnavailableView("table.unavailable", systemImage: "text.document")
            }
        }
    }

    private func saveHistory(_ equation: String) {
        let entry = equation.trimmingCharacters(in: .whitespacesAndNewlines)
        let recent = [entry] + history.filter { $0 != entry }
        if let data = try? JSONEncoder().encode(Array(recent.prefix(12))) {
            historyData = data
        }
    }

    private func startQuiz(with currentEquation: BalancedEquation?) {
        let dayUsed = Calendar.current.isDateInToday(Date(timeIntervalSince1970: lastFreeQuiz))
        guard QuotaGate.allowsUse(usage: dayUsed ? 1 : 0, freeLimit: 1, entitlement: store.snapshot) else {
            route = .pro
            return
        }
        let result: BalancedEquation?
        if let currentEquation {
            result = currentEquation
        } else if case .success(let balanced) = workbench.outcome {
            result = balanced
        } else if let template = ElementaContent.reactionTemplates.randomElement() {
            result = try? EquationBalancer.balance(template.equation)
        } else {
            result = try? EquationBalancer.balance("H2 + O2 -> H2O")
        }
        guard let result else { return }
        if !store.snapshot.isPro { lastFreeQuiz = Date.now.timeIntervalSince1970 }
        route = .quiz(VariantQuizGenerator.questions(for: result, seed: UInt64.random(in: .min ... .max)))
    }
}
