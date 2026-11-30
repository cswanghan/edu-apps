import CoreGraphics
import EduStore
import Testing
@testable import InkHanziCore

@Test func everyHSKChapterMatchesTheEditionAndHasRenderableStrokes() throws {
    let catalog = InkCurriculum.hsk
    let archive = try #require(HanziArchive.bundled)
    #expect(catalog.volumes.map(\.level) == Array(1...6))
    #expect(catalog.volumes.allSatisfy { $0.edition == "GF 0025–2021" && $0.source.host() == "www.moe.gov.cn" })
    #expect(catalog.volumes.allSatisfy { $0.term == nil && $0.characters.count == 300 })
    #expect(catalog.characters.count == 1_800)
    for glyph in catalog.characters {
        let entry = try archive.lesson(for: glyph)
        let lesson = try #require(entry)
        #expect(lesson.glyph == glyph && !lesson.strokes.isEmpty)
    }
}

@Test func threeTrialCharactersAndCoursePurchasesRemainIndependent() throws {
    let hsk = InkCurriculum.hsk
    #expect(hsk.trialCharacters == ["爱", "八", "爸"])
    #expect(hsk.permits("爱", unlocked: false))
    #expect(!hsk.permits("吧", unlocked: false))
    #expect(hsk.permits("吧", unlocked: true))
    #expect(!hsk.permits("☀", unlocked: true))

    let hskAccess = EntitlementSnapshot(activeProductIDs: [InkCurriculumSeries.hsk.productID])
    let primaryAccess = EntitlementSnapshot(activeProductIDs: [InkCurriculumSeries.primary.productID])
    #expect(InkCurriculumSeries.hsk.isUnlocked(by: hskAccess))
    #expect(!InkCurriculumSeries.primary.isUnlocked(by: hskAccess))
    #expect(!InkCurriculumSeries.hsk.isUnlocked(by: primaryAccess))
    #expect(InkCurriculumSeries.allCases.allSatisfy { $0.isUnlocked(by: .init(isPro: true)) })
}

@Test func hskPreviewRendersAReadableA4PDFUsingArchiveStrokes() throws {
    let archive = try #require(HanziArchive.bundled)
    let lessons = try archive.customCopybook("爱八爸")
    let data = try CopybookPDF.render(lessons, title: "HSK", nameLine: "Name", dateLine: "Date")
    let provider = try #require(CGDataProvider(data: data as CFData))
    let pdf = try #require(CGPDFDocument(provider))
    #expect(pdf.numberOfPages == 1)
    let page = try #require(pdf.page(at: 1))
    let media = page.getBoxRect(.mediaBox)
    #expect(abs(media.width - 595) < 1 && abs(media.height - 842) < 1)
}
