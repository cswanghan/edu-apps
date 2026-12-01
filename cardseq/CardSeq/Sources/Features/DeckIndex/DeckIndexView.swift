import CardSeqCore
import SwiftUI

private struct ReviewSession: Identifiable {
    let id = UUID()
    let cards: [StudyCard]
}

struct DeckIndexView: View {
    @Environment(\.locale) private var locale
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.colorScheme) private var colorScheme
    @State private var adding = false
    @State private var addingDeck = false
    @State private var reviewSession: ReviewSession?
    @State private var showingSettings = false
    @State private var selectedDeck: CardDeck? = .original
    @State private var cardToDelete: StudyCard?
    @State private var saveFailed = false

    let store: IndexStore

    var body: some View {
        Group {
            if sizeClass == .regular {
                NavigationSplitView {
                    List(selection: $selectedDeck) {
                        ForEach(store.library.decks, id: \.self) { option in
                            CardDeckTitle(deck: option, finalComponentOnly: true)
                                .padding(.leading, CGFloat(option.depth) * 12)
                                .tag(option)
                        }
                    }
                    .navigationTitle("app.name")
                    .toolbar {
                        Button("cardseq.decks.create", systemImage: "folder.badge.plus") { addingDeck = true }
                            .disabled(store.loadFailed)
                    }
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
        .task { try? await store.entitlements.refresh() }
        .task { await store.entitlements.watchTransactions() }
        .sheet(isPresented: $adding) { NewCardView(deck: currentDeck, store: store) }
        .sheet(isPresented: $addingDeck) {
            DeckEditor(store: store) { selectedDeck = $0 }
        }
        .sheet(isPresented: $showingSettings) { settings }
        .fullScreenCover(item: $reviewSession) { session in
            ReviewView(cards: session.cards, store: store)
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
    private var currentDeck: CardDeck { selectedDeck ?? .original }

    private var deckContents: some View {
        let due = store.library.reviewQueue(at: .now, deck: currentDeck)
        let cards = store.library.cards(in: currentDeck)
        return ScrollView {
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
                    deckTitle
                        .padding(.top, 20)
                    Text("cardseq.count \(cards.count)")
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(theme.secondary)
                        .padding(.top, 6)
                        .padding(.bottom, 20)

                    if cards.isEmpty {
                        Text("cardseq.empty")
                            .font(.callout)
                            .foregroundStyle(theme.secondary)
                            .padding(.bottom, 18)
                    } else if due.isEmpty {
                        Text("cardseq.caughtUp")
                            .font(.callout)
                            .foregroundStyle(theme.secondary)
                            .padding(.bottom, 18)
                    } else {
                        Button {
                            reviewSession = ReviewSession(cards: due)
                        } label: {
                            HStack {
                                Text("cardseq.startDue \(due.count)").font(.headline)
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

                    ForEach(cards) { card in
                        Rectangle().fill(theme.rule).frame(height: 1)
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 6) {
                                if card.front.isEmpty {
                                    Text("cardseq.apkg.image").font(.body)
                                } else {
                                    Text(card.front).font(.body)
                                }
                                if let due = card.nextReview {
                                    Text("cardseq.next \(due.formatted(date: .abbreviated, time: .shortened))")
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

    @ViewBuilder private var deckTitle: some View {
        if sizeClass == .regular {
            CardDeckTitle(deck: currentDeck)
                .font(.title3.weight(.medium))
                .accessibilityAddTraits(.isHeader)
        } else {
            Menu {
                Picker("cardseq.decks.selection", selection: $selectedDeck) {
                    ForEach(store.library.decks, id: \.self) { option in
                        CardDeckTitle(deck: option).tag(Optional(option))
                    }
                }
                Button("cardseq.decks.create", systemImage: "folder.badge.plus") { addingDeck = true }
            } label: {
                HStack(spacing: 8) {
                    CardDeckTitle(deck: currentDeck)
                        .font(.title3.weight(.medium))
                    Image(systemName: "chevron.up.chevron.down").font(.caption)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
            }
        }
    }

    private var settings: some View {
        NavigationStack {
            List {
                NavigationLink("CardSeq Pro") { CardMembershipView(store: store.entitlements) }
                if !store.loadFailed {
                    NavigationLink("cardseq.exchange") { CardExchangeView(store: store, theme: theme, deck: currentDeck) }
                }
                let language = locale.language.languageCode?.identifier == "zh" ? "" : "#english"
                if let privacy = URL(string: "https://eduapps-support.pages.dev/cardseq/privacy" + language),
                   let support = URL(string: "https://eduapps-support.pages.dev/cardseq/" + language) {
                    Link("Privacy policy", destination: privacy)
                    Link("Technical support", destination: support)
                }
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

struct CardDeckTitle: View {
    let deck: CardDeck
    var finalComponentOnly = false

    var body: some View {
        if case .named(let name) = deck {
            let components = name.components(separatedBy: "::")
            Text(finalComponentOnly ? components.last ?? name : components.joined(separator: " › "))
        } else {
            Text("cardseq.deck")
        }
    }
}

private extension CardDeck {
    var depth: Int {
        if case .named(let path) = self { return path.components(separatedBy: "::").count - 1 }
        return 0
    }
}

private struct DeckEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var showingMembership = false
    @State private var error: LocalizedStringKey?
    let store: IndexStore
    let select: (CardDeck) -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("cardseq.decks.name", text: $title)
                Text("cardseq.decks.example").foregroundStyle(.secondary)
                if let error { Text(error).foregroundStyle(.red) }
            }
            .sheet(isPresented: $showingMembership) { NavigationStack { CardMembershipView(store: store.entitlements) } }
            .navigationTitle("cardseq.decks.create")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("cardseq.cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("cardseq.save") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        do {
            let deck = try store.createDeck(title)
            select(deck)
            dismiss()
        } catch CardLibraryError.invalidDeckName {
            error = "cardseq.decks.invalid"
        } catch CardLibraryError.capacityReached {
            showingMembership = true
        } catch CardLibraryError.duplicateDeck {
            error = "cardseq.decks.duplicate"
        } catch {
            self.error = "cardseq.saveError"
        }
    }
}
