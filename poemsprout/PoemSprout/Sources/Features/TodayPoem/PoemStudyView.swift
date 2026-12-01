import EduStore
import PoemSproutCore
import SwiftUI

struct PoemStudyView: View {
    private enum LibraryScope: String, CaseIterable {
        case all, recommended, additional, free, reviewed

        var title: LocalizedStringKey { LocalizedStringKey("poem.library.scope." + rawValue) }
    }

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var currentDate = Date.now
    @State private var study = PoetryStudyStore()
    @State private var selectedPoem: Poem?
    @State private var narrator = PoemNarrator()
    @State private var vertical = true
    @State private var showsPinyin = true
    @State private var browsing = false
    @State private var libraryQuery = ""
    @State private var libraryScope = LibraryScope.all
    @State private var showingSettings = false
    @State private var practicingPoem: Poem?
    @State private var recitingPoem: Poem?
    @State private var pendingPoem: Poem?
    @State private var showingMembership = false
    @State private var showingReport = false
    @State private var showingChallenge = false
    @State private var entitlements = EntitlementManager(catalog: [
        .init(id: "com.hanwang.poemsprout.pro.monthly", kind: .subscriptionMonthly, grantsPro: true),
        .init(id: "com.hanwang.poemsprout.pro.yearly", kind: .subscriptionYearly, grantsPro: true),
        .init(id: "com.hanwang.poemsprout.pro.lifetime", kind: .lifetime, grantsPro: true),
    ])

