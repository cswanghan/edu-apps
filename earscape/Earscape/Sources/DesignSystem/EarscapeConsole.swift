import EarscapeCore
import SwiftUI

enum EarscapeConsole {
    static let walnut = Color(red: 26 / 255, green: 22 / 255, blue: 19 / 255)
    static let panel = Color(red: 38 / 255, green: 33 / 255, blue: 29 / 255)
    static let edge = Color(red: 58 / 255, green: 51 / 255, blue: 45 / 255)
    static let amber = Color(red: 245 / 255, green: 166 / 255, blue: 35 / 255)
    static let ivory = Color(red: 244 / 255, green: 239 / 255, blue: 230 / 255)
    static let muted = Color(red: 156 / 255, green: 146 / 255, blue: 136 / 255)
    static let mint = Color(red: 52 / 255, green: 211 / 255, blue: 153 / 255)
}

struct ConsolePanel: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(EarscapeConsole.panel, in: .rect(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(EarscapeConsole.edge)
                    .allowsHitTesting(false)
            }
    }
}

struct ConsoleActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 12)
            .foregroundStyle(EarscapeConsole.walnut)
            .background(EarscapeConsole.amber.opacity(configuration.isPressed ? 0.8 : 1), in: .rect(cornerRadius: 7))
    }
}

struct TrebleStaffView: View {
    let target: PitchNote

    var body: some View {
        Canvas { context, size in
            let placement = TrebleStaffPosition(target)
            let space = min(size.height / 8, 15)
            let bottom = size.height / 2 + 2 * space
            let noteX = size.width * 0.63
            func y(for step: Int) -> CGFloat {
                bottom - CGFloat(step) * space / 2
            }

            let lines = Path { path in
                for line in stride(from: 0, through: 8, by: 2) {
                    path.move(to: CGPoint(x: 18, y: y(for: line)))
                    path.addLine(to: CGPoint(x: size.width - 18, y: y(for: line)))
                }
            }
            context.stroke(lines, with: .color(EarscapeConsole.muted.opacity(0.68)), lineWidth: 1)
            context.draw(
                Text("𝄞").font(.system(size: space * 5.2)).foregroundColor(EarscapeConsole.ivory),
                at: CGPoint(x: 40, y: y(for: 4))
            )
            let head = CGRect(x: noteX - 8, y: y(for: placement.step) - 5, width: 16, height: 10)
            context.fill(Path(ellipseIn: head), with: .color(EarscapeConsole.ivory))
            let support = Path { path in
                for ledger in placement.ledgerLines {
                    path.move(to: CGPoint(x: noteX - 14, y: y(for: ledger)))
                    path.addLine(to: CGPoint(x: noteX + 14, y: y(for: ledger)))
                }
                let x = noteX + (placement.stemUp ? 7 : -7)
                path.move(to: CGPoint(x: x, y: head.midY))
                path.addLine(to: CGPoint(x: x, y: head.midY + (placement.stemUp ? -1 : 1) * space * 2.7))
            }
            context.stroke(support, with: .color(EarscapeConsole.ivory), lineWidth: 1.4)
        }
        .frame(minHeight: 150)
        .modifier(ConsolePanel())
        .accessibilityLabel(Text(LocalizedStringKey("ears.staff.step.\(TrebleStaffPosition(target).step)")))
    }
}
