import ElementaCore
import SwiftUI

struct PeriodicTableView: View {
    private enum PaletteMetric: String, CaseIterable, Identifiable {
        case family, state, electronegativity, radius, ionization
        var id: Self { self }
        var title: LocalizedStringKey { LocalizedStringKey("table.palette." + rawValue) }
    }

    private struct Position: Hashable {
        let row: Int
        let column: Int
    }

    private static let positions = Dictionary(uniqueKeysWithValues: PeriodicTable.elements.map {
        (Position(row: $0.row, column: $0.column), $0)
    })

    let palette: BlueprintPalette
    let atomicWeightDigits: Int

    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .body) private var tileSize = 47
    @State private var query = ""
    @State private var selection: ChemicalElement?
    @State private var metric: PaletteMetric = .family
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    private var cellSize: CGFloat { max(44, tileSize * min(2.2, max(0.65, zoom * pinch))) }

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

            HStack {
                Picker("table.palette", selection: $metric) {
                    ForEach(PaletteMetric.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.menu)
                Spacer()
                Button {
                    zoom = max(0.65, zoom - 0.25)
                } label: { Image(systemName: "minus.magnifyingglass").frame(minWidth: 44, minHeight: 44) }
                    .accessibilityLabel("table.zoom.out")
                Button {
                    zoom = min(2.2, zoom + 0.25)
                } label: { Image(systemName: "plus.magnifyingglass").frame(minWidth: 44, minHeight: 44) }
                    .accessibilityLabel("table.zoom.in")
            }

            ScrollView(.horizontal) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        ForEach(1...18, id: \.self) { group in
                            Text(group, format: .number)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(palette.muted)
                                .frame(width: cellSize, height: 23)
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
                                        .frame(width: cellSize, height: cellSize)
                                        .accessibilityHidden(true)
                                }
                            }
                        }
                        .padding(.top, row == 8 ? 10 : 0)
                    }
                }
                .padding(.bottom, 8)
            }
            .simultaneousGesture(
                MagnifyGesture()
                    .updating($pinch) { value, state, _ in state = value.magnification }
                    .onEnded { value in zoom = min(2.2, max(0.65, zoom * value.magnification)) }
            )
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
                    .foregroundStyle(palette.ink)
            }
            .frame(width: cellSize, height: cellSize)
            .background(palette.key, in: RoundedRectangle(cornerRadius: 5))
            .overlay(alignment: .top) {
                Capsule().fill(indicator(element)).frame(width: cellSize - 12, height: 2).padding(.top, 3)
            }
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
                            if let mass = Double(element.atomicWeight) {
                                Text(mass, format: .number.precision(.fractionLength(atomicWeightDigits)))
                                    .monospacedDigit()
                            } else {
                                Text(verbatim: element.atomicWeight).monospacedDigit()
                            }
                        }
                        if let weight = element.standardAtomicWeight, weight != element.atomicWeight {
                            LabeledContent("table.standardWeight") { Text(verbatim: weight).monospacedDigit() }
                        }
                        LabeledContent("table.family") {
                            Text(LocalizedStringKey("family." + element.family))
                        }
                        if let state = element.standardState {
                            LabeledContent("table.palette.state") {
                                Text(LocalizedStringKey("table.state." + state))
                            }
                        }
                        if let configuration = element.electronConfiguration {
                            LabeledContent("table.configuration") { Text(verbatim: configuration) }
                        }
                        if let oxidation = element.oxidationStates {
                            LabeledContent("table.oxidation") { Text(verbatim: oxidation) }
                        }
                        property("table.palette.electronegativity", element.electronegativity, unit: "")
                        property("table.palette.radius", element.atomicRadius, unit: "pm")
                        property("table.palette.ionization", element.ionizationEnergy, unit: "eV")
                        property("table.melting", element.meltingPoint, unit: "K")
                        property("table.boiling", element.boilingPoint, unit: "K")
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

    @ViewBuilder
    private func property(_ title: LocalizedStringKey, _ value: Double?, unit: String) -> some View {
        if let value {
            LabeledContent(title) {
                Text(value.formatted(.number.precision(.fractionLength(0...4))) + (unit.isEmpty ? "" : " " + unit))
                    .monospacedDigit()
            }
        }
    }

    private func indicator(_ element: ChemicalElement) -> Color {
        switch metric {
        case .family:
            switch element.family {
            case "Noble gas", "Halogen": .teal
            case "Alkali metal", "Alkaline earth metal": .indigo
            case "Lanthanide", "Actinide": .purple
            case "Metalloid", "Nonmetal": palette.warning
            default: palette.accent
            }
        case .state:
            switch element.standardState {
            case "Gas": .teal
            case "Liquid": .purple
            case "Solid": palette.accent
            default: palette.muted.opacity(0.3)
            }
        case .electronegativity:
            scale(element.electronegativity, max: 4)
        case .radius:
            scale(element.atomicRadius, max: 300)
        case .ionization:
            scale(element.ionizationEnergy, max: 25)
        }
    }

    private func scale(_ value: Double?, max upperBound: Double) -> Color {
        guard let value else { return palette.muted.opacity(0.3) }
        return palette.accent.opacity(min(1, max(0.25, value / upperBound)))
    }
}
