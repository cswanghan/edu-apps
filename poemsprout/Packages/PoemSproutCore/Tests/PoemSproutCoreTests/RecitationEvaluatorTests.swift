import PoemSproutCore
import Testing

@Test func recitationToleratesHomophonesAndPunctuation() {
    let poem = Poem.library[0]
    let altered = "远上寒山石径邪，白云声处有人家。停车坐爱枫林晚，霜叶红于二月花！"
    let result = RecitationEvaluator.evaluate(altered, against: poem)
    #expect(result.accuracy == 1)
    #expect(result.matchedByLine == [7, 7, 7, 7])
}

@Test func recitationKeepsWordOrderAndDoesNotReuseTheSameCharacter() {
    let poem = Poem.library[1]
    let result = RecitationEvaluator.evaluate("床前明月光。游子", against: poem)
    #expect(result.matchedByLine[0] == 5)
    #expect(result.matchedCharacters < 20)
    #expect(RecitationEvaluator.evaluate("", against: poem).matchedCharacters == 0)
}
