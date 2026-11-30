import CoreGraphics
import EduPDF
import Foundation
import InkHanziCore
import Testing

@Test(arguments: [PDFGridStyle.field, .rice])
func copybookUsesA4AndPaginatesItsRealStrokeRows(_ grid: PDFGridStyle) throws {
    let archive = try #require(HanziArchive.bundled)
    let lookup = try archive.lesson(for: "永")
    let lesson = try #require(lookup)
    let lessons = Array(repeating: lesson, count: 15)
    let data = try CopybookPDF.render(lessons, title: "墨字 · 字帖", nameLine: "姓名 ______", dateLine: "日期 ______", grid: grid)
    #expect(data.starts(with: Data("%PDF-".utf8)))
    let provider = try #require(CGDataProvider(data: data as CFData))
    let document = try #require(CGPDFDocument(provider))
    #expect(document.numberOfPages == 2)
    let first = try #require(document.page(at: 1))
    let box = first.getBoxRect(.mediaBox)
    #expect(abs(box.width - 595.2) < 0.1)
    #expect(abs(box.height - 841.8) < 0.1)
    #expect(data.count > 2_048)
}
