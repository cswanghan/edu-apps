import EarscapeCore
import SwiftUI

struct PitchMeterView: View {
    let frame: SmoothedPitchFrame?

    private var measurementColor: Color {
        frame?.isTargetMatched == true ? EarscapeConsole.mint : EarscapeConsole.amber
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("ears.pitch.title").font(.headline)
                Spacer()
                if let frame {
                    HStack(spacing: 7) {
                        Text(frame.frequencyHz, format: .number.precision(.fractionLength(1)))
                        Text("Hz")
                        Text(frame.centsOffset, format: .number.sign(strategy: .always()).precision(.fractionLength(0)))
                        Text("¢")
                    }
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(measurementColor)
                    .accessibilityLabel(Text("ears.pitch.readout \(frame.frequencyHz, specifier: "%.1f") \(frame.centsOffset, specifier: "%+.0f")"))
                }
            }

            dial
                .frame(height: 114)
                .accessibilityHidden(true)

            ProgressView("ears.pitch.hold", value: frame?.lockProgress ?? 0)
                .tint(measurementColor)
            if frame?.isLocked == true {
                Label("ears.pitch.locked", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(EarscapeConsole.mint)
            } else if frame == nil {
                Text("ears.pitch.noSignal")
                    .font(.subheadline)
                    .foregroundStyle(EarscapeConsole.muted)
            }
        }
        .padding(14)
        .modifier(ConsolePanel())
    }

    private var dial: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height - 13)
            let radius = min(size.width / 2 - 14, size.height - 22)
            guard radius > 0 else { return }

            func point(cents: Double, distance: CGFloat) -> CGPoint {
                let angle = (-90 + 1.4 * cents) * .pi / 180
                return CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
            }

            for tick in stride(from: -50, through: 50, by: 5) {
                let cents = Double(tick)
                let inTune = abs(cents) <= PitchStabilityFilter.toleranceCents
                let length: CGFloat = tick.isMultiple(of: 10) ? 9 : 5
                let segment = Path { path in
                    path.move(to: point(cents: cents, distance: radius - length))
                    path.addLine(to: point(cents: cents, distance: radius))
                }
                context.stroke(segment, with: .color(inTune ? EarscapeConsole.mint : EarscapeConsole.muted), lineWidth: 1.2)
            }

            if let frame {
                let cents = min(50, max(-50, frame.centsOffset))
                let needle = Path { path in
                    path.move(to: center)
                    path.addLine(to: point(cents: cents, distance: radius - 15))
                }
                context.stroke(needle, with: .color(measurementColor), style: .init(lineWidth: 2, lineCap: .round))
            }
            context.fill(Path(ellipseIn: CGRect(x: center.x - 4, y: center.y - 4, width: 8, height: 8)), with: .color(measurementColor))
        }
    }
}
