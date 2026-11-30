import ElementaCore
import SwiftUI

struct BalanceTraceView: View {
    let equation: BalancedEquation
    let palette: BlueprintPalette
    let isPro: Bool
    let showPro: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("trace.intro").foregroundStyle(palette.muted)
            matrix(equation.trace.initial, title: "trace.initial")

            let steps = equation.trace.steps
            ForEach(steps.indices.prefix(isPro ? steps.count : 1), id: \.self) { index in
                VStack(alignment: .leading, spacing: 6) {
                    Text("trace.step \(index + 1)").font(.caption.weight(.semibold))
                    Text(verbatim: operation(steps[index].operation))
                        .font(.system(.body, design: .monospaced))
                    Text(verbatim: steps[index].affectedRow.joined(separator: "   "))
                        .font(.system(.subheadline, design: .monospaced))
                        .foregroundStyle(palette.accent)
                        .textSelection(.enabled)
                }
                .blueprintPanel(palette)
            }

            if isPro {
                matrix(equation.trace.reduced, title: "trace.reduced")
                Text("trace.free \(equation.trace.freeColumns.count)")
                    .font(.subheadline)
            } else {
                Button("trace.unlock", systemImage: "lock", action: showPro)
                    .buttonStyle(.bordered)
            }
        }
    }

    private func matrix(_ values: [[String]], title: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            ScrollView(.horizontal) {
                Grid(alignment: .trailing, horizontalSpacing: 13, verticalSpacing: 4) {
                    ForEach(values.indices, id: \.self) { row in
                        GridRow {
                            Text(verbatim: equation.trace.labels[row]).foregroundStyle(palette.muted)
                            ForEach(values[row].indices, id: \.self) { column in
                                Text(verbatim: values[row][column])
                            }
                        }
                    }
                }
                .font(.system(.subheadline, design: .monospaced))
                .textSelection(.enabled)
            }
        }
        .blueprintPanel(palette)
    }

    private func operation(_ operation: BalanceTrace.RowOperation) -> String {
        switch operation {
        case .swap(let first, let second):
            "R\(first + 1) ↔ R\(second + 1)"
        case .divide(let row, let divisor):
            "R\(row + 1) ← R\(row + 1) ÷ (\(divisor))"
        case .subtract(let target, let source, let factor):
            "R\(target + 1) ← R\(target + 1) − (\(factor))R\(source + 1)"
        }
    }
}
