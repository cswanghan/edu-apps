import EduStore
import InkHanziCore
import SwiftUI

private enum InkCurriculumAction {
    case practice(String)
    case copybook(String)
    case purchase
}

struct InkCurriculumSheet<Practice: View>: View {
    let series: InkCurriculumSeries
    let store: EntitlementManager
    let palette: InkPalette
    @ViewBuilder let practice: (InkLesson) -> Practice

    private enum Panel: String, Identifiable {
        case purchase
        case copybook

        var id: Self { self }
    }
    @Environment(\.dismiss) private var dismiss
    @State private var activeLesson: InkLesson?
    @State private var copybook: [InkLesson] = []
    @State private var panel: Panel?
    @State private var archiveError = false

    private var catalog: InkCurriculum { InkCurriculum.catalog(for: series) }
    private var unlocked: Bool { series.isUnlocked(by: store.snapshot) }

    var body: some View {
        NavigationStack {
            List {
                if !unlocked {
                    Section {
                        Text("ink.curriculum.trial")
                        Button("ink.curriculum.unlock") { select(.purchase) }
                    }
                }
                ForEach(catalog.volumes) { volume in
                    NavigationLink {
                        InkCurriculumVolumeView(
                            volume: volume, catalog: catalog, unlocked: unlocked, palette: palette, onSelect: select
                        )
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(volume.title)
                            Text(volume.edition).font(.caption).foregroundStyle(palette.secondary)
                        }
                    }
                }
            }
            .navigationTitle(series.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("ink.close") { dismiss() } }
        }
        .tint(palette.cinnabar)
        .fullScreenCover(item: $activeLesson, content: practice)
        .sheet(item: $panel) { panel in
            switch panel {
            case .purchase:
                InkSettingsSheet(store: store, palette: palette)
            case .copybook:
                CopybookSheet(
                    lessons: copybook, canExport: unlocked,
                    lockedReason: "ink.curriculum.pdfLocked", didExport: {}
                )
            }
        }
        .alert("ink.archive.error", isPresented: $archiveError) {
            Button("ink.ok", role: .cancel) {}
        }
    }

    private func select(_ action: InkCurriculumAction) {
        do {
            switch action {
            case .purchase:
                panel = .purchase
            case .practice(let glyph):
                guard catalog.permits(glyph, unlocked: unlocked) else { return }
                activeLesson = try HanziArchive.bundled?.lesson(for: glyph)
                if activeLesson == nil { archiveError = true }
            case .copybook(let glyphs):
                guard glyphs.allSatisfy({ catalog.permits(String($0), unlocked: unlocked) }) else { return }
                guard let archive = HanziArchive.bundled else { throw HanziArchiveError.unavailable }
                copybook = try archive.customCopybook(glyphs)
                panel = .copybook
            }
        } catch {
            archiveError = true
        }
    }
}

private struct InkCurriculumVolumeView: View {
    let volume: InkCurriculumVolume
    let catalog: InkCurriculum
    let unlocked: Bool
    let palette: InkPalette
    let onSelect: (InkCurriculumAction) -> Void

    @State private var pageIndex = 0
    private let pageSize = 20

    private var pageCount: Int { (volume.characters.count + pageSize - 1) / pageSize }
    private var pageCharacters: [String] {
        volume.characters.dropFirst(pageIndex * pageSize).prefix(pageSize).map(String.init)
    }

    var body: some View {
        let permitted = pageCharacters.filter { catalog.permits($0, unlocked: unlocked) }
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(volume.edition).font(.footnote).foregroundStyle(palette.secondary)
                HStack {
                    Button { pageIndex -= 1 } label: { Image(systemName: "chevron.left") }
                        .accessibilityLabel("ink.curriculum.previous")
                        .disabled(pageIndex == 0)
                    Spacer()
                    Text("ink.curriculum.page \(pageIndex + 1) \(pageCount)").font(.subheadline.monospacedDigit())
                    Spacer()
                    Button { pageIndex += 1 } label: { Image(systemName: "chevron.right") }
                        .accessibilityLabel("ink.curriculum.next")
                        .disabled(pageIndex + 1 == pageCount)
                }
                .buttonStyle(.bordered)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 52))], spacing: 10) {
                    ForEach(pageCharacters, id: \.self) { character in
                        let available = catalog.permits(character, unlocked: unlocked)
                        Button {
                            onSelect(available ? .practice(character) : .purchase)
                        } label: {
                            Text(character).font(.system(.title2, design: .serif))
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .overlay(alignment: .topTrailing) {
                                    if !available {
                                        Image(systemName: "lock").font(.caption2).padding(4)
                                            .accessibilityHidden(true)
                                    }
                                }
                        }
                        .buttonStyle(.bordered)
                        .accessibilityHint(available ? Text("ink.curriculum.practice") : Text("ink.curriculum.unlock"))
                    }
                }
                if !permitted.isEmpty {
                    Button("ink.curriculum.preview", systemImage: "doc.text") {
                        onSelect(.copybook(permitted.joined()))
                    }
                    .buttonStyle(InkPrimaryButtonStyle(palette: palette))
                }
            }
            .frame(maxWidth: 600)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .background(palette.canvas.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        .navigationTitle(volume.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension InkCurriculumSeries {
    var title: LocalizedStringKey {
        switch self {
        case .primary: "ink.curriculum.primary"
        case .hsk: "ink.curriculum.hsk"
        }
    }
}

private extension InkCurriculumVolume {
    var title: LocalizedStringKey {
        switch term {
        case .first: "ink.curriculum.grade.first \(level)"
        case .second: "ink.curriculum.grade.second \(level)"
        case nil: "ink.curriculum.level \(level)"
        }
    }
}
