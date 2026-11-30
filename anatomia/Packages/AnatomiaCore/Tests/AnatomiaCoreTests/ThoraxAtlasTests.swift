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
