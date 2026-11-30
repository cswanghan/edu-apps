import PhonixCore
import SwiftUI

struct PhonixPalette {
    let scheme: ColorScheme

    var canvas: Color { color(0xFBF9F5, 0x191715) }
    var surface: Color { color(0xF4EFE6, 0x24211E) }
    var ink: Color { color(0x1E1B18, 0xF5F1EB) }
    var secondary: Color { color(0x665E55, 0xAEA69C) }
    var line: Color { color(0xE5DDD0, 0x3A3530) }
    var contour: Color { color(0x2C2825, 0xDDD6CC) }
    var coral: Color { color(0xE85D4A, 0xF27462) }
    var coralInk: Color { color(0xA93125, 0xF27462) }
    var indigo: Color { color(0x2B4C7E, 0x6B93D6) }
    var buttonInk: Color { color(0xFFFFFF, 0x191715) }
    var jade: Color { color(0x237052, 0x47B087) }

    private func color(_ light: UInt32, _ dark: UInt32) -> Color {
        let hex = scheme == .dark ? dark : light
        return Color(red: Double(hex >> 16) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

struct PhonixDiagram: View, Animatable {
    let start: VowelPose
    let end: VowelPose?
    let place: ArticulationPlace?
    let voiced: Bool
    let palette: PhonixPalette
    nonisolated var progress: Double

    init(lesson: PhonemeLesson, palette: PhonixPalette, progress: Double = 0) {
        start = lesson.pose
        end = lesson.endPose
        place = lesson.place
        voiced = lesson.voiced
        self.palette = palette
        self.progress = progress
    }

    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    private var pose: VowelPose { end.map { start.interpolated(to: $0, progress: progress) } ?? start }

    private var contact: (Double, Double)? {
        switch place {
        case .bilabial: (0.18, 0.52)
        case .labiodental: (0.22, 0.51)
        case .dental: (0.24, 0.47)
        case .alveolar: (0.31, 0.40)
        case .postalveolar: (0.39, 0.35)
        case .velar, .labialVelar: (0.68, 0.37)
        case .glottal: (0.76, 0.83)
        case .palatal: (0.50, 0.34)
        case nil: nil
        }
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 18) {
            Canvas { context, size in
                func p(_ x: Double, _ y: Double) -> CGPoint {
                    CGPoint(x: x * size.width, y: y * size.height)
                }
                let contour = Path { path in
                    path.move(to: p(0.24, 0.39))
                    path.addQuadCurve(to: p(0.70, 0.32), control: p(0.43, 0.15))
                    path.addQuadCurve(to: p(0.80, 0.61), control: p(0.79, 0.36))
                    path.addLine(to: p(0.80, 0.89))
                    path.move(to: p(0.22, 0.45))
                    path.addQuadCurve(to: p(0.14, 0.47), control: p(0.18, 0.42))
                    path.move(to: p(0.14, 0.55))
                    path.addQuadCurve(to: p(0.24, 0.58), control: p(0.19, 0.56))
                    path.addQuadCurve(to: p(0.68, 0.83), control: p(0.33, 0.89))
                    path.move(to: p(0.24, 0.39))
                    path.addLine(to: p(0.22, 0.45))
                }
                context.stroke(contour, with: .color(palette.contour), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))

                let tongue = Path { path in
                    let top = pose.tongueTop
                    path.move(to: p(0.23, 0.57 + pose.jawOpening * 0.12))
                    path.addCurve(to: p(0.73, 0.70), control1: p(top.x, top.y), control2: p(0.65, top.y))
                    path.addQuadCurve(to: p(0.65, 0.79), control: p(0.72, 0.77))
                    path.addQuadCurve(to: p(0.23, 0.57 + pose.jawOpening * 0.12), control: p(0.42, 0.83))
                    path.closeSubpath()
                }
                context.fill(tongue, with: .color(palette.coral.opacity(0.14)))
                context.stroke(tongue, with: .color(palette.coral), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                let voicing = Path { path in
                    for offset in [-5.0, 0.0, 5.0] {
                        let base = p(0.75, 0.85)
                        path.move(to: CGPoint(x: base.x - 4, y: base.y + offset))
                        path.addLine(to: CGPoint(x: base.x + 4, y: base.y + offset))
                    }
                }
                context.stroke(voicing, with: .color(palette.indigo.opacity(voiced ? 1 : 0.22)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                if let contact {
                    let point = p(contact.0, contact.1)
                    let marker = CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6)
                    context.fill(Path(ellipseIn: marker), with: .color(palette.coralInk))
                }
            }
            .aspectRatio(1.27, contentMode: .fit)
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let opening = size.height * (pose.jawOpening < 0.09 ? 0.02 : 0.10 + 0.38 * pose.jawOpening)
                let inset = 6 + pose.lipRounding * 14
                let lips = Path { path in
                    path.move(to: CGPoint(x: inset, y: center.y))
                    path.addQuadCurve(to: CGPoint(x: size.width - inset, y: center.y), control: CGPoint(x: center.x, y: center.y - opening))
                    path.addQuadCurve(to: CGPoint(x: inset, y: center.y), control: CGPoint(x: center.x, y: center.y + opening))
                    path.closeSubpath()
                }
                context.fill(lips, with: .color(palette.coral.opacity(0.14)))
                context.stroke(lips, with: .color(palette.coral), lineWidth: 1.5)
            }
            .frame(width: 68, height: 42)
        }
        .accessibilityHidden(true)
    }
}

struct PhonixPrimaryButton: ButtonStyle {
    let palette: PhonixPalette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 12)
            .foregroundStyle(palette.buttonInk)
            .background(palette.indigo.opacity(configuration.isPressed ? 0.8 : 1), in: .rect(cornerRadius: 10))
    }
}
