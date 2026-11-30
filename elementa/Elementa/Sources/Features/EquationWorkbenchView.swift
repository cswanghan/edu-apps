import ElementaCore
import SwiftUI

@Observable
final class EquationWorkbenchState {
    struct Failure: Error {
        let reason: EquationError
        let position: Int?
    }

    static let examples = [
        "H2 + O2 → H2O",
        "Fe2O3 + CO → Fe + CO2",
        "Al + O2 → Al2O3",
        "Cl2 + I⁻ → Cl⁻ + I2",
    ]

    var equation = examples[0] {
        didSet {
            if oldValue != equation { outcome = nil }
        }
    }
    private(set) var outcome: Result<BalancedEquation, Failure>? = EquationWorkbenchState.solve(examples[0])

    func balance() {
        outcome = Self.solve(equation)
    }

    private static func solve(_ equation: String) -> Result<BalancedEquation, Failure> {
        do {
            return .success(try EquationBalancer.balanceWithDiagnostics(equation))
        } catch let error as EquationInputError {
            return .failure(.init(reason: error.reason, position: error.position))
        } catch {
            return .failure(.init(reason: error as? EquationError ?? .arithmeticOverflow, position: nil))
        }
    }
}

struct EquationWorkbenchView: View {
    @Bindable var model: EquationWorkbenchState
    let palette: BlueprintPalette
    let wide: Bool
    let history: [String]
    let saveHistory: (String) -> Void
    let showSteps: (BalancedEquation) -> Void
    let showMass: (String) -> Void
    let showQuiz: (BalancedEquation) -> Void

    @FocusState private var typing: Bool

    var body: some View {
        Group {
            if wide {
                HStack(alignment: .top, spacing: 20) {
                    VStack(spacing: 16) {
                        editor
                        keyboard
                    }
                    output
                }
            } else {
                VStack(spacing: 16) {
                    editor
                    output
                    keyboard
                }
            }
        }
    }

    private var editor: some View {
        let unusedExamples = EquationWorkbenchState.examples.filter { !history.contains($0) }
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("equation.input")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Menu {
                    if !unusedExamples.isEmpty {
                        Section("equation.examples") {
                            ForEach(unusedExamples, id: \.self) { example in
                                Button(example) { model.equation = example }
                            }
                        }
                    }
                    if !history.isEmpty {
                        Section("equation.history") {
                            ForEach(history, id: \.self) { equation in
                                Button(equation) {
                                    model.equation = equation
                                    balance()
                                }
                            }
                        }
                    }
                } label: {
                    Label(history.isEmpty ? "equation.examples" : "equation.history", systemImage: "chevron.down")
                        .labelStyle(.titleAndIcon)
                        .font(.subheadline)
                        .frame(minHeight: 44)
                }
                .accessibilityIdentifier("equationSamples")
            }

            TextField("equation.inputHint", text: $model.equation, axis: .vertical)
                .font(.system(.title3, design: .monospaced))
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .keyboardType(.asciiCapable)
                .focused($typing)
                .accessibilityIdentifier("equationInput")
                .onSubmit(balance)
                .padding(12)
                .frame(minHeight: 60, alignment: .topLeading)
                .background(palette.canvas, in: RoundedRectangle(cornerRadius: 8))

