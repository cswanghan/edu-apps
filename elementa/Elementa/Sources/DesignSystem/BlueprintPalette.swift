import SwiftUI

struct BlueprintPalette {
    let canvas: Color
    let panel: Color
    let key: Color
    let grid: Color
    let rule: Color
    let ink: Color
    let muted: Color
    let accent: Color
    let actionInk: Color
    let warning: Color

    init(notebook: Bool) {
        canvas = Color(blueprint: notebook ? 0xF4F7FA : 0x0B192C)
        panel = Color(blueprint: notebook ? 0xFFFFFF : 0x132743)
        key = Color(blueprint: notebook ? 0xEAF1F8 : 0x1B3559)
        grid = Color(blueprint: notebook ? 0x94A3B8 : 0x2E8BC0)
        rule = grid.opacity(notebook ? 0.42 : 0.55)
        ink = Color(blueprint: notebook ? 0x0F2942 : 0xE8F1F8)
        muted = Color(blueprint: notebook ? 0x4B6584 : 0xA4BDD3)
        accent = Color(blueprint: notebook ? 0x006A9F : 0x38BDF8)
        actionInk = Color(blueprint: notebook ? 0xFFFFFF : 0x0B192C)
        warning = Color(blueprint: notebook ? 0x914C04 : 0xF5AB39)
    }
}

struct BlueprintGridBackground: View {
    let palette: BlueprintPalette

    var body: some View {
        Canvas { context, size in
            var path = Path()
            for x in stride(from: 0.0, through: size.width, by: 24) {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: 0.0, through: size.height, by: 24) {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.stroke(path, with: .color(palette.grid.opacity(0.15)), lineWidth: 0.5)
        }
        .background(palette.canvas)
        .accessibilityHidden(true)
    }
}

private extension Color {
    init(blueprint hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 255) / 255,
            green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255
        )
    }
}

extension View {
    func blueprintPanel(_ palette: BlueprintPalette) -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.panel, in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(palette.rule, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}
