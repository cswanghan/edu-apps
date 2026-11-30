import ElementaCore
import SwiftUI

struct PeriodicTableView: View {
    private struct Position: Hashable {
        let row: Int
        let column: Int
    }

    private static let positions = Dictionary(uniqueKeysWithValues: PeriodicTable.elements.map {
        (Position(row: $0.row, column: $0.column), $0)
    })

    let palette: BlueprintPalette

    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .body) private var tileSize = 47
    @State private var query = ""
    @State private var selection: ChemicalElement?

    private var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(palette.muted)
                    .accessibilityHidden(true)
                TextField("table.search", text: $query)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("elementSearch")
                if isSearching {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("table.clearSearch")
                }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 48)
            .background(palette.panel, in: RoundedRectangle(cornerRadius: 8))

            if PeriodicTable.elements.isEmpty {
                ContentUnavailableView("table.unavailable", systemImage: "rectangle.grid.3x2")
            } else if isSearching {
                searchResults
            } else {
                table
            }
        }
        .sheet(item: $selection) { element in
            detail(element)
        }
    }

    private var table: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("table.groups")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.muted)

            ScrollView(.horizontal) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        ForEach(1...18, id: \.self) { group in
                            Text(group, format: .number)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(palette.muted)
                                .frame(width: tileSize, height: 23)
                        }
                    }
                    .accessibilityHidden(true)

                    ForEach(1...9, id: \.self) { row in
                        HStack(spacing: 4) {
                            ForEach(1...18, id: \.self) { column in
                                if let element = Self.positions[Position(row: row, column: column)] {
                                    tile(element)
                                } else {
                                    Color.clear
                                        .frame(width: tileSize, height: tileSize)
                                        .accessibilityHidden(true)
                                }
                            }
                        }
                        .padding(.top, row == 8 ? 10 : 0)
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .blueprintPanel(palette)
    }

    private func tile(_ element: ChemicalElement) -> some View {
        Button {
            selection = element
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                Text(element.atomicNumber, format: .number)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(palette.muted)
                Text(verbatim: element.symbol)
                    .font(.system(.body, design: .monospaced, weight: .semibold))
                    .foregroundStyle(isReferenceGroup(element) ? palette.accent : palette.ink)
            }
            .frame(width: tileSize, height: tileSize)
            .background(palette.key, in: RoundedRectangle(cornerRadius: 5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(element.atomicNumber), \(displayName(element)), \(element.symbol)")
        .accessibilityIdentifier("element-\(element.symbol)")
    }

    private var searchResults: some View {
        let results = PeriodicTable.search(query)
        return Group {
            if results.isEmpty {
                ContentUnavailableView.search(text: query)
            } else {
                VStack(spacing: 0) {
                    ForEach(results) { element in
                        Button {
                            selection = element
                        } label: {
                            HStack {
                                Text(verbatim: element.symbol)
                                    .font(.system(.headline, design: .monospaced))
                                    .foregroundStyle(palette.accent)
                                    .frame(minWidth: 38, alignment: .leading)
                                Text(displayName(element))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(element.atomicNumber, format: .number)
                                    .monospacedDigit()
                                    .foregroundStyle(palette.muted)
                                Image(systemName: "chevron.forward")
                                    .font(.footnote)
                                    .foregroundStyle(palette.muted)
                            }
                            .padding(.vertical, 12)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("element-\(element.symbol)")
                        if element.id != results.last?.id {
                            Rectangle().fill(palette.rule).frame(height: 1)
                        }
                    }
                }
                .blueprintPanel(palette)
            }
        }
    }

    private func detail(_ element: ChemicalElement) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(verbatim: element.symbol)
                        .font(.system(.largeTitle, design: .monospaced, weight: .semibold))
                        .foregroundStyle(palette.accent)
                    Text(displayName(element))
                        .font(.title.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)

                    VStack(spacing: 12) {
                        LabeledContent("table.atomicNumber") {
                            Text(element.atomicNumber, format: .number).monospacedDigit()
                        }
                        .accessibilityIdentifier("elementAtomicNumber")
                        LabeledContent("table.atomicWeight") {
                            Text(verbatim: element.atomicWeight).monospacedDigit()
                        }
                        LabeledContent("table.family") {
                            Text(LocalizedStringKey("family.\(element.family)"))
                        }
                    }
                    .blueprintPanel(palette)

                    if let source = URL(string: "https://pubchem.ncbi.nlm.nih.gov/ptable/") {
                        Link("table.source", destination: source)
                            .font(.footnote)
                    }
                }
                .padding(22)
                .frame(maxWidth: 560, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(palette.canvas)
            .navigationTitle("table.details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("table.done") { selection = nil }
                }
            }
        }
        .foregroundStyle(palette.ink)
        .tint(palette.accent)
    }

    private func displayName(_ element: ChemicalElement) -> String {
        if locale.language.languageCode?.identifier == "zh", let name = element.chineseName {
            return name
        }
        return element.name
    }

    private func isReferenceGroup(_ element: ChemicalElement) -> Bool {
        element.column == 1 || element.column == 18 || element.row >= 8
    }
}
