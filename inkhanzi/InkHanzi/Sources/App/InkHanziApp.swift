import SwiftUI
import InkHanziCore

@main
struct InkHanziApp: App {
    var body: some Scene {
        WindowGroup { InkHanziHome() }
    }
}

private struct InkHanziHome: View {
    private enum Tab { case today, library, progress }

    struct Record: Identifiable, Codable {
        let id: UUID
        let glyph: String
        let date: Date
        let score: Int
    }

    @Environment(\.colorScheme) private var scheme
    @AppStorage("inkhanzi.practice.records") private var savedRecords = Data()
    @State private var tab = Tab.today
    @State private var focus = InkLesson.starter[0]
    @State private var openLesson: InkLesson?
    @State private var search = ""

    private var palette: InkPalette { InkPalette(colorScheme: scheme) }
    private var records: [Record] { (try? JSONDecoder().decode([Record].self, from: savedRecords)) ?? [] }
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
        .fullScreenCover(item: $openLesson) { lesson in
            StrokePracticeView(lesson: lesson) { score in
                var updated = records
                updated.insert(Record(id: UUID(), glyph: lesson.glyph, date: .now, score: score), at: 0)
                if let data = try? JSONEncoder().encode(updated) { savedRecords = data }
            }
        }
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
            ProgressView(value: Double(practicedToday.count), total: Double(InkLesson.starter.count))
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
                Text(focus.pinyin).font(.headline)
                Text("ink.strokes.count \(focus.strokes.count)")
                    .font(.subheadline)
                    .foregroundStyle(palette.secondary)
            }
            InkBoard(palette: palette, diagonal: true, ghost: [], strokes: focus.strokes.map(\.median))
                .frame(maxWidth: 340)
                .frame(maxWidth: .infinity)
                .accessibilityLabel(Text(focus.glyph))
            Button { openLesson = focus } label: {
                Label("ink.start \(focus.glyph)", systemImage: "pencil.tip")
            }
            .buttonStyle(InkPrimaryButtonStyle(palette: palette))
        }
    }

    private var tiles: some View {
        ForEach(InkLesson.starter) { entry in
            Button {
                focus = entry
            } label: {
                VStack(spacing: 4) {
                    Text(entry.glyph).font(.system(.title, design: .serif))
                    Text(entry.pinyin).font(.caption)
                }
                .frame(minWidth: 53, maxWidth: .infinity, minHeight: 72)
                .foregroundStyle(focus == entry ? palette.cinnabar : palette.ink)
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
                        .strokeBorder(focus == entry ? palette.cinnabar : palette.border, lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("\(entry.glyph), \(entry.pinyin)"))
            .accessibilityAddTraits(focus == entry ? .isSelected : [])
            .accessibilityValue(practicedToday.contains(entry.glyph) ? Text("ink.complete") : Text(""))
        }
    }

    private var library: some View {
        VStack(alignment: .leading, spacing: 14) {
            title("ink.library")
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").accessibilityHidden(true)
                TextField("ink.search", text: $search)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }
            .padding(12)
            .background(palette.sheet, in: .rect(cornerRadius: 6))
            let matches = InkLesson.starter.filter { $0.matches(search) }
            if matches.isEmpty {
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
        }
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: 16) {
            title("ink.progress")
            if records.isEmpty {
                Text("ink.progress.empty")
                    .foregroundStyle(palette.secondary)
                Button("ink.today") { tab = .today }
                    .buttonStyle(InkPrimaryButtonStyle(palette: palette))
            } else {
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
