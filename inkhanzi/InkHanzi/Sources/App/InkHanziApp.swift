import EduStore
import SwiftUI
import InkHanziCore

@main
struct InkHanziApp: App {
    var body: some Scene {
        WindowGroup { InkHanziHome() }
    }
}

enum InkProducts {
    static let customNameID = "com.hanwang.inkhanzi.pack.custom_name"
    static let catalog: [StoreProductDescriptor] = [
        .init(id: "com.hanwang.inkhanzi.pro.lifetime", kind: .lifetime, grantsPro: true),
        .init(id: customNameID, kind: .nonConsumablePack, grantsPro: false)
    ] + InkCurriculum.availableSeries.map {
        .init(id: $0.productID, kind: .nonConsumablePack, grantsPro: false)
    }

    static func allowsNames(_ access: EntitlementSnapshot) -> Bool {
        access.isPro || access.activeProductIDs.contains(customNameID)
    }

    static func allowsArchivePractice(_ glyph: String, access: EntitlementSnapshot) -> Bool {
        access.isPro || InkCurriculum.availableSeries.contains { series in
            InkCurriculum.catalog(for: series).permits(glyph, unlocked: series.isUnlocked(by: access))
        }
    }
}

private struct InkHanziHome: View {
    private enum Tab { case today, library, progress }
    private enum CopybookSelection: Identifiable {
        case daily, custom([InkLesson])
        var id: String {
            switch self {
            case .daily: "daily"
            case .custom: "custom"
            }
        }
    }


    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("inkhanzi.practice.records") private var savedRecords = Data()
    @State private var tab = Tab.today
    @State private var focus = InkLesson.starter[0]
    @State private var openLesson: InkLesson?
    @State private var search = ""
    @State private var archiveMatches: [HanziEntry] = []
    @State private var archiveError = false
    @State private var freeLessons = InkLesson.starter
    @State private var licensedLessons: [InkLesson] = []
    @State private var history = InkPracticeHistory()
    @State private var activation = Date.now
    @State private var showingSettings = false
    @State private var needsAccess = false
    @State private var copybookSelection: CopybookSelection?
    @State private var customText = ""
    @State private var customLessons: [InkLesson] = []
    @State private var customError: LocalizedStringKey?
    @State private var curriculumSeries: InkCurriculumSeries?
    @State private var store = EntitlementManager(catalog: InkProducts.catalog)

    private var palette: InkPalette { InkPalette(colorScheme: scheme) }
    private var records: [InkPracticeRecord] { history.attempts }
    private var canUseCustomCopybook: Bool {
        InkProducts.allowsNames(store.snapshot)
    }
    private var plan: [InkLesson] {
        let available = freeLessons + licensedLessons.filter {
            InkProducts.allowsArchivePractice($0.glyph, access: store.snapshot)
        }
        return history.dailyPlan(from: available, now: .now)
    }
    private var activeLesson: InkLesson { plan.contains(focus) ? focus : plan.first ?? focus }
    private var completedInPlan: Int { plan.filter { practicedToday.contains($0.glyph) }.count }
    private var canExportCopybook: Bool {
        store.snapshot.isPro || history.exportedAt.map { !Calendar.current.isDateInToday($0) } != false
    }
    private var practicedToday: Set<String> {
        Set(records.filter { Calendar.current.isDateInToday($0.date) }.map(\.glyph))
    }

