import Foundation

public struct InkLesson: Identifiable, Hashable, Sendable {
    public struct Stroke: Hashable, Sendable {
        public let name: String
        public let median: [InkPoint]
        public let outline: String?

        init(name: String, median: [InkPoint], outline: String? = nil) {
            self.name = name
            self.median = median
            self.outline = outline
        }
    }

    public let glyph: String
    public let pinyin: String
    public let radical: String
    public let meaning: String
    public let words: [String]
    public let strokes: [Stroke]
    public var id: String { glyph }
    public static let freeGlyphs = "一二三四五六七八九十人入大小口天工水火日月星云雨风土木金石山川田草花虫鸟鱼牛羊马犬手足眼耳鼻牙目心力身衣食米饭车舟门户书笔字文画写读学左右上下中东西南北里外开关出进来去多少长短高低黑白红黄青绿春夏秋冬".map(String.init)

    public func matches(_ query: String) -> Bool {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let folding: String.CompareOptions = [.diacriticInsensitive, .caseInsensitive]
        return term.isEmpty || glyph.contains(term) || radical.contains(term)
            || pinyin.range(of: term, options: folding) != nil
    }

    public static let starter: [Self] = [
        Self(glyph: "一", pinyin: "yī", radical: "一", meaning: "ink.meaning.one",
             words: ["一天", "一起", "第一"], strokes: [
                Stroke(name: "ink.stroke.horizontal", median: [InkPoint(0.22, 0.52), InkPoint(0.78, 0.48)])
             ]),
        Self(glyph: "二", pinyin: "èr", radical: "二", meaning: "ink.meaning.two",
             words: ["二月", "第二"], strokes: [
                Stroke(name: "ink.stroke.horizontal", median: [InkPoint(0.30, 0.38), InkPoint(0.70, 0.35)]),
                Stroke(name: "ink.stroke.horizontal", median: [InkPoint(0.21, 0.66), InkPoint(0.79, 0.63)])
             ]),
        Self(glyph: "三", pinyin: "sān", radical: "一", meaning: "ink.meaning.three",
             words: ["三月", "第三"], strokes: [
                Stroke(name: "ink.stroke.horizontal", median: [InkPoint(0.29, 0.29), InkPoint(0.71, 0.26)]),
                Stroke(name: "ink.stroke.horizontal", median: [InkPoint(0.34, 0.49), InkPoint(0.66, 0.46)]),
                Stroke(name: "ink.stroke.horizontal", median: [InkPoint(0.20, 0.73), InkPoint(0.80, 0.70)])
             ]),
        Self(glyph: "十", pinyin: "shí", radical: "十", meaning: "ink.meaning.ten",
             words: ["十分", "十月"], strokes: [
                Stroke(name: "ink.stroke.horizontal", median: [InkPoint(0.21, 0.46), InkPoint(0.78, 0.43)]),
                Stroke(name: "ink.stroke.vertical", median: [InkPoint(0.51, 0.19), InkPoint(0.51, 0.83)])
             ]),
        Self(glyph: "人", pinyin: "rén", radical: "人", meaning: "ink.meaning.person",
             words: ["家人", "人们", "行人"], strokes: [
                Stroke(name: "ink.stroke.leftfall", median: [
                    InkPoint(0.53, 0.22), InkPoint(0.48, 0.44), InkPoint(0.40, 0.61), InkPoint(0.22, 0.78)
                ]),
                Stroke(name: "ink.stroke.rightfall", median: [
                    InkPoint(0.49, 0.41), InkPoint(0.60, 0.60), InkPoint(0.78, 0.77)
                ])
             ])
    ]
}
