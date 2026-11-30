import EduStore
import PhonixCore
import SwiftUI

@main
struct PhonixApp: App {
    var body: some Scene {
        WindowGroup { PhonixHome() }
    }
}

private struct PhonixHome: View {
    private enum Filter: String, CaseIterable {
        case all, vowels, consonants

        func includes(_ category: PhonemeCategory) -> Bool {
            switch self {
            case .all: true
            case .vowels: category.isVowel
            case .consonants: !category.isVowel
            }
        }
    }

    @Environment(\.colorScheme) private var scheme
    @AppStorage("phonix.accent") private var accent = PhonixAccent.british
    @AppStorage("phonix.completed") private var completion = ""
    @State private var active: PhonemeLesson?
    @State private var filter: Filter = .all
    @State private var showsSettings = false
    @State private var showsPurchase = false
    @State private var purchases = EntitlementManager(catalog: [
        .init(id: PhonixPurchaseView.productID, kind: .lifetime, grantsPro: true)
    ])

    private var completed: Set<String> { Set(completion.split(separator: ",").map(String.init)) }
    private var palette: PhonixPalette { PhonixPalette(scheme: scheme) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                if PhonemeLesson.catalog.isEmpty {
                    ContentUnavailableView("phonix.catalog.unavailable", systemImage: "text.book.closed")
                } else {
                    accentPicker
                    filterPicker
                    matrix
                }
            }
            .frame(maxWidth: 840)
            .padding(.horizontal, 22)
            .padding(.vertical, 22)
            .frame(maxWidth: .infinity)
        }
        .background(palette.canvas.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        .tint(palette.indigo)
        .fullScreenCover(item: $active) { lesson in
            PhonixLessonView(lesson: lesson, accent: accent) {
                completion = completed.union([lesson.id]).sorted().joined(separator: ",")
            }
        }
        .sheet(isPresented: $showsSettings) {
            PhonixSettingsView(purchases: purchases)
        }
        .sheet(isPresented: $showsPurchase) {
            PhonixPurchaseView(purchases: purchases)
        }
        .task {
            try? await purchases.refresh()
            await purchases.watchTransactions()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Text("app.name")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button {
                    showsSettings = true
                } label: {
                    Label("phonix.appSettings", systemImage: "gearshape")
                        .labelStyle(.iconOnly)
                        .frame(minWidth: 44, minHeight: 44)
                }
            }
            Text("phonix.practiced \(completed.count) / \(PhonemeLesson.catalog.count)")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(palette.secondary)
        }
    }

    private var accentPicker: some View {
        Picker("phonix.accent", selection: $accent) {
            ForEach(PhonixAccent.allCases, id: \.self) { item in
                Text(item.rawValue).tag(item)
            }
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 240)
    }

    private var filterPicker: some View {
        Picker("phonix.filter.label", selection: $filter) {
            ForEach(Filter.allCases, id: \.self) { item in
                Text(LocalizedStringKey("phonix.filter." + item.rawValue)).tag(item)
            }
        }
        .pickerStyle(.segmented)
    }

    private var matrix: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForEach(PhonemeCategory.allCases.filter(filter.includes), id: \.self) { category in
                let lessons = PhonemeLesson.catalog.filter { $0.category == category }
                if !lessons.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(LocalizedStringKey("phonix.category." + category.rawValue))
                            .font(.title2.bold())
                            .accessibilityAddTraits(.isHeader)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
                            ForEach(lessons) { lesson in lessonTile(lesson) }
                        }
                    }
                }
            }
        }
    }

    private func lessonTile(_ lesson: PhonemeLesson) -> some View {
        let locked = !lesson.isFree && !purchases.snapshot.isPro
        return Button {
            if locked { showsPurchase = true } else { active = lesson }
        } label: {
            VStack(spacing: 5) {
                Text("/\(lesson.symbol(in: accent))/")
                    .font(.system(.title2, design: .rounded, weight: .semibold))
                if let word = lesson.words.first {
                    Text(word.text)
                        .font(.caption)
                        .foregroundStyle(palette.secondary)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 76)
            .padding(.horizontal, 4)
            .background(palette.surface, in: .rect(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8).strokeBorder(palette.line)
            }
            .overlay(alignment: .topTrailing) {
                if locked {
                    Image(systemName: "lock")
                        .font(.caption2)
                        .foregroundStyle(palette.secondary)
                        .padding(6)
                        .accessibilityHidden(true)
                } else if completed.contains(lesson.id) {
                    Image(systemName: "checkmark")
                        .font(.caption2)
                        .foregroundStyle(palette.jade)
                        .padding(6)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityValue(locked ? Text("phonix.locked") : completed.contains(lesson.id) ? Text("phonix.complete") : Text(""))
    }
}