    var body: some View {
        TabView(selection: $tab) {
            page { today }
                .tabItem { Label("ink.today", systemImage: "pencil.tip") }
                .tag(Tab.today)
            page { library }
                .tabItem { Label("ink.library", systemImage: "square.grid.2x2") }
                .tag(Tab.library)
            page { progress }
                .tabItem { Label("ink.progress", systemImage: "chart.bar.xaxis") }
                .tag(Tab.progress)
        }
        .tint(palette.cinnabar)
        .task {
            freeLessons = await Task.detached(priority: .utility) {
                guard let archive = HanziArchive.bundled else { return InkLesson.starter }
                let starters = Set(InkLesson.starter.map(\.glyph))
                let additional = InkLesson.freeGlyphs.filter { !starters.contains($0) }
                    .compactMap { try? archive.lesson(for: $0) }
                return InkLesson.starter + additional
            }.value
        }
        .task { try? await store.refresh() }
        .task { await store.watchTransactions() }
        .onChange(of: savedRecords, initial: true) { _, bytes in
            history = InkPracticeHistory.decode(bytes)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { activation = .now }
        }
        .task(id: ArchiveReviewRefresh(access: store.snapshot, records: savedRecords, activation: activation)) {
            let access = store.snapshot
            let progress = InkPracticeHistory.decode(savedRecords)
            let free = Set(InkLesson.freeGlyphs)
            let candidates = progress.reviewCandidates(now: .now).filter {
                !free.contains($0) && InkProducts.allowsArchivePractice($0, access: access)
            }.prefix(5)
            let results = await Task.detached(priority: .utility) {
                guard let archive = HanziArchive.bundled else { return [InkLesson]() }
                return candidates.compactMap { try? archive.lesson(for: $0) }
            }.value
            if !Task.isCancelled { licensedLessons = results }
        }
        .sheet(isPresented: $showingSettings) {
            InkSettingsSheet(store: store, palette: palette)
        }
        .sheet(item: $curriculumSeries) { series in
            InkCurriculumSheet(series: series, store: store, palette: palette, practice: practiceView)
        }
        .sheet(item: $copybookSelection) { selection in
            switch selection {
            case .custom(let lessons):
                CopybookSheet(lessons: lessons, canExport: canUseCustomCopybook, didExport: {})
            case .daily:
                CopybookSheet(lessons: plan, canExport: canExportCopybook, didExport: recordDailyExport)
            }
        }
        .alert("ink.pro.required", isPresented: $needsAccess) {
            Button("ink.settings") { showingSettings = true }
            Button("ink.close", role: .cancel) {}
        }
        .fullScreenCover(item: $openLesson, content: practiceView)
    }

    private func practiceView(_ lesson: InkLesson) -> some View {
        StrokePracticeView(lesson: lesson, duePreviews: history.preview(for: lesson.glyph, at: .now)) { score, rating in
            var updated = history
            updated.record(InkPracticeRecord(glyph: lesson.glyph, date: .now, score: score), rating: rating)
            let data = try JSONEncoder().encode(updated)
            history = updated
            savedRecords = data
        }
    }

    private func recordDailyExport() {
        var updated = history
        updated.markExport(at: .now)
        if let data = try? JSONEncoder().encode(updated) {
            history = updated
            savedRecords = data
        }
    }

    private struct ArchiveReviewRefresh: Equatable {
        let access: EntitlementSnapshot
        let records: Data
        let activation: Date
    }

