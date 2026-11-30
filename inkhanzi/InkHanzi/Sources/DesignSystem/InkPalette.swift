import InkHanziCore
import SwiftUI

struct InkPalette {
    let colorScheme: ColorScheme

    var canvas: Color { color(0xF5EFE3, night: 0x181613) }
    var sheet: Color { color(0xFCF8F0, night: 0x23201B) }
    var ink: Color { color(0x17130E, night: 0xEFE8DA) }
    var secondary: Color { color(0x5C5349, night: 0xA89F91) }
    var ghost: Color { color(0xD8D0C3, night: 0x3A352E) }
    var cinnabar: Color { color(0xB03A2B, night: 0xD45B4B) }
    var grid: Color { color(0xC7D2CC, night: 0x35403B) }
    var border: Color { color(0xAEBEB5, night: 0x46544E) }
    var jade: Color { color(0x3D6B59, night: 0x5FA188) }
    var actionInk: Color { color(0xFFFFFF, night: 0x181613) }

    private func color(_ day: UInt32, night: UInt32) -> Color {
        let hex = colorScheme == .dark ? night : day
        return Color(
            red: Double((hex >> 16) & 255) / 255,
            green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255
        )
    }
}

struct InkBoard: View {
    let palette: InkPalette
    let diagonal: Bool
    let ghost: [[InkPoint]]
    let strokes: [[InkPoint]]
    var outlines: [CGPath?] = []
    var inProgress: [InkPoint] = []
    var startPoint: InkPoint?
    var preview: (paths: [[InkPoint]], position: Double)?

    var body: some View {
        Canvas { context, size in
            var centerLines = Path()
            centerLines.move(to: CGPoint(x: size.width / 2, y: 0))
            centerLines.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            centerLines.move(to: CGPoint(x: 0, y: size.height / 2))
            centerLines.addLine(to: CGPoint(x: size.width, y: size.height / 2))
            if diagonal {
                centerLines.move(to: .zero)
                centerLines.addLine(to: CGPoint(x: size.width, y: size.height))
                centerLines.move(to: CGPoint(x: size.width, y: 0))
                centerLines.addLine(to: CGPoint(x: 0, y: size.height))
            }
            context.stroke(centerLines, with: .color(palette.grid), style: StrokeStyle(lineWidth: 1, dash: [4, 5]))
            let brush = StrokeStyle(lineWidth: size.width * 0.038, lineCap: .round, lineJoin: .round)
            for (index, stroke) in ghost.enumerated() {
                if let outline = outline(at: index, in: size) {
                    context.fill(outline, with: .color(palette.ghost))
                } else {
                    context.stroke(path(stroke, in: size), with: .color(palette.ghost), style: brush)
                }
            }
            for (index, stroke) in strokes.enumerated() {
                if let outline = outline(at: index, in: size) {
                    context.fill(outline, with: .color(palette.ink))
                } else {
                    context.stroke(path(stroke, in: size), with: .color(palette.ink), style: brush)
                }
            }
            if let preview {
                for (index, stroke) in preview.paths.enumerated() {
                    let portion = min(max(preview.position - Double(index), 0), 1)
                    if portion > 0 {
                        let trail = path(stroke, in: size).trimmedPath(from: 0, to: portion)
                        if let outline = outline(at: index, in: size) {
                            if portion == 1 {
                                context.fill(outline, with: .color(palette.ink))
                            } else {
                                var clipped = context
                                clipped.clip(to: outline)
                                clipped.stroke(
                                    trail, with: .color(palette.ink),
                                    style: StrokeStyle(lineWidth: size.width * 0.13, lineCap: .round, lineJoin: .round)
                                )
                            }
                        } else {
                            context.stroke(trail, with: .color(palette.ink), style: brush)
                        }
                    }
                }
            }
            context.stroke(path(inProgress, in: size), with: .color(palette.ink), style: brush)
            if let startPoint {
                let center = point(startPoint, in: size)
                context.fill(
                    Path(ellipseIn: CGRect(x: center.x - 4, y: center.y - 4, width: 8, height: 8)),
                    with: .color(palette.cinnabar)
                )
            }
        }
        .background(palette.sheet)
        .clipShape(.rect(cornerRadius: 6))
        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(palette.border, lineWidth: 1) }
        .aspectRatio(1, contentMode: .fit)
    }

    private func outline(at index: Int, in size: CGSize) -> Path? {
        guard outlines.indices.contains(index), let outline = outlines[index] else { return nil }
        return Path(outline).applying(CGAffineTransform(scaleX: size.width, y: size.height))
    }

    private func point(_ position: InkPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: position.x * size.width, y: position.y * size.height)
    }

    private func path(_ points: [InkPoint], in size: CGSize) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: point(first, in: size))
            for item in points.dropFirst() { path.addLine(to: point(item, in: size)) }
        }
    }
}

struct InkPrimaryButtonStyle: ButtonStyle {
    let palette: InkPalette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 16)
            .foregroundStyle(palette.actionInk)
            .background(palette.cinnabar.opacity(configuration.isPressed ? 0.8 : 1), in: .rect(cornerRadius: 7))
    }
}
