import ElementaCore
import SwiftUI

struct ChemicalCalculatorsView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case mass, concentration, dilution, acidity
        var id: Self { self }
        var title: LocalizedStringKey { LocalizedStringKey("calc.mode." + rawValue) }
    }

    let palette: BlueprintPalette
    @State var formula = "CuSO₄·5H₂O"
    @Environment(\.locale) private var locale
    @State private var mode: Mode = .mass
    @State private var massQuantity = "1"
    @State private var massUnit: MolarMassCalculator.QuantityUnit = .grams
    @State private var moles = "0.5"
    @State private var volume = "250"
    @State private var volumeUnit: SolutionCalculator.VolumeUnit = .milliliter
    @State private var missing: SolutionCalculator.DilutionField = .finalVolume
    @State private var dilution = ["1.0", "50", "0.1", ""]
    @State private var solutionIsAcid = true
    @State private var weak = false
    @State private var acidityConcentration = "0.1"
    @State private var constant = "1.75e-5"

    private struct AcidityPreset {
        let formula: String
        let isAcid: Bool
        let constant: String?
    }

    private static let acidityPresets: [AcidityPreset] = [
        .init(formula: "HCl", isAcid: true, constant: nil),
        .init(formula: "NaOH", isAcid: false, constant: nil),
        .init(formula: "CH₃COOH", isAcid: true, constant: "1.75e-5"),
        .init(formula: "H₂CO₃", isAcid: true, constant: "4.3e-7"),
        .init(formula: "HF", isAcid: true, constant: "6.8e-4"),
        .init(formula: "NH₃", isAcid: false, constant: "1.76e-5"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Picker("calc.mode", selection: $mode) {
                ForEach(Mode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)

            Group {
                switch mode {
                case .mass: mass
                case .concentration: concentration
                case .dilution: dilutionPanel
                case .acidity: acidity
                }
            }
            .blueprintPanel(palette)
        }
    }

    private var mass: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField("calc.formula", text: $formula)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(.headline, design: .monospaced))
                .padding(12)
                .background(palette.key, in: RoundedRectangle(cornerRadius: 8))

            switch Result(catching: { try MolarMassCalculator.calculate(formula) }) {
            case .success(let compound):
                measurement(compound.gramsPerMole, unit: "g/mol")
                ForEach(compound.contributions) { item in
                    HStack {
                        Text(verbatim: "\(item.symbol) × \(item.atomCount)")
                            .font(.system(.body, design: .monospaced))
                        ProgressView(value: item.massFraction)
                            .accessibilityLabel(item.symbol)
                        Text(item.massFraction, format: .percent.precision(.fractionLength(1)))
                            .monospacedDigit()
                    }
                }
                Divider()
                Picker("calc.mass.inputUnit", selection: $massUnit) {
                    Text("calc.mass.grams").tag(MolarMassCalculator.QuantityUnit.grams)
                    Text("calc.moles").tag(MolarMassCalculator.QuantityUnit.moles)
                }
                .pickerStyle(.segmented)
                numberField(massUnit == .grams ? "calc.mass.grams" : "calc.moles", text: $massQuantity)
                result(try? compound.convert(number(massQuantity), from: massUnit), unit: massUnit == .grams ? "mol" : "g")
            case .failure(ChemicalCalculationError.missingStandardWeight(let symbol)):
                Text("calc.error.weight \(symbol)").foregroundStyle(palette.warning)
            case .failure:
                Text("calc.error.formula").foregroundStyle(palette.warning)
            }
        }
    }

    private var concentration: some View {
        VStack(alignment: .leading, spacing: 14) {
            numberField("calc.moles", text: $moles)
            numberField("calc.volume", text: $volume)
            Picker("calc.unit", selection: $volumeUnit) {
                ForEach(SolutionCalculator.VolumeUnit.allCases, id: \.self) {
                    Text(verbatim: $0.rawValue).tag($0)
                }
            }
            .pickerStyle(.segmented)
            result(try? SolutionCalculator.molarity(moles: number(moles), volume: number(volume), unit: volumeUnit), unit: "mol/L")
        }
    }

    private var dilutionPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("calc.solve", selection: $missing) {
                ForEach(SolutionCalculator.DilutionField.allCases, id: \.self) {
                    Text(dilutionLabel($0)).tag($0)
                }
            }
            .pickerStyle(.menu)

            ForEach(Array(SolutionCalculator.DilutionField.allCases.enumerated()), id: \.element) { item in
                if item.element != missing {
                    numberField(dilutionLabel(item.element), text: $dilution[item.offset])
                }
            }

            let solved = try? SolutionCalculator.dilution(
                solving: missing,
                initialConcentration: number(dilution[0]),
                initialVolume: number(dilution[1]),
                finalConcentration: number(dilution[2]),
                finalVolume: number(dilution[3])
            )
            result(solved, unit: missing == .initialVolume || missing == .finalVolume ? "mL" : "mol/L")
        }
    }

    private var acidity: some View {
        VStack(alignment: .leading, spacing: 14) {
            Menu {
                ForEach(Self.acidityPresets, id: \.formula) { preset in
                    Button(preset.formula) {
                        solutionIsAcid = preset.isAcid
                        weak = preset.constant != nil
                        if let value = preset.constant { constant = value }
                    }
                }
            } label: {
                Label("calc.acidity.presets", systemImage: "chevron.down")
                    .frame(minHeight: 44)
            }
            Picker("calc.acidity", selection: $solutionIsAcid) {
                Text("calc.acid").tag(true)
                Text("calc.base").tag(false)
            }
            .pickerStyle(.segmented)
            Toggle("calc.weak", isOn: $weak)
            numberField("calc.molarity", text: $acidityConcentration)
            if weak {
                numberField(solutionIsAcid ? "calc.ka" : "calc.kb", text: $constant, scientific: true)
            }
            let concentration = number(acidityConcentration)
            let output = weak
                ? try? SolutionCalculator.weakPH(concentration: concentration, dissociationConstant: number(constant), isAcid: solutionIsAcid)
                : try? SolutionCalculator.strongPH(concentration: concentration, isAcid: solutionIsAcid)
            result(output, unit: "pH")
            if let output {
                measurement(14 - output, unit: "pOH")
            }
            Text("calc.aqueous").font(.footnote).foregroundStyle(palette.muted)
        }
    }

    private func numberField(_ title: LocalizedStringKey, text: Binding<String>, scientific: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline)
            TextField(title, text: text)
                .keyboardType(scientific ? .numbersAndPunctuation : .decimalPad)
                .font(.system(.headline, design: .monospaced))
                .padding(12)
                .background(palette.key, in: RoundedRectangle(cornerRadius: 8))
        }
    }

    private func number(_ input: String) -> Double {
        let parser = FloatingPointFormatStyle<Double>.number.locale(locale).parseStrategy
        return (try? parser.parse(input)) ?? Double(input) ?? .nan
    }

    private func dilutionLabel(_ field: SolutionCalculator.DilutionField) -> LocalizedStringKey {
        LocalizedStringKey("calc.dilution." + field.rawValue)
    }

    @ViewBuilder
    private func result(_ quantity: Double?, unit: String) -> some View {
        if let quantity {
            measurement(quantity, unit: unit)
        } else {
            Text("calc.error.quantity").foregroundStyle(palette.warning)
        }
    }

    private func measurement(_ quantity: Double, unit: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(quantity, format: .number.precision(.fractionLength(0...5)))
                .font(.system(.largeTitle, design: .monospaced).weight(.semibold))
                .foregroundStyle(palette.accent)
            Text(verbatim: unit).foregroundStyle(palette.muted)
        }
        .accessibilityElement(children: .combine)
    }
}
