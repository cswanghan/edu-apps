import EduStore
import PoemSproutCore
import SwiftUI

struct PoemStudyView: View {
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
    @State private var showingSettings = false
    @State private var practicing = false
    @State private var reciting = false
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
        .sheet(isPresented: $practicing) {
            PoemQuiz(poem: poem, theme: theme) { mistakes in
                currentDate = .now
                return try study.record(poem, mistakes: mistakes, date: currentDate)
            }
        }
        .sheet(isPresented: $reciting) {
            RecitationSheet(poem: poem, theme: theme) { mistakes in
                currentDate = .now
                return try study.record(poem, mistakes: mistakes, date: currentDate)
            }
        }
        .sheet(isPresented: $showingReport) {
            PoemReportSheet(
                report: WeeklyPoemReport(progress: study.progress, now: .now),
                theme: theme, store: entitlements
            )
        }
        .sheet(isPresented: $showingChallenge) {
            SpringVerseSheet(theme: theme)
        }
        .task { try? await entitlements.refresh() }
        .task { await entitlements.watchTransactions() }
        .sheet(isPresented: $showingSettings) {
            NavigationStack {
                List {
                    if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                       let notice = try? String(contentsOf: url, encoding: .utf8) {
                        NavigationLink("poem.notices") {
                            ScrollView { Text(notice).padding() }
                                .navigationTitle("poem.notices")
                        }
                    }
                }
                .navigationTitle("poem.settings")
                .toolbar { Button("poem.done") { showingSettings = false } }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                currentDate = .now
            } else {
                narrator.stop()
            }
        }
    }

    private var today: Poem { study.progress.todayPoem(at: currentDate) }
    private var poem: Poem { selectedPoem ?? today }
    private var theme: SongPaper { SongPaper(isDark: colorScheme == .dark) }

    @ViewBuilder private var dueBookmarks: some View {
        let due = study.progress.duePoems(at: currentDate).filter { $0.id != poem.id }
        if !due.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("poem.review.due")
                    .font(.subheadline.weight(.medium))
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(due) { verse in
                            Button {
                                narrator.stop()
                                selectedPoem = verse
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
        VStack(alignment: .leading, spacing: 12) {
            Text("poem.library")
                .font(.largeTitle.weight(.semibold))
                .padding(.bottom, 8)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").accessibilityHidden(true)
                TextField("poem.library.search", text: $libraryQuery)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 44)
            .background(theme.paper, in: .rect(cornerRadius: 5))
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(theme.line) }
            if filteredPoems.isEmpty {
                Text("poem.library.empty").foregroundStyle(theme.secondary)
            }
            ForEach(filteredPoems) { verse in
                Rectangle().fill(theme.line).frame(height: 1)
                Button {
                    narrator.stop()
                    selectedPoem = verse
                    browsing = false
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(verse.title).font(.system(.title2, design: .serif))
                            Text(verse.author).font(.subheadline).foregroundStyle(theme.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").accessibilityHidden(true)
                    }
                    .frame(minHeight: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: 680)
        .padding(22)
        .frame(maxWidth: .infinity)
    }

    private var filteredPoems: [Poem] {
        let query = libraryQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return Poem.library }
        return Poem.library.filter { poem in
            poem.title.localizedStandardContains(query) || poem.author.localizedStandardContains(query)
                || poem.lines.contains { $0.text.localizedStandardContains(query) }
        }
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

    private var verticalPaper: some View {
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
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .top)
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
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(poem.title)，\(poem.author)")
            .accessibilityAddTraits(.isHeader)
            .accessibilitySortPriority(Double(poem.lines.count + 1))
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
            DisclosureGroup("poem.gloss") {
                Text(poem.gloss)
                    .font(.body)
                    .foregroundStyle(theme.ink)
                    .lineSpacing(5)
                    .padding(.top, 8)
            }
            .padding(.vertical, 6)

            Button("poem.recite", systemImage: "mic") {
                narrator.stop()
                reciting = true
            }
            .frame(minHeight: 44)
            Button("poem.practice", systemImage: "text.line.first.and.arrowtriangle.forward") {
                narrator.stop()
                practicing = true
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
        .tint(theme.blue)
    }
}
