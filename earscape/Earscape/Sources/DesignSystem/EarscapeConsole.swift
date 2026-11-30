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