    var body: some View {
        NavigationStack {
            ScrollView {
                if browsing {
                    libraryView
                } else {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack {
                            Text(poem.id == today.id ? "poem.today" : "poem.study")
                                .font(.largeTitle.weight(.semibold))
                                .foregroundStyle(theme.blue)
                                .accessibilityAddTraits(.isHeader)
                            Spacer()
                        }
                        if study.failedToLoad {
                            Text("poem.study.loadError").foregroundStyle(theme.secondary)
                        }
                        dueBookmarks
                        layoutControls
                        if sizeClass == .regular && !typeSize.isAccessibilitySize {
                            HStack(alignment: .top, spacing: 26) {
                                scripture.frame(maxWidth: .infinity)
                                readingControls.frame(width: 255, alignment: .leading)
                            }
                        } else {
                            scripture
                            readingControls
                        }
                    }
                    .frame(maxWidth: 850, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity)
                }
            }
            .id(browsing)
            .safeAreaInset(edge: .bottom) { readingTabs }
            .background(theme.canvas)
            .foregroundStyle(theme.ink)
            .tint(theme.blue)
            .navigationTitle("app.name")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(theme.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                Button("poem.settings", systemImage: "ellipsis.circle") { showingSettings = true }
            }
        }
        .sheet(item: $practicingPoem) { verse in
            PoemQuiz(poem: verse, theme: theme) { mistakes in try record(verse, mistakes: mistakes) }
        }
        .sheet(item: $recitingPoem) { verse in
            RecitationSheet(poem: verse, theme: theme) { mistakes in try record(verse, mistakes: mistakes) }
        }
        .sheet(isPresented: $showingMembership, onDismiss: {
            if hasMembership, let pendingPoem { openPoem(pendingPoem) }
            pendingPoem = nil
        }) {
            PoemMembershipSheet(
                report: WeeklyPoemReport(progress: study.progress, now: .now), theme: theme, store: entitlements
            )
        }
        .sheet(isPresented: $showingReport) {
            PoemReportSheet(
                report: WeeklyPoemReport(progress: study.progress, now: .now),
                theme: theme, store: entitlements
            )
        }
        .sheet(isPresented: $showingChallenge) {
            SpringVerseSheet(theme: theme, store: entitlements, report: WeeklyPoemReport(progress: study.progress, now: .now))
        }
        .task { try? await entitlements.refresh() }
        .task { await entitlements.watchTransactions() }
        .sheet(isPresented: $showingSettings) {
            PoemSettingsSheet()
        }
        .onChange(of: hasMembership) { _, active in
            guard !active else { return }
            narrator.stop()
            if selectedPoem?.isFree == false { selectedPoem = nil }
            if practicingPoem?.isFree == false { practicingPoem = nil }
            if recitingPoem?.isFree == false { recitingPoem = nil }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                currentDate = .now
            } else {
                narrator.stop()
            }
        }
    }

    private var hasMembership: Bool { entitlements.snapshot.isPro }
    private var today: Poem { study.progress.todayPoem(at: currentDate, hasMembership: hasMembership) }
    private var poem: Poem { selectedPoem ?? today }
    private var theme: SongPaper { SongPaper(isDark: colorScheme == .dark) }

    @ViewBuilder private var dueBookmarks: some View {
        let due = study.progress.duePoems(at: currentDate, hasMembership: hasMembership).filter { $0.id != poem.id }
        if !due.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("poem.review.due")
                    .font(.subheadline.weight(.medium))
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(due) { verse in
                            Button {
                                openPoem(verse)
                            } label: {
                                Label(verse.title, systemImage: "bookmark")
                                    .padding(.horizontal, 10)
                                    .frame(minHeight: 44)
                                    .background(theme.paper, in: .rect(cornerRadius: 5))
                                    .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(theme.line) }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var readingTabs: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { tabActions }
            ScrollView(.horizontal) { HStack(spacing: 8) { tabActions }.padding(.horizontal) }
        }
        .buttonStyle(.bordered)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(theme.canvas)
        .overlay(alignment: .top) { Rectangle().fill(theme.line).frame(height: 1) }
    }

    @ViewBuilder private var tabActions: some View {
        Button("poem.study") { browsing = false }
            .accessibilityAddTraits(browsing ? [] : .isSelected)
            .fontWeight(browsing ? .regular : .bold)
        Button("poem.library") {
            narrator.stop()
            browsing = true
        }
        .accessibilityAddTraits(browsing ? .isSelected : [])
        .fontWeight(browsing ? .bold : .regular)
        Button("poem.challenge.title") {
            narrator.stop()
            showingChallenge = true
        }
        Button("poem.report.title") {
            narrator.stop()
            showingReport = true
        }
    }

    private var layoutControls: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) { layoutToggles }
            VStack(alignment: .leading, spacing: 8) { layoutToggles }
        }
        .buttonStyle(.bordered)
    }

    @ViewBuilder private var layoutToggles: some View {
        Picker("poem.layout", selection: $vertical) {
            Text("poem.vertical").tag(true)
            Text("poem.horizontal").tag(false)
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 260)
        .disabled(typeSize.isAccessibilitySize)

        if !vertical || typeSize.isAccessibilitySize {
            Toggle("poem.pinyin", isOn: $showsPinyin)
                .toggleStyle(.button)
        }
    }

    private var libraryView: some View {
        LazyVStack(alignment: .leading, spacing: 12) {
            Text("poem.library")
                .font(.largeTitle.weight(.semibold))
                .padding(.bottom, 8)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").accessibilityHidden(true)
                TextField("poem.library.search", text: $libraryQuery)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("poem.library.search")
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 44)
            .background(theme.paper, in: .rect(cornerRadius: 5))
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(theme.line) }
            libraryFilters
            if !Poem.hasCompleteCatalogue {
                Text("poem.library.unavailable").foregroundStyle(theme.secondary)
            }
            let poems = filteredPoems
            if poems.isEmpty {
                Text("poem.library.empty").foregroundStyle(theme.secondary)
            }
            ForEach(poems) { verse in
                Rectangle().fill(theme.line).frame(height: 1)
                Button {
                    openPoem(verse)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(verse.title).font(.system(.title2, design: .serif))
                            Text(verse.author).font(.subheadline).foregroundStyle(theme.secondary)
                            if let source = verse.reference {
                                Text(source.recommendationNumber == nil ? "poem.library.extension" : "poem.library.recommended")
                                    .font(.caption).foregroundStyle(theme.blue)
                            }
                        }
                        Spacer()
                        if !verse.isAccessible(hasMembership: hasMembership) {
                            Image(systemName: "lock").accessibilityLabel(Text("poem.library.locked"))
                        } else {
                            Image(systemName: study.progress.studied(verse) ? "bookmark.fill" : "chevron.right")
                                .accessibilityHidden(true)
                        }
                    }
                    .frame(minHeight: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("poem.catalogue." + verse.id)
            }
        }
        .frame(maxWidth: 680)
        .padding(22)
        .frame(maxWidth: .infinity)
    }

    private var filteredPoems: [Poem] {
        let candidates = Poem.library.filter { verse in
            switch libraryScope {
            case .all: true
            case .recommended: verse.reference?.recommendationNumber != nil
            case .additional: verse.reference?.recommendationNumber == nil
            case .free: verse.isFree
            case .reviewed: study.progress.studied(verse)
            }
        }
        return Poem.search(libraryQuery, in: candidates)
    }

    private var libraryFilters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(LibraryScope.allCases, id: \.self) { scope in
                    Button {
                        libraryScope = scope
                    } label: {
                        Text(scope.title)
                            .padding(.horizontal, 10)
                            .frame(minHeight: 44)
                            .background(libraryScope == scope ? theme.highlight : theme.paper, in: .rect(cornerRadius: 6))
                            .contentShape(Rectangle())
                    }
                    .accessibilityAddTraits(libraryScope == scope ? .isSelected : [])
                }
            }
            .buttonStyle(.plain)
        }
        .scrollIndicators(.hidden)
    }

    private func openPoem(_ verse: Poem) {
        narrator.stop()
        guard verse.isAccessible(hasMembership: hasMembership) else {
            pendingPoem = verse
            showingMembership = true
            return
        }
        selectedPoem = verse
        browsing = false
    }

    private func record(_ verse: Poem, mistakes: Int) throws -> Date {
        guard verse.isAccessible(hasMembership: hasMembership) else { throw CocoaError(.userCancelled) }
        currentDate = .now
        return try study.record(verse, mistakes: mistakes, date: currentDate)
    }

    private var scripture: some View {
        VStack(alignment: .leading, spacing: 18) {
            if vertical && !typeSize.isAccessibilitySize {
                verticalPaper
            } else {
                horizontalPaper
            }
            if study.progress.studied(poem) {
                Text("poem.completed")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.seal)
                    .padding(5)
                    .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(theme.seal) }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.paper, in: RoundedRectangle(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(theme.line) }
    }

    @ViewBuilder private var verticalPaper: some View {
        if poem.lines.count <= 5 {
            verticalColumns(minimumWidth: nil)
        } else {
            ScrollViewReader { proxy in
                ScrollView(.horizontal) { verticalColumns(minimumWidth: 48) }
                    .onAppear { proxy.scrollTo("poem.heading", anchor: .trailing) }
                    .onChange(of: poem.id) { _, _ in proxy.scrollTo("poem.heading", anchor: .trailing) }
            }
        }
    }

    private func verticalColumns(minimumWidth: CGFloat?) -> some View {
        HStack(alignment: .top, spacing: 1) {
            ForEach(Array(poem.lines.indices.reversed()), id: \.self) { index in
                Button {
                    narrator.play(poem, singleLine: index)
                } label: {
                    VStack(spacing: 3) {
                        ForEach(Array(poem.lines[index].text.enumerated()), id: \.offset) { _, character in
                            Text(String(character)).font(.system(.title2, design: .serif))
                        }
                    }
                    .frame(minWidth: minimumWidth, maxWidth: .infinity, minHeight: 44, alignment: .top)
                    .padding(.vertical, 12)
                    .background(narrator.activeLine == index ? theme.highlight : .clear)
                    .overlay(alignment: .trailing) { Rectangle().fill(theme.line).frame(width: 1) }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(poem.lines[index].text)
                .accessibilitySortPriority(Double(poem.lines.count - index))
                .contentShape(Rectangle())
            }
            VStack(spacing: 4) {
                ForEach(Array(poem.title.enumerated()), id: \.offset) { _, character in
                    Text(String(character)).font(.system(.title, design: .serif).weight(.semibold))
                }
                Text(poem.author)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
            }
            .foregroundStyle(theme.blue)
            .frame(minWidth: minimumWidth, maxWidth: .infinity)
            .padding(.vertical, 11)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(poem.title)，\(poem.author)")
            .accessibilityAddTraits(.isHeader)
            .accessibilitySortPriority(Double(poem.lines.count + 1))
            .id("poem.heading")
        }
        .accessibilityElement(children: .contain)
    }

    private var horizontalPaper: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(poem.title)
                .font(.system(.largeTitle, design: .serif).weight(.semibold))
                .foregroundStyle(theme.blue)
                .accessibilityAddTraits(.isHeader)
            Text(poem.author).font(.subheadline).foregroundStyle(theme.secondary)
            ForEach(poem.lines.indices, id: \.self) { index in
                let line = poem.lines[index]
                Button {
                    narrator.play(poem, singleLine: index)
                } label: {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            ForEach(Array(line.text.enumerated()), id: \.offset) { offset, character in
                                VStack(spacing: 3) {
                                    if showsPinyin {
                                        Text(line.pinyin[offset])
                                            .font(.caption)
                                            .foregroundStyle(theme.secondary)
                                    }
                                    Text(String(character)).font(.system(.title2, design: .serif))
                                }
                            }
                        }
                        Text(line.text)
                            .font(.system(.title2, design: .serif))
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 4)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .background(narrator.activeLine == index ? theme.highlight : .clear)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(line.text)
            }
        }
    }

    private var readingControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button(narrator.activeLine == nil ? "poem.listen" : "poem.stop", systemImage: narrator.activeLine == nil ? "speaker.wave.2" : "stop.fill") {
                if narrator.activeLine == nil { narrator.play(poem) } else { narrator.stop() }
            }
            .buttonStyle(.borderedProminent)
            .tint(theme.blue)
            .foregroundStyle(theme.paper)
            .controlSize(.large)

            Toggle("poem.slow", isOn: Binding(get: { narrator.slow }, set: { narrator.slow = $0 }))
                .toggleStyle(.button)
            if narrator.unavailable {
                Text("poem.noVoice").font(.subheadline).foregroundStyle(theme.secondary)
            }
            if !poem.gloss.isEmpty {
                DisclosureGroup("poem.gloss") {
                    Text(poem.gloss)
                        .font(.body)
                        .foregroundStyle(theme.ink)
                        .lineSpacing(5)
                        .padding(.top, 8)
                }
                .padding(.vertical, 6)
            }
            if let reference = poem.reference {
                Text("poem.source \(reference.textEdition)").font(.footnote).foregroundStyle(theme.secondary)
            }

            Button("poem.recite", systemImage: "mic") {
                narrator.stop()
                recitingPoem = poem
            }
            .frame(minHeight: 44)
            Button("poem.practice", systemImage: "text.line.first.and.arrowtriangle.forward") {
                narrator.stop()
                practicingPoem = poem
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
        .tint(theme.blue)
    }
}
