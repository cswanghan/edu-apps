import InkHanziCore
import Testing

@Test func licensedArchiveVerifiesItsManifestAndServesRealStrokes() throws {
    let archive = try #require(HanziArchive.bundled)
    let manifest = try HanziArchive.verifyBundledManifest()
    #expect(manifest.itemCount >= 9_000)
    #expect(HanziArchive.licenseText?.hasPrefix("ARPHIC PUBLIC LICENSE") == true)
    let lookup = try archive.lesson(for: "永")
    let lesson = try #require(lookup)
    #expect(lesson.strokes.count == 5)
    #expect(lesson.pinyin == "yǒng")
    #expect(lesson.strokes.allSatisfy { $0.outline.flatMap(StrokeOutline.path) != nil })
    #expect(try archive.search("永").first?.glyph == "永")
    #expect(try archive.search("yong", limit: 100).contains { $0.glyph == "永" })
    #expect(try archive.search("' OR 1=1 --").isEmpty)
    #expect(try archive.search("%").isEmpty)
    #expect(try archive.lesson(for: "not a glyph") == nil)
    #expect(try archive.lesson(for: "X") == nil)
}

@Test func freeGlyphsExistInTheOfflineArchive() throws {
    let archive = try #require(HanziArchive.bundled)
    #expect(Set(InkLesson.freeGlyphs).count == 100)
    let loaded = try InkLesson.freeGlyphs.compactMap { try archive.lesson(for: $0) }
    #expect(loaded.count == 100)
    #expect(loaded.allSatisfy {
        $0.strokes.allSatisfy { !$0.median.isEmpty && $0.outline.flatMap(StrokeOutline.path) != nil }
    })
}

@Test func malformedSVGCommandsRejectInsteadOfDrawingAFakeStroke() {
    #expect(StrokeOutline.path("M 440 788 Q 497 731 535 718 L 440 788 Z") != nil)
    #expect(StrokeOutline.path("M 440 788 Q 497 731 Z") == nil)
    #expect(StrokeOutline.path("L 440 788") == nil)
    #expect(StrokeOutline.path("M infinity 3") == nil)
    #expect(StrokeOutline.path("") == nil)
}

@Test func customCopybookPreservesNameOrderAndRejectsPartialResults() throws {
    let archive = try #require(HanziArchive.bundled)
    #expect(try archive.customCopybook(" 王  明明 ").map(\.glyph) == ["王", "明", "明"])
    #expect(throws: CustomCopybookError.missingCharacter("A")) { try archive.customCopybook("王A") }
    #expect(throws: CustomCopybookError.invalidLength) { try archive.customCopybook("   ") }
    #expect(throws: CustomCopybookError.invalidLength) {
        try archive.customCopybook(String(repeating: "明", count: 21))
    }
}
