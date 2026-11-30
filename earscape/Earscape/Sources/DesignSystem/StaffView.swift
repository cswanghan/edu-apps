import EarscapeCore
import SwiftUI

struct StaffView: View {
    let target: PitchNote
    let clef: StaffClef
    var prefersFlats = false

    var body: some View {
        let placement = StaffLayout.place(target, clef: clef, preferFlats: prefersFlats)
        VStack(spacing: 0) {
            if clef != .bass { staff(.treble, placement: placement) }
            if clef != .treble { staff(.bass, placement: placement) }
        }
        .modifier(ConsolePanel())
        .accessibilityLabel(Text("ears.staff.position \(placement.step)"))
    }

    private func staff(_ displayed: StaffClef, placement: StaffPlacement) -> some View {
        Canvas { context, size in
            let interval = size.height / 9
            let bottom = size.height / 2 + 2 * interval
            let noteX = size.width * 0.65
            func y(_ step: Int) -> CGFloat { bottom - CGFloat(step) * interval / 2 }
            let lines = Path { path in
                for line in stride(from: 0, through: 8, by: 2) {
                    path.move(to: CGPoint(x: 18, y: y(line)))
                    path.addLine(to: CGPoint(x: size.width - 18, y: y(line)))
                }
            }
            context.stroke(lines, with: .color(EarscapeConsole.muted.opacity(0.68)), lineWidth: 1)
            context.draw(
                Text(displayed == .treble ? "𝄞" : "𝄢")
                    .font(.system(size: interval * (displayed == .treble ? 5 : 3.4))).foregroundColor(EarscapeConsole.ivory),
                at: CGPoint(x: 43, y: y(displayed == .treble ? 4 : 5))
            )
            guard displayed == placement.clef else { return }
            let noteY = y(placement.step)
            let support = Path { path in
                for ledger in placement.ledgers {
                    path.move(to: CGPoint(x: noteX - 14, y: y(ledger)))
                    path.addLine(to: CGPoint(x: noteX + 14, y: y(ledger)))
                }
                let x = noteX + (placement.stemUp ? 7 : -7)
                path.move(to: CGPoint(x: x, y: noteY))
                path.addLine(to: CGPoint(x: x, y: noteY + (placement.stemUp ? -1 : 1) * interval * 2.7))
            }
            context.stroke(support, with: .color(EarscapeConsole.ivory), lineWidth: 1.4)
            context.fill(
                Path(ellipseIn: CGRect(x: noteX - 8, y: noteY - 5, width: 16, height: 10)),
                with: .color(EarscapeConsole.ivory)
            )
            if placement.accidental != .none {
                context.draw(
                    Text(placement.accidental == .sharp ? "♯" : "♭")
                        .font(.system(size: interval * 1.5)).foregroundColor(EarscapeConsole.ivory),
                    at: CGPoint(x: noteX - 24, y: noteY)
                )
            }
        }
        .frame(height: clef == .grand ? 118 : 150)
        .accessibilityHidden(true)
    }
}
