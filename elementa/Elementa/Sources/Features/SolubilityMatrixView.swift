import ElementaCore
import SwiftUI

struct SolubilityMatrixView: View {
    let palette: BlueprintPalette
    let isPro: Bool
    let showPro: () -> Void
    @State private var selection: SolubilityMatrix.Compound?

    var body: some View {
        if let matrix = SolubilityMatrix.standard {
            VStack(alignment: .leading, spacing: 16) {
                Text("solubility.description")
                    .font(.subheadline)
                    .foregroundStyle(palette.muted)
                ScrollView(.horizontal) {
                    Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                        GridRow {
                            Color.clear.frame(width: 48, height: 45).accessibilityHidden(true)
                            ForEach(matrix.anions.prefix(isPro ? 11 : 5)) { ion in
                                ionHeader(ion.display)
                            }
                        }
                        ForEach(0..<(isPro ? 14 : 5), id: \.self) { cation in
                            GridRow {
                                ionHeader(matrix.cations[cation].display)
                                ForEach(0..<(isPro ? 11 : 5), id: \.self) { anion in
                                    if let compound = matrix.compound(cation: cation, anion: anion) {
                                        Button {
                                            selection = compound
                                        } label: {
                                            Text(verbatim: abbreviation(compound.rating))
                                                .font(.system(.caption, design: .monospaced).weight(.semibold))
                                                .foregroundStyle(compound.rating == .insoluble ? palette.warning : palette.ink)
                                                .frame(width: 48, height: 45)
                                                .background(palette.key, in: RoundedRectangle(cornerRadius: 6))
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel(compound.formula)
                                        .accessibilityValue(Text(ratingLabel(compound.rating)))
                                    }
                                }
                            }
                        }
                    }
                    .padding(.bottom, 5)
                }

                if let selection {
                    LabeledContent {
                        Text(ratingLabel(selection.rating))
                    } label: {
                        Text(verbatim: selection.formula).font(.system(.headline, design: .monospaced))
                    }
                    .blueprintPanel(palette)
                }
                if !isPro {
                    Button("solubility.full", systemImage: "lock", action: showPro)
                        .buttonStyle(.bordered)
                }
            }
        } else {
            ContentUnavailableView("table.unavailable", systemImage: "square.grid.3x3")
        }
    }

    private func ionHeader(_ name: String) -> some View {
        Text(verbatim: name)
            .font(.system(.caption, design: .monospaced))
            .foregroundStyle(palette.muted)
            .frame(width: 48, height: 45)
    }

    private func abbreviation(_ rating: SolubilityMatrix.Rating) -> String {
        switch rating {
        case .soluble: "S"
        case .sparinglySoluble: "SS"
        case .insoluble: "I"
        case .decomposes: "D"
        case .unknown: "—"
        }
    }

    private func ratingLabel(_ rating: SolubilityMatrix.Rating) -> LocalizedStringKey {
        LocalizedStringKey("solubility." + rating.rawValue)
    }
}
