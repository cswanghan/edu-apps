import CoreGraphics
import CoreText
import Foundation

public struct PDFPageSpec: Equatable, Sendable {
    public let width: CGFloat
    public let height: CGFloat
    public let horizontalMargin: CGFloat
    public let verticalMargin: CGFloat

    public static let a4 = Self(width: 595.2, height: 841.8, horizontalMargin: 42, verticalMargin: 48)
    public static let letter = Self(width: 612, height: 792, horizontalMargin: 42, verticalMargin: 48)

    public init(width: CGFloat, height: CGFloat, horizontalMargin: CGFloat, verticalMargin: CGFloat) {
        self.width = width
        self.height = height
        self.horizontalMargin = horizontalMargin
        self.verticalMargin = verticalMargin
    }

    public var mediaBox: CGRect { CGRect(x: 0, y: 0, width: width, height: height) }
    public var content: CGRect { mediaBox.insetBy(dx: horizontalMargin, dy: verticalMargin) }
}

public enum PDFCanvasError: Error, Equatable {
    case invalidPage
    case unavailableContext
}

public enum PDFCanvasBuilder {
    public static func render(
        pageCount: Int, page: PDFPageSpec = .a4, draw: (CGContext, CGRect, Int) -> Void
    ) throws -> Data {
        guard pageCount > 0, page.width.isFinite, page.height.isFinite,
              page.width > 0, page.height > 0, page.horizontalMargin >= 0, page.verticalMargin >= 0,
              page.horizontalMargin < page.width / 2, page.verticalMargin < page.height / 2
        else { throw PDFCanvasError.invalidPage }

        var mediaBox = page.mediaBox
        let bytes = NSMutableData()
        guard let consumer = CGDataConsumer(data: bytes as CFMutableData),
              let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil)
        else { throw PDFCanvasError.unavailableContext }
        for index in 0..<pageCount {
            context.beginPDFPage(nil)
            draw(context, page.content, index)
            context.endPDFPage()
        }
        context.closePDF()
        return Data(referencing: bytes)
    }

    public static func drawText(_ text: NSAttributedString, at point: CGPoint, in context: CGContext) {
        context.saveGState()
        defer { context.restoreGState() }
        context.textMatrix = .identity
        context.textPosition = point
        CTLineDraw(CTLineCreateWithAttributedString(text), context)
    }
}

public enum PDFGridStyle: String, Codable, CaseIterable, Sendable {
    case field
    case rice
}

public enum PDFGridPrimitives {
    /// Uses the caller's stroke color, thickness, and dash pattern.
    public static func drawWritingGrid(
        _ rect: CGRect, style: PDFGridStyle, in context: CGContext
    ) {
        context.stroke(rect)
        context.saveGState()
        defer { context.restoreGState() }
        context.setLineDash(phase: 0, lengths: [2, 3])
        let lines: [(CGPoint, CGPoint)] = [
            (CGPoint(x: rect.midX, y: rect.minY), CGPoint(x: rect.midX, y: rect.maxY)),
            (CGPoint(x: rect.minX, y: rect.midY), CGPoint(x: rect.maxX, y: rect.midY))
        ]
        for (first, second) in lines {
            context.move(to: first)
            context.addLine(to: second)
        }
        if style == .rice {
            context.move(to: CGPoint(x: rect.minX, y: rect.minY))
            context.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            context.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            context.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        }
        context.strokePath()
    }
}
