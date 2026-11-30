import Testing
@testable import AnatomiaCore

@Test func continuousPeelAndIsolationChangeVisibility() throws {
    let atlas = ThoraxAtlas.anterior
    let sternum = try #require(atlas.structures.first)
    #expect(ThoraxLayer.bone.opacity(at: 0) == 1)
    #expect(ThoraxLayer.bone.opacity(at: 0.5) == 0.5)
    #expect(ThoraxLayer.bone.opacity(at: 1) == 0)
    #expect(ThoraxLayer.organs.opacity(at: 1.5) == 1)
    #expect(atlas.renderingOpacity(for: sternum, depth: 0, selectedID: 4176, xray: true, isolate: false) == 0.18)
    #expect(atlas.renderingOpacity(for: sternum, depth: 0, selectedID: 4176, xray: true, isolate: true) == 0.08)
    #expect(atlas.renderingOpacity(for: sternum, depth: 0, selectedID: 4176, xray: false, isolate: true) == 0)
    #expect(atlas.renderingOpacity(for: sternum, depth: 2, selectedID: 1129, xray: true, isolate: true) == 1)
}

@Test func frontLayerWinsUntilPeelExposesDeeperStructure() {
    let atlas = ThoraxAtlas.anterior
    let midline = AnatomyPoint(x: 0.515, y: 0.4)
    #expect(atlas.hit(at: midline, depth: 0, selectedID: 1129, isolate: false)?.id == 1129)
    #expect(atlas.hit(at: midline, depth: 1, selectedID: 1129, isolate: false)?.id == 4176)
    #expect(atlas.hit(at: midline, depth: 0, selectedID: 4176, isolate: true)?.id == 4176)
    #expect(atlas.hit(at: .init(x: 0, y: 0), depth: 0, selectedID: 1129, isolate: false) == nil)
}

@Test func narrowOpenContourRespectsTouchTolerance() {
    let path = AnatomyContour(points: [.init(x: 0, y: 0), .init(x: 1, y: 1)], isClosed: false)
    #expect(path.contains(.init(x: 0.49, y: 0.5)))
    #expect(!path.contains(.init(x: 0.49, y: 0.8)))
}

@Test func searchMatchesNamesAndCheckedTerminologyCodes() {
    let atlas = ThoraxAtlas.anterior
    #expect(atlas.search("  ").count == atlas.structures.count)
    #expect(atlas.search("TA2-4176").map(\.id) == [4176])
    #expect(atlas.search("胸骨").map(\.id) == [1129])
    #expect(atlas.search("pulmo").map(\.id) == [3283, 3299])
    #expect(atlas.search("True ribs").map(\.id) == [1106])
    #expect(atlas.search("missing").isEmpty)
}

@Test func separateProjectionsExposeRegionalStructuresInTheirOwnCoordinates() {
    let posterior = ThoraxAtlas.view(.posterior)
    #expect(posterior.search("TA2-1058").first?.contours.count == 12)
    #expect(posterior.search("Sternum").isEmpty)
    #expect(posterior.hit(at: .init(x: 0.5, y: 0.11), depth: 0, selectedID: 1058, isolate: false)?.id == 1058)

    let lateral = ThoraxAtlas.view(.rightLateral)
    #expect(lateral.search("Left lung").isEmpty)
    #expect(lateral.search("TA2-3213").count == 1)
    #expect(ThoraxAtlas.containing(3299, preferring: .rightLateral)?.projection == .anterior)
    #expect(ThoraxAtlas.containing(1058, preferring: .anterior)?.projection == .posterior)
    #expect(ThoraxAtlas.containing(1058, preferring: .rightLateral)?.projection == .rightLateral)
    #expect(ThoraxAtlas.containing(-1, preferring: .posterior) == nil)
}

@Test func trilingualSearchRoutesResultsToAnEligibleProjection() {
    let all = ThoraxSearch.results("  ", preferring: .anterior)
    #expect(Set(all.map(\.id)).count == all.count)
    #expect(all.count == 7)
    #expect(ThoraxSearch.results("ＴＡ２－１０５８", preferring: .anterior).first?.projection == .posterior)
    #expect(ThoraxSearch.results("3213", preferring: .rightLateral).first?.projection == .rightLateral)
    #expect(ThoraxSearch.results("右肺", preferring: .posterior).map(\.id) == [3283])
    #expect(ThoraxSearch.results("Pulmo", preferring: .anterior).map(\.id) == [3283, 3299])
    #expect(ThoraxSearch.results("lung", preferring: .anterior).count == 2)
    #expect(ThoraxSearch.results("unknown anatomy", preferring: .anterior).isEmpty)
}

@Test func cameraClampsZoomAndMapsTouchesBackToTheOriginalAtlas() {
    let camera = AnatomyCamera(scale: 10, offset: .init(x: 0.14, y: -0.17))
    #expect(camera.scale == 5)
    let original = AnatomyPoint(x: 0.515, y: 0.4)
    let mapped = camera.project(original)
    let restored = camera.unproject(mapped)
    #expect(abs(restored.x - original.x) < 0.000_001)
    #expect(abs(restored.y - original.y) < 0.000_001)
    #expect(ThoraxAtlas.anterior.hit(at: restored, depth: 0, selectedID: 1129, isolate: false)?.id == 1129)
    #expect(AnatomyCamera(scale: .nan, offset: .init(x: .infinity, y: -5)) == AnatomyCamera())
    let bounded = AnatomyCamera(scale: 2, offset: .init(x: 4, y: -5))
    #expect(bounded.offset == AnatomyPoint(x: 0.5, y: -0.5))
}
