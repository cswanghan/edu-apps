import EduStore
import SwiftUI
import UniformTypeIdentifiers
import ZippCore

struct BookshelfView: View {
    private enum ShelfFilter: String, CaseIterable {
        case all
        case chinese
        case english
        case imported

        var title: LocalizedStringKey { LocalizedStringKey("zipp.shelf.filter." + rawValue) }
    }

    @State private var selection: ReadingPassage?
    @State private var theme: ReadingTheme = .paper
    @State private var presentsSettings = false
    @State private var showsImporter = false
    @State private var showsPro = false
    @State private var library = LibraryStore()
    @State private var journal = ReadingJournal()
    @State private var showsTrends = false
    @State private var purchases = EntitlementManager(catalog: ReadingProView.catalog)
    @State private var bookToRemove: ImportedReadingBook?
    @State private var shelfFilter = ShelfFilter.all
    @State private var query = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    Text("zipp.shelf")
                        .font(.largeTitle.bold())
                        .padding(.vertical, 24)
                        .accessibilityAddTraits(.isHeader)

                    Picker("zipp.shelf.filter", selection: $shelfFilter) {
                        ForEach(ShelfFilter.allCases, id: \.self) { filter in
                            Text(filter.title).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.bottom, 18)

                    ForEach(builtinBooks) { book in
                        rowSeparator
                        if book.isFreeTier || purchases.snapshot.isPro {
                            NavigationLink {
                                chapters(title: book.title, passages: book.chapters)
                            } label: {
                                row(title: book.title, subtitle: book.author, icon: "chevron.forward")
                            }
                            .buttonStyle(.plain)
                        } else {
                            Button {
                                showsPro = true
                            } label: {
                                row(title: book.title, subtitle: book.author, icon: "lock")
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("zipp.shelf.proBook")
                        }
                    }

                    if shelfFilter == .all && searchTerm.isEmpty {
                        Text("zipp.shelf.practice")
                            .font(.title2.bold())
                            .padding(.top, 28)
                            .padding(.bottom, 12)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(ReadingPassage.library) { passage in
                            rowSeparator
                            Button {
                                selection = passage
                            } label: {
                                row(title: passage.title, subtitle: passage.attribution, icon: "arrow.up.right")
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if !importedBooks.isEmpty {
                        Text("zipp.import.section")
                            .font(.title2.bold())
                            .padding(.top, 28)
                            .padding(.bottom, 12)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(importedBooks) { book in
                            rowSeparator
                            NavigationLink {
                                chapters(title: book.title, passages: book.chapters)
                            } label: {
                                row(title: book.title, subtitle: book.author, icon: "chevron.forward")
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("zipp.import.delete", systemImage: "trash", role: .destructive) {
                                    bookToRemove = book
                                }
                            }
                        }
                    }

                    if builtinBooks.isEmpty && importedBooks.isEmpty {
                        Text(emptyShelfMessage)
                            .foregroundStyle(theme.secondary)
                            .padding(.vertical, 20)
                    }
                    rowSeparator
                    if library.isImporting {
                        ProgressView("zipp.import.loading").padding(.top, 22)
                    }
                }
                .frame(maxWidth: 640)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity)
            }
            .background(theme.canvas)
            .foregroundStyle(theme.ink)
            .navigationTitle("app.name")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "zipp.shelf.search")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("zipp.import.add", systemImage: "plus") {
                        if purchases.snapshot.isPro { showsImporter = true } else { showsPro = true }
                    }
                    .disabled(library.isImporting)
                    Button("zipp.stats.title", systemImage: "chart.line.uptrend.xyaxis") { showsTrends = true }
                    Button("zipp.settings", systemImage: "textformat.size") { presentsSettings = true }
                }
            }
            .toolbarBackground(theme.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .preferredColorScheme(theme == .dark ? .dark : .light)
            .fullScreenCover(item: $selection) { passage in
                ReadingStage(passage: passage, theme: $theme, pro: purchases.snapshot.isPro) { entry in
                    Task { await journal.append(entry) }
                }
            }
            .sheet(isPresented: $presentsSettings) {
                ReadingSettings(theme: $theme, purchases: purchases)
            }
            .sheet(isPresented: $showsPro) {
                ReadingProView(purchases: purchases)
            }
            .sheet(isPresented: $showsTrends) {
                ReadingTrends(journal: journal, pro: purchases.snapshot.isPro, theme: theme)
            }
            .fileImporter(isPresented: $showsImporter, allowedContentTypes: [.plainText, .epub]) { result in
                switch result {
                case .success(let url):
                    guard purchases.snapshot.isPro else { return }
                    Task { await library.add(from: url) }
                case .failure:
                    library.notice = "zipp.import.failure"
                }
            }
            .alert("zipp.import.message", isPresented: showingNotice) {
                Button("zipp.done", role: .cancel) {}
            } message: {
                if let notice = library.notice { Text(notice) }
            }
            .confirmationDialog(
                "zipp.import.delete",
                isPresented: showingRemove,
                titleVisibility: .visible,
                presenting: bookToRemove
            ) { book in
                Button("zipp.import.delete", role: .destructive) {
                    Task { await library.remove(book) }
                }
            } message: { book in
                Text(book.title)
            }
        }
        .task { await library.load() }
        .task { await journal.load() }
        .task {
            try? await purchases.refresh()
            await purchases.watchTransactions()
        }
    }

    private var emptyShelfMessage: LocalizedStringKey {
        shelfFilter == .imported && searchTerm.isEmpty ? "zipp.shelf.noImports" : "zipp.shelf.noResults"
    }

    private var searchTerm: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var builtinBooks: [BuiltinReadingBook] {
        let matching = BuiltinReadingBook.library.filter { book in
            let included: Bool
            switch shelfFilter {
            case .all: included = true
            case .chinese: included = book.language == .chinese
            case .english: included = book.language == .english
            case .imported: included = false
            }
            return included && matches(book.title, author: book.author)
        }
        return matching.filter(\.isFreeTier) + matching.filter { !$0.isFreeTier }
    }

    private var importedBooks: [ImportedReadingBook] {
        guard shelfFilter == .all || shelfFilter == .imported else { return [] }
        return library.books.filter { matches($0.title, author: $0.author ?? "") }
    }

    private func matches(_ title: String, author: String) -> Bool {
        searchTerm.isEmpty || title.localizedStandardContains(searchTerm) || author.localizedStandardContains(searchTerm)
    }

    private func chapters(title: String, passages: [ReadingPassage]) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(passages) { chapter in
                    rowSeparator
                    Button {
                        selection = chapter
                    } label: {
                        row(title: chapter.title, subtitle: nil, icon: "arrow.up.right")
                    }
                    .buttonStyle(.plain)
                }
                rowSeparator
            }
            .frame(maxWidth: 640)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .background(theme.canvas)
        .foregroundStyle(theme.ink)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var rowSeparator: some View {
        Rectangle().fill(theme.rule).frame(height: 1)
    }

    private func row(title: String, subtitle: String?, icon: String) -> some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 7) {
                Text(title)
                    .font(.title3.weight(.semibold))
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                }
            }
            Spacer()
            Image(systemName: icon)
                .font(.subheadline.weight(.medium))
                .accessibilityHidden(true)
        }
        .padding(.vertical, 19)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var showingNotice: Binding<Bool> {
        Binding(get: { library.notice != nil }, set: { if !$0 { library.notice = nil } })
    }

    private var showingRemove: Binding<Bool> {
        Binding(get: { bookToRemove != nil }, set: { if !$0 { bookToRemove = nil } })
    }
}
