import CoreGraphics

public enum StrokeOutline {
    /// Reads the absolute SVG path commands used by the bundled stroke source.
    /// The returned path uses the same right/down unit square as the medians.
    public static func path(_ source: String) -> CGPath? {
        let tokens = source.split(whereSeparator: \.isWhitespace)
        var next = tokens.startIndex
        let path = CGMutablePath()
        var hasStarted = false

        func readPoint() -> CGPoint? {
            guard next + 1 < tokens.endIndex,
                  let x = Double(tokens[next]), let y = Double(tokens[next + 1]),
                  x.isFinite, y.isFinite else { return nil }
            next += 2
            return CGPoint(x: x / 1_024, y: (900 - y) / 1_024)
        }

        while next < tokens.endIndex {
            let command = tokens[next]
            next += 1
            switch command {
            case "M":
                guard let point = readPoint() else { return nil }
                path.move(to: point)
                hasStarted = true
            case "L":
                guard hasStarted, let point = readPoint() else { return nil }
                path.addLine(to: point)
            case "Q":
                guard hasStarted, let control = readPoint(), let point = readPoint() else { return nil }
                path.addQuadCurve(to: point, control: control)
            case "C":
                guard hasStarted, let first = readPoint(), let second = readPoint(), let point = readPoint()
                else { return nil }
                path.addCurve(to: point, control1: first, control2: second)
            case "Z":
                guard hasStarted else { return nil }
                path.closeSubpath()
            default:
                return nil
            }
        }
        return path.isEmpty ? nil : path.copy()
    }
}
