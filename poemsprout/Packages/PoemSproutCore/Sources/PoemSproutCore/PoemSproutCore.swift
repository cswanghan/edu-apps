import Foundation

public struct Poem: Identifiable, Equatable, Sendable {
    public struct Line: Codable, Equatable, Sendable {
        public let text: String
        public let pinyin: [String]
    }

    public struct Question: Equatable, Sendable {
        public let prompt: String
        public let options: [String]
        public let answer: String

        public func accepts(_ option: String) -> Bool { answer == option }
    }

    public let id: String
    public let title: String
    public let author: String
    public let lines: [Line]
    public let gloss: String
    public let question: Question

    static let originalLibrary: [Poem] = [
        Poem(
            id: "mountain-path", title: "山行", author: "唐 · 杜牧",
            lines: [
                Line(text: "远上寒山石径斜", pinyin: ["yuǎn", "shàng", "hán", "shān", "shí", "jìng", "xié"]),
                Line(text: "白云生处有人家", pinyin: ["bái", "yún", "shēng", "chù", "yǒu", "rén", "jiā"]),
                Line(text: "停车坐爱枫林晚", pinyin: ["tíng", "chē", "zuò", "ài", "fēng", "lín", "wǎn"]),
                Line(text: "霜叶红于二月花", pinyin: ["shuāng", "yè", "hóng", "yú", "èr", "yuè", "huā"])
            ],
            gloss: "一条石头小路通向秋天的山里，白云升起的地方有人家。诗人停下车来看晚霞里的枫林，觉得经霜的叶子比春花还红。",
            question: Question(prompt: "停车坐爱枫林晚，下一句是？", options: ["霜叶红于二月花", "白云生处有人家", "远上寒山石径斜"], answer: "霜叶红于二月花")
        ),
        Poem(
            id: "quiet-night", title: "静夜思", author: "唐 · 李白",
            lines: [
                Line(text: "床前明月光", pinyin: ["chuáng", "qián", "míng", "yuè", "guāng"]),
                Line(text: "疑是地上霜", pinyin: ["yí", "shì", "dì", "shàng", "shuāng"]),
                Line(text: "举头望明月", pinyin: ["jǔ", "tóu", "wàng", "míng", "yuè"]),
                Line(text: "低头思故乡", pinyin: ["dī", "tóu", "sī", "gù", "xiāng"])
            ],
            gloss: "月光照在床前，白得像地上的霜。抬头看见月亮，低头就想起了家乡。",
            question: Question(prompt: "举头望明月，下一句是？", options: ["床前明月光", "低头思故乡", "疑是地上霜"], answer: "低头思故乡")
        ),
        Poem(
            id: "spring-morning", title: "春晓", author: "唐 · 孟浩然",
            lines: [
                Line(text: "春眠不觉晓", pinyin: ["chūn", "mián", "bù", "jué", "xiǎo"]),
                Line(text: "处处闻啼鸟", pinyin: ["chù", "chù", "wén", "tí", "niǎo"]),
                Line(text: "夜来风雨声", pinyin: ["yè", "lái", "fēng", "yǔ", "shēng"]),
                Line(text: "花落知多少", pinyin: ["huā", "luò", "zhī", "duō", "shǎo"])
            ],
            gloss: "春天睡得香，不知不觉天亮了，周围都是鸟叫声。昨夜听到风雨，不知道有多少花落了。",
            question: Question(prompt: "夜来风雨声，下一句是？", options: ["处处闻啼鸟", "春眠不觉晓", "花落知多少"], answer: "花落知多少")
        )
    ] + additionalClassics

    public static func daily(at date: Date, calendar: Calendar = .current, hasMembership: Bool = false) -> Poem {
        let library = accessible(hasMembership: hasMembership)
        guard date.timeIntervalSinceReferenceDate.isFinite,
              let day = calendar.ordinality(of: .day, in: .era, for: calendar.startOfDay(for: date)),
              day > 0 else {
            return library[0]
        }
        return library[(day - 1) % library.count]
    }
}
