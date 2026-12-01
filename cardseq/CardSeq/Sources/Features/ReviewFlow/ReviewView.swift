import CardSeqCore
import ImageIO
import SwiftUI
import UIKit

struct ReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turn = 0
    @State private var showingBack = false
    @State private var saveFailed = false
    @State private var undo: CardLibrary.ReviewUndo?

    let cards: [StudyCard]
    let store: IndexStore

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("cardseq.review")
                    .font(.headline)
                Spacer()
                if let undo {
                    Button("cardseq.undo", systemImage: "arrow.uturn.backward") {
                        do {
                            try store.undo(undo)
                            turn -= 1
                            showingBack = true
                            self.undo = nil
                        } catch {
                            saveFailed = true
                        }
                    }
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44)
                }
                Button("cardseq.close", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44)
            }
            ProgressView(value: Double(turn), total: Double(max(1, cards.count)))
                .tint(theme.accent)
                .accessibilityLabel("cardseq.review")
            if cards.indices.contains(turn) {
                Text("\(turn + 1) / \(cards.count)")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(theme.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ScrollView {
                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.17)) { showingBack.toggle() }
                    } label: {
                        indexCard(cards[turn])
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.space, modifiers: [])
                    .accessibilityHint(showingBack ? "cardseq.hide" : "cardseq.reveal")
                }
                .defaultScrollAnchor(.center)
                if showingBack {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 0) { ratingButtons }
                        VStack(spacing: 0) { ratingButtons }
                    }
                } else {
                    Button("cardseq.reveal") { showingBack = true }
                        .buttonStyle(.borderedProminent)
                        .tint(theme.ink)
                        .foregroundStyle(theme.canvas)
                        .keyboardShortcut(.return, modifiers: [])
                        .frame(minHeight: 44)
                }
            } else {
                Spacer()
                Text("cardseq.completed")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("cardseq.reviewed \(cards.count)")
                    .foregroundStyle(theme.secondary)
                Button("cardseq.done") { dismiss() }
                    .buttonStyle(.bordered)
                    .frame(minHeight: 44)
                Spacer()
            }
        }
        .padding(21)
        .frame(maxWidth: 660)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(theme.ink)
        .background(theme.canvas.ignoresSafeArea())
        .alert("cardseq.saveError", isPresented: $saveFailed) {
            Button("cardseq.ok", role: .cancel) {}
        }
    }

    private var theme: SwissTheme { SwissTheme(isDark: colorScheme == .dark) }

    private func indexCard(_ card: StudyCard) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(theme.accent).frame(height: 2)
            VStack(alignment: .leading, spacing: 16) {
                Text("cardseq.front")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(theme.secondary)
                if !card.front.isEmpty { cardText(card, revealed: false).font(.title2.weight(.semibold)) }
                cardImages(card.images?.front)
                if showingBack {
                    Divider()
                    Text("cardseq.back")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(theme.secondary)
                    if !card.back.isEmpty { cardText(card, revealed: true).font(.title3) }
                    cardImages(card.images?.back)
                }
            }
            .padding(23)
            .frame(maxWidth: .infinity, minHeight: 240, alignment: .topLeading)
        }
        .background(theme.paper)
        .overlay { Rectangle().strokeBorder(theme.rule) }
    }

    private func cardText(_ card: StudyCard, revealed: Bool) -> Text {
        guard let target = card.cloze else { return Text(verbatim: revealed ? card.back : card.front) }
        let segments = ClozeNote(target.source).segments(for: target.group)
        var text = AttributedString()
        for segment in segments {
            var run = AttributedString(segment.display(revealed: revealed))
            if case .blank = segment {
                run.underlineStyle = .single
                if revealed { run.foregroundColor = theme.accent } else { run.backgroundColor = theme.canvas }
            }
            text += run
        }
        if revealed, let extra = target.extra {
            text += AttributedString("\n\n" + extra)
        }
        return Text(text)
    }

    private func cardImages(_ ids: [String]?) -> some View {
        ForEach(ids ?? [], id: \.self) { id in
            if let url = store.media.url(for: id) {
                ImportedCardImage(url: url)
            }
        }
    }

    private static func intervalLabel(_ interval: TimeInterval) -> String {
        let format = DateComponentsFormatter()
        format.allowedUnits = interval < 86_400 ? [.minute] : [.day]
        format.unitsStyle = .abbreviated
        format.maximumUnitCount = 1
        return format.string(from: interval) ?? ""
    }

    private var ratingButtons: some View {
        ForEach(Array(StudyRating.allCases.enumerated()), id: \.element) { index, rating in
            Button {
                guard cards.indices.contains(turn) else { return }
                do {
                    undo = try store.rate(card: cards[turn].id, rating)
                    turn += 1
                    showingBack = false
                } catch {
                    saveFailed = true
                }
            } label: {
                VStack(spacing: 3) {
                    Text(LocalizedStringKey("cardseq.rating." + rating.rawValue))
                        .font(.subheadline.weight(.semibold))
                    if cards.indices.contains(turn) {
                        let interval = cards[turn].interval(for: rating, at: .now)
                        Text(Self.intervalLabel(interval))
                            .font(.system(.caption, design: .monospaced))
                    }
                }
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(rating == .good ? theme.canvas : rating == .again ? theme.accent : theme.ink)
                    .background(rating == .good ? theme.ink : theme.paper)
                    .overlay { Rectangle().strokeBorder(theme.rule) }
            }
            .buttonStyle(.plain)
            .keyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: [])
        }
    }
}

private struct ImportedCardImage: View {
    let url: URL
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 300)
                    .accessibilityLabel("cardseq.apkg.image")
            }
        }
        .task(id: url) {
            image = nil
            let source = url
            let worker = Task.detached(priority: .userInitiated) { Self.loadThumbnail(from: source) }
            let graphic = await worker.value
            if !Task.isCancelled, let graphic {
                image = UIImage(cgImage: graphic)
            }
        }
    }

    private nonisolated static func loadThumbnail(from url: URL) -> CGImage? {
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1200,
        ] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
    }
}
