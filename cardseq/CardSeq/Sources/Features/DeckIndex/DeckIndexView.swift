import CardSeqCore
import SwiftUI

struct DeckIndexView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.colorScheme) private var colorScheme
    @State private var adding = false
    @State private var reviewing = false
    @State private var reviewQueue: [StudyCard] = []
    @State private var showingSettings = false
    @State private var selectedDeck: Int? = 0
    @State private var cardToDelete: StudyCard?
    @State private var saveFailed = false

    let store: IndexStore

    var body: some View {
        Group {
            if sizeClass == .regular {
                NavigationSplitView {
                    List(selection: $selectedDeck) {
                        Text("cardseq.deck").tag(0)
                    }
                    .navigationTitle("app.name")
                } detail: {
                    NavigationStack {
                        if selectedDeck != nil {
                            deckContents
                        } else {
                            ContentUnavailableView("cardseq.chooseDeck", systemImage: "rectangle.stack")
                        }
                    }
                }
            } else {
                NavigationStack { deckContents }
            }
        }
        .sheet(isPresented: $adding) { NewCardView(store: store) }
        .sheet(isPresented: $showingSettings) { settings }
        .fullScreenCover(isPresented: $reviewing) {
            ReviewView(cards: reviewQueue, store: store)
        }
        .confirmationDialog("cardseq.delete", isPresented: Binding(
            get: { cardToDelete != nil },
            set: { if !$0 { cardToDelete = nil } }
        ), titleVisibility: .visible, presenting: cardToDelete) { card in
            Button("cardseq.delete", role: .destructive) {
                do {
                    try store.delete(card: card.id)
                } catch {
                    saveFailed = true
                }
            }
        }
        .alert("cardseq.saveError", isPresented: $saveFailed) {
            Button("cardseq.ok", role: .cancel) {}
        }
    }

    private var theme: SwissTheme { SwissTheme(isDark: colorScheme == .dark) }

    private var deckContents: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("cardseq.index")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                if store.loadFailed {
                    Text("cardseq.loadError")
                        .font(.body)
                        .foregroundStyle(theme.secondary)
                        .padding(.top, 16)
                } else {
                    Text("cardseq.deck")
                        .font(.title3.weight(.medium))
                        .padding(.top, 20)
                        .accessibilityAddTraits(.isHeader)
                    Text("cardseq.count \(store.library.cards.count)")
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(theme.secondary)
                        .padding(.top, 6)
                        .padding(.bottom, 20)

                    if store.library.cards.isEmpty {
                        Text("cardseq.empty")
                            .font(.callout)
                            .foregroundStyle(theme.secondary)
                            .padding(.bottom, 18)
                    } else {
                        Button {
                            reviewQueue = store.library.reviewOrder
                            reviewing = true
                        } label: {
                            HStack {
                                Text("cardseq.start").font(.headline)
                                Spacer()
                                Image(systemName: "arrow.right").accessibilityHidden(true)
                            }
                            .padding(.horizontal, 15)
                            .frame(minHeight: 50)
                            .foregroundStyle(theme.canvas)
                            .background(theme.ink)
                        }
                        .buttonStyle(.plain)
                        .padding(.bottom, 25)
                    }

                    ForEach(store.library.cards) { card in
                        Rectangle().fill(theme.rule).frame(height: 1)
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(card.front).font(.body)
                                if let review = card.lastReview {
                                    Text("cardseq.last \(Date.FormatStyle(date: .abbreviated).format(review.date))")
                                        .font(.caption)
                                        .foregroundStyle(theme.secondary)
                                }
                            }
                            Spacer()
                            Button("cardseq.delete", systemImage: "minus.circle") { cardToDelete = card }
                                .labelStyle(.iconOnly)
                                .buttonStyle(.plain)
                                .foregroundStyle(theme.secondary)
                                .frame(minWidth: 44, minHeight: 44)
                        }
                        .padding(.vertical, 8)
                    }
                    Rectangle().fill(theme.rule).frame(height: 1)
                }
            }
            .frame(maxWidth: 650, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(theme.ink)
        .background(theme.canvas)
        .navigationTitle("app.name")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("cardseq.settings", systemImage: "ellipsis.circle") { showingSettings = true }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("cardseq.add", systemImage: "plus") { adding = true }
                    .disabled(store.loadFailed)
            }
        }
        .tint(theme.ink)
    }

    private var settings: some View {
        NavigationStack {
            List {
                if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                   let notice = try? String(contentsOf: url, encoding: .utf8) {
                    NavigationLink("cardseq.notices") {
                        ScrollView { Text(notice).padding() }
                            .navigationTitle("cardseq.notices")
                    }
                }
            }
            .navigationTitle("cardseq.settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("cardseq.done") { showingSettings = false } }
        }
    }
}