            Button(action: balance) {
                Text("equation.balance")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .foregroundStyle(palette.actionInk)
                    .background(palette.accent, in: RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
            .disabled(model.equation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(model.equation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1)
            .accessibilityIdentifier("balanceEquation")
        }
        .blueprintPanel(palette)
    }

    @ViewBuilder
    private var output: some View {
        if case .success(let result) = model.outcome {
            VStack(alignment: .leading, spacing: 14) {
                Text("equation.balanced")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)

                Text(formatted(result))
                    .font(.system(.title2, design: .monospaced))
                    .lineSpacing(6)
                    .textSelection(.enabled)
                    .accessibilityIdentifier("balancedEquation")

                if result.trace.freeColumns.count > 1 {
                    Text("equation.representative")
                        .font(.footnote)
                        .foregroundStyle(palette.muted)
                }

                ForEach(PhenomenonDetector.observe(result.products)) { observation in
                    VStack(alignment: .leading, spacing: 4) {
                        Label(
                            observation.state == .gas
                                ? "equation.gas \(observation.formula)"
                                : "equation.solid \(observation.formula)",
                            systemImage: observation.state == .gas ? "arrow.up" : "arrow.down"
                        )
                        if let color = observation.colorKey {
                            Text(LocalizedStringKey("equation.color." + color))
                                .foregroundStyle(palette.muted)
                        }
                    }
                    .font(.footnote)
                    .foregroundStyle(palette.warning)
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { equationActions(result) }
                    VStack(alignment: .leading, spacing: 10) { equationActions(result) }
                }

                Rectangle().fill(palette.rule).frame(height: 1)

                Text("equation.conservation")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.muted)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 86), alignment: .leading)], alignment: .leading) {
                    ForEach(result.conservation) { item in
                        Text(verbatim: "\(item.symbol)  \(item.reactants) = \(item.products)")
                            .font(.system(.footnote, design: .monospaced))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .blueprintPanel(palette)
        } else if case .failure(let error) = model.outcome {
            VStack(alignment: .leading, spacing: 6) {
                Label(message(for: error.reason), systemImage: "exclamationmark.circle")
                if let position = error.position {
                    Text(position == model.equation.count
                         ? "equation.error.endPosition \(position + 1)"
                         : "equation.error.position \(position + 1)")
                        .font(.footnote.monospacedDigit())
                }
            }
            .font(.subheadline)
            .foregroundStyle(palette.warning)
            .blueprintPanel(palette)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("equationError")
        }
    }

    @ViewBuilder
    private func equationActions(_ result: BalancedEquation) -> some View {
        Button("lab.steps", systemImage: "tablecells") { showSteps(result) }
            .buttonStyle(.bordered)
        Menu {
            let formulas = Array(Set((result.reactants + result.products).filter {
                !$0.species.atoms.isEmpty
            }.map(\.species.formula))).sorted()
            ForEach(formulas, id: \.self) { formula in
                Button(formula) { showMass(formula) }
            }
        } label: {
            Label("calc.mode.mass", systemImage: "function")
        }
        .buttonStyle(.bordered)
        Button("lab.quiz", systemImage: "list.bullet.rectangle") { showQuiz(result) }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("equationQuiz")
    }

    private var keyboard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("equation.keys")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("equation.clear", role: .destructive) { model.equation = "" }
                    .font(.subheadline)
                    .frame(minHeight: 44)
                Button {
                    if !model.equation.isEmpty { model.equation.removeLast() }
                } label: {
                    Image(systemName: "delete.left")
                        .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("equation.backspace")
            }

            keyRail(["H", "O", "C", "N", "Na", "Cl", "Ca", "Fe", "S", "K", "Al", "Cu", "Ag"])
            keyRail([" + ", " → ", "(", ")", "[", "]", "·", "⁺", "⁻", "²⁻", "e⁻"])
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 8) {
                ForEach(Array("0123456789"), id: \.self) { digit in
                    key(String(digit))
                }
            }
        }
        .blueprintPanel(palette)
    }

    private func keyRail(_ keys: [String]) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(keys, id: \.self) { key($0).frame(width: 44) }
            }
        }
        .contentMargins(.bottom, 5, for: .scrollIndicators)
    }

    private func key(_ token: String) -> some View {
        Button {
            guard model.equation.count + token.count <= 512 else { return }
            model.equation += token
        } label: {
            Text(verbatim: token.trimmingCharacters(in: .whitespaces))
                .font(.system(.body, design: .monospaced))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(palette.key, in: RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }

    private func balance() {
        typing = false
        model.balance()
        if case .success = model.outcome { saveHistory(model.equation) }
    }

    private func formatted(_ result: BalancedEquation) -> AttributedString {
        func side(_ terms: [BalancedEquation.Term]) -> AttributedString {
            var output = AttributedString()
            for (index, term) in terms.enumerated() {
                if index > 0 { output.append(AttributedString(" + ")) }
                if term.coefficient > 1 {
                    var coefficient = AttributedString(String(term.coefficient))
                    coefficient.foregroundColor = palette.accent
                    output.append(coefficient)
                }
                output.append(AttributedString(term.species.formula))
            }
            return output
        }
        return side(result.reactants) + AttributedString(" → ") + side(result.products)
    }

    private func message(for error: EquationError) -> LocalizedStringKey {
        switch error {
        case .missingArrow: "equation.error.arrow"
        case .emptySide: "equation.error.side"
        case .invalidFormula(let token): "equation.error.formula \(token)"
        case .unknownElement(let symbol): "equation.error.symbol \(symbol)"
        case .invalidCount: "equation.error.count"
        case .tooComplex, .arithmeticOverflow: "equation.error.complex"
        case .noPositiveSolution: "equation.error.noSolution"
        case .minimumSearchLimit: "equation.error.minimumSearchLimit"
        }
    }
}
