import Testing
@testable import AnatomiaCore

@Test func suppliedCorpusHasUniqueSourcedStructuresAndAllThreeClickableProjections() throws {
    let atlas = try #require(BodyAtlas.bundled)
    let structures = atlas.structures
    #expect(structures.count == 400)
    #expect(Set(structures.map(\.id)).count == structures.count)
    #expect(Set(structures.map(\.english)).count == structures.count)
    #expect(Set(structures.map(\.ta2)).count == structures.count)
    #expect(Set(structures.map(\.components)).count == structures.count)
    #expect(structures.allSatisfy { $0.chinese?.isEmpty == false && !$0.latin.isEmpty && !$0.components.isEmpty })
    #expect(Set(structures.map(\.system)) == Set(AnatomySystem.allCases))
    #expect(atlas.search("", in: .skeletal).count == 50)

    for projection in ThoraxProjection.allCases {
        let viewport = try #require(atlas.viewport(projection: projection, systems: Set(AnatomySystem.allCases)))
        #expect(viewport.structures.count == 400)
        #expect(viewport.skin.contains(viewport.skin.anchor))
        for item in viewport.structures {
            #expect(item.shape.contains(item.shape.anchor))
            #expect(viewport.hit(at: item.shape.anchor, depth: 0, selected: item.id, isolated: true)?.id == item.id)
        }
    }
}

@Test func termAndModelNumbersLeadToTheSameSourcedAnatomicalStructure() throws {
    let atlas = try #require(BodyAtlas.bundled)
    #expect(atlas.search("TA2-1129").first?.sourceName == "sternum")
    #expect(atlas.search("Mandibula", in: .skeletal).contains { $0.id == 52748 && $0.chinese == "下颌骨" })
    #expect(atlas.search("FMA7088").first?.chinese == "心脏")
    #expect(atlas.search("气管").contains { $0.ta2 == 3213 })
    #expect(atlas.search("FMA7088", in: .skeletal).isEmpty)
    #expect(atlas.search("  TA2-3425  ").first?.sourceName == "urethra")
}

@Test func realGeometryFlipsForPosteriorAndRetainsAnatomicDepth() throws {
    let atlas = try #require(BodyAtlas.bundled)
    let anterior = try #require(atlas.viewport(projection: .anterior, systems: [.circulatory, .skeletal, .respiratory]))
    let posterior = try #require(atlas.viewport(projection: .posterior, systems: [.respiratory]))
    let lungs = try #require(anterior.structures.first { $0.structure.english == "Left lung" })
    let reversed = try #require(posterior.structures.first { $0.id == lungs.id })
    #expect(lungs.shape.bounds.center.x > 0)
    #expect(reversed.shape.bounds.center.x < 0)
    #expect(abs(lungs.shape.bounds.center.x + reversed.shape.bounds.center.x) < 5)

    let sternum = try #require(anterior.structures.first { $0.structure.english == "Sternum" })
    let heart = try #require(anterior.structures.first { $0.structure.english == "Heart" })
    #expect(sternum.shape.depth > heart.shape.depth)
    #expect(anterior.visible(depth: 4, selected: nil, isolated: false).allSatisfy { $0.structure.system.layer == .visceral })
}

@Test func pinQuizAllowsOnlyVisibleNeighborsAndAnchorsStayOnTheRealStructure() throws {
    let atlas = try #require(BodyAtlas.bundled)
    let atlasView = try #require(atlas.viewport(projection: .anterior, systems: [.skeletal]))
    let target = try #require(atlasView.structures.first { $0.structure.english == "Sternum" })
    let choices = atlasView.quizChoices(for: target.id)
    #expect(choices.count == 4)
    let frame = choices.dropFirst().reduce(target.shape.bounds) { bounds, id in
        bounds.union(atlasView.structures.first { $0.id == id }!.shape.bounds)
    }.fitted(to: 1.1, padding: 20)
    let viewport = frame.project(target.shape.anchor)
    #expect(abs(frame.unproject(viewport).x - target.shape.anchor.x) < 0.001)
    #expect(atlasView.hit(at: target.shape.anchor, depth: 3, selected: nil, isolated: false, matching: Set(choices))?.id == target.id)
    var quiz = AnatomyQuizRound(mode: .pin, structureIDs: [target.id])
    #expect(quiz.submit(-1, allowed: Set(choices)) == nil)
    #expect(quiz.submit(choices[1], allowed: Set(choices))?.isCorrect == false)
}
