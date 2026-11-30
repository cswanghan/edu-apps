import CoreGraphics
import CoreText
import EduPDF
import Foundation

public enum CopybookPDF {
    public static func render(
        _ lessons: [InkLesson], title: String, nameLine: String, dateLine: String,
        grid: PDFGridStyle = .rice, columns: Int = 10
    ) throws -> Data {
        guard !lessons.isEmpty, [8, 10, 12].contains(columns) else { throw PDFCanvasError.invalidPage }
        let page = PDFPageSpec.a4
        let cell = page.content.width / CGFloat(columns)
        let rowHeight = cell + 26
        let rowsPerPage = min(9, Int((page.content.height - 58) / rowHeight))
        let pages = lessons.count / rowsPerPage + (lessons.count % rowsPerPage == 0 ? 0 : 1)

        return try PDFCanvasBuilder.render(pageCount: pages, page: page) { context, box, index in
            draw(title, size: 18, point: CGPoint(x: box.minX, y: box.maxY - 20), in: context)
            draw("\(nameLine)    \(dateLine)", size: 11,
                 point: CGPoint(x: box.minX, y: box.maxY - 41), in: context)
            let first = index * rowsPerPage
            let entries = lessons[first..<min(lessons.count, first + rowsPerPage)]
            for (row, lesson) in entries.enumerated() {
                let baseline = box.maxY - 58 - CGFloat(row) * rowHeight
                draw(lesson.pinyin, size: 10, point: CGPoint(x: box.minX, y: baseline - 10), in: context)
                for column in 0..<columns {
                    let rect = CGRect(
                        x: box.minX + CGFloat(column) * cell, y: baseline - cell - 16,
                        width: cell, height: cell
                    )
                    context.setStrokeColor(gray: 0.72, alpha: 1)
                    context.setLineWidth(0.5)
                    PDFGridPrimitives.drawWritingGrid(rect, style: grid, in: context)
                    if column < 4 {
                        let tones: [CGFloat] = [0.10, 0.78, 0.84, 0.90]
                        drawCharacter(lesson, in: rect.insetBy(dx: cell * 0.07, dy: cell * 0.07),
                                      gray: tones[column], context: context)
                    }
                }
            }
            draw("\(index + 1) / \(pages)", size: 9,
                 point: CGPoint(x: box.maxX - 32, y: box.minY - 18), in: context)
        }
    }

    private static func draw(_ string: String, size: CGFloat, point: CGPoint, in context: CGContext) {
        let font = CTFontCreateUIFontForLanguage(.system, size, "zh-Hans" as CFString)
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font as Any
        ]
        PDFCanvasBuilder.drawText(NSAttributedString(string: string, attributes: attributes), at: point, in: context)
    }

    private static func drawCharacter(_ lesson: InkLesson, in rect: CGRect, gray: CGFloat, context: CGContext) {
        context.setFillColor(gray: gray, alpha: 1)
        context.setStrokeColor(gray: gray, alpha: 1)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.setLineWidth(rect.width * 0.044)
        var transform = CGAffineTransform(a: rect.width, b: 0, c: 0, d: -rect.height, tx: rect.minX, ty: rect.maxY)
        for stroke in lesson.strokes {
            if let raw = stroke.outline, let path = StrokeOutline.path(raw)?.copy(using: &transform) {
                context.addPath(path)
                context.fillPath()
            } else if let first = stroke.median.first {
                context.move(to: CGPoint(x: first.x, y: first.y).applying(transform))
                for point in stroke.median.dropFirst() {
                    context.addLine(to: CGPoint(x: point.x, y: point.y).applying(transform))
                }
                context.strokePath()
            }
        }
    }
}