    private func page<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ScrollView {
            content()
                .frame(maxWidth: 700)
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(palette.canvas.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        .toolbarBackground(palette.sheet, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }

    private var today: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text(Date.now, format: .dateTime.month(.wide).day().weekday(.wide))
                    .font(.subheadline)
                    .foregroundStyle(palette.secondary)
                title("ink.today")
            }

            if plan.isEmpty {
                Text("ink.plan.caughtUp").foregroundStyle(palette.secondary)
                Button("ink.library") { tab = .library }
                    .buttonStyle(InkPrimaryButtonStyle(palette: palette))
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 30) {
                        practicePlan.frame(minWidth: 288, idealWidth: 330)
                        characterPreview.frame(minWidth: 285, idealWidth: 340)
                    }
                    VStack(alignment: .leading, spacing: 18) {
                        practicePlan
                        characterPreview
                    }
                }
            }
        }
    }

    private var practicePlan: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text("ink.today.characters")
                    .font(.subheadline)
                Spacer()
                Text("\(practicedToday.count) / \(InkLesson.starter.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(palette.cinnabar)
            }
            .accessibilityElement(children: .combine)
            ProgressView(value: Double(completedInPlan), total: Double(max(1, plan.count)))
                .tint(palette.cinnabar)
                .accessibilityLabel(Text("ink.today.characters"))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 7) { tiles }
                ScrollView(.horizontal) { HStack(spacing: 7) { tiles } }
            }
        }
    }

    private var characterPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(activeLesson.pinyin).font(.headline)
                Text("ink.strokes.count \(activeLesson.strokes.count)")
                    .font(.subheadline)
                    .foregroundStyle(palette.secondary)
            }
            InkBoard(palette: palette, diagonal: true, ghost: [], strokes: activeLesson.strokes.map(\.median))
                .frame(maxWidth: 340)
                .frame(maxWidth: .infinity)
                .accessibilityLabel(Text(activeLesson.glyph))
            Button { openLesson = activeLesson } label: {
                Label("ink.start \(activeLesson.glyph)", systemImage: "pencil.tip")
            }
            .buttonStyle(InkPrimaryButtonStyle(palette: palette))
            Button("ink.pdf.open", systemImage: "doc.text") { copybookSelection = .daily }
                .frame(minHeight: 44)
        }
    }

    private var tiles: some View {
        ForEach(plan) { entry in
            Button {
                focus = entry
            } label: {
                VStack(spacing: 4) {
                    Text(entry.glyph).font(.system(.title, design: .serif))
                    Text(entry.pinyin).font(.caption)
                }
                .frame(minWidth: 53, maxWidth: .infinity, minHeight: 72)
                .foregroundStyle(activeLesson == entry ? palette.cinnabar : palette.ink)
                .background(palette.sheet, in: .rect(cornerRadius: 6))
                .overlay(alignment: .topTrailing) {
                    if practicedToday.contains(entry.glyph) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(palette.jade)
                            .padding(6)
                            .accessibilityHidden(true)
                    }
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(activeLesson == entry ? palette.cinnabar : palette.border, lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("\(entry.glyph), \(entry.pinyin)"))
            .accessibilityAddTraits(activeLesson == entry ? .isSelected : [])
            .accessibilityValue(practicedToday.contains(entry.glyph) ? Text("ink.complete") : Text(""))
        }
    }

    private var library: some View {
        VStack(alignment: .leading, spacing: 14) {
            title("ink.library")
            ForEach(InkCurriculum.availableSeries) { series in
                Button { curriculumSeries = series } label: {
                    HStack {
                        Label(series.title, systemImage: "books.vertical")
                        Spacer()
                        Image(systemName: series.isUnlocked(by: store.snapshot) ? "chevron.forward" : "lock")
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            DisclosureGroup("ink.custom.title") {
                VStack(alignment: .leading, spacing: 12) {
                    TextField("ink.custom.hint", text: $customText)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .onChange(of: customText) { _, _ in
                            customLessons = []
                            customError = nil
                        }
                    Button("ink.custom.prepare") { prepareCustomCopybook() }
                        .disabled(customText.isEmpty)
                    if let customError { Text(customError).foregroundStyle(palette.cinnabar) }
                    if canUseCustomCopybook && !customLessons.isEmpty {
                        ScrollView(.horizontal) {
                            HStack {
                                ForEach(customLessons.indices, id: \.self) { index in
                                    Button(customLessons[index].glyph) { openLesson = customLessons[index] }
                                        .frame(minWidth: 44, minHeight: 44)
                                }
                            }
                        }
                        Button("ink.custom.preview", systemImage: "doc.text") {
                            copybookSelection = .custom(customLessons)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").accessibilityHidden(true)
                TextField("ink.search", text: $search)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }
            .padding(12)
            .background(palette.sheet, in: .rect(cornerRadius: 6))
            let matches = (search.isEmpty ? InkLesson.starter : freeLessons.filter { $0.matches(search) })
            let existing = Set(matches.map(\.glyph))
            let extra = archiveMatches.filter { !existing.contains($0.glyph) }
            if matches.isEmpty && extra.isEmpty {
                Text("ink.search.empty")
                    .foregroundStyle(palette.secondary)
                    .padding(.vertical, 18)
            }
            ForEach(matches) { entry in
                Button { openLesson = entry } label: {
                    HStack(spacing: 14) {
                        Text(entry.glyph)
                            .font(.system(.title, design: .serif))
                            .frame(minWidth: 42)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.pinyin).font(.headline)
                            Text(LocalizedStringKey(entry.meaning))
                                .font(.subheadline)
                                .foregroundStyle(palette.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.forward")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(palette.secondary)
                            .accessibilityHidden(true)
                    }
                    .padding(.vertical, 8)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                Divider()
            }
            ForEach(extra) { entry in
                let locked = !InkLesson.freeGlyphs.contains(entry.glyph) && !InkProducts.allowsArchivePractice(entry.glyph, access: store.snapshot)
                Button {
                    if locked {
                        needsAccess = true
                    } else {
                        do { openLesson = try HanziArchive.bundled?.lesson(for: entry.glyph) }
                        catch { archiveError = true }
                    }
                } label: {
                    HStack(spacing: 14) {
                        Text(entry.glyph).font(.system(.title, design: .serif)).frame(minWidth: 42)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.pinyin).font(.headline)
                            Text("ink.strokes.count \(entry.strokes)")
                                .font(.subheadline)
                                .foregroundStyle(palette.secondary)
                        }
                        Spacer()
                        Image(systemName: locked ? "lock" : "chevron.forward")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(palette.secondary)
                    }
                    .padding(.vertical, 8)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                Divider()
            }
        }
        .task(id: search) {
            let term = search
            let results = await Task.detached(priority: .userInitiated) {
                (try? HanziArchive.bundled?.search(term)) ?? []
            }.value
            guard !Task.isCancelled else { return }
            archiveMatches = results
        }
        .alert("ink.archive.error", isPresented: $archiveError) {
            Button("ink.ok", role: .cancel) {}
        }
    }

    private func prepareCustomCopybook() {
        customLessons = []
        customError = nil
        guard canUseCustomCopybook else {
            needsAccess = true
            return
        }
        do {
            guard let archive = HanziArchive.bundled else { throw HanziArchiveError.unavailable }
            customLessons = try archive.customCopybook(customText)
        } catch CustomCopybookError.invalidLength {
            customError = "ink.custom.length"
        } catch CustomCopybookError.missingCharacter(let glyph) {
            customError = "ink.custom.missing \(String(glyph))"
        } catch {
            customError = "ink.archive.error"
        }
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                title("ink.progress")
                Spacer()
                Button("ink.settings", systemImage: "gearshape") { showingSettings = true }
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44)
            }
            if records.isEmpty {
                Text("ink.progress.empty")
                    .foregroundStyle(palette.secondary)
                Button("ink.today") { tab = .today }
                    .buttonStyle(InkPrimaryButtonStyle(palette: palette))
            } else {
                let metrics = history.visitMetrics(now: .now)
                HStack {
                    Text("ink.progress.streak \(metrics.currentStreak)")
                    Spacer()
                    Text("ink.progress.due \(metrics.upcomingDueCounts.first ?? 0)")
                }
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(palette.secondary)
                Text("ink.progress.recent").font(.headline)
                ForEach(records.prefix(20)) { row in
                    HStack(alignment: .firstTextBaseline, spacing: 16) {
                        Text(row.glyph).font(.system(.title2, design: .serif))
                        Text(row.date, format: .dateTime.month().day())
                            .foregroundStyle(palette.secondary)
                        Spacer()
                        Text("ink.score \(row.score)").monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                    Divider()
                }
            }
        }
    }

    private func title(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.system(.largeTitle, design: .serif, weight: .semibold))
            .accessibilityAddTraits(.isHeader)
    }
}
