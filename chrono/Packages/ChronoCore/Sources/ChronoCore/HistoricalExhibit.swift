import Foundation

public struct ExhibitText: Equatable, Sendable {
    public let english: String
    public let chinese: String

    public init(_ english: String, _ chinese: String) {
        self.english = english
        self.chinese = chinese
    }
}

public struct ExhibitPoint: Equatable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public init(longitude: Double, latitude: Double) {
        x = (longitude + 180) / 360
        y = (70 - latitude) / 130
    }
}

public enum HistoricalTrack: CaseIterable, Sendable {
    case world, china
}

public struct HistoricalEvent: Identifiable, Equatable, Sendable {
    public let id: String
    public let year: Int
    public let track: HistoricalTrack
    public let title: ExhibitText
    public let place: ExhibitText
    public let longitude: Double
    public let latitude: Double
    public let context: ExhibitText
    public let event: ExhibitText
    public let consequence: ExhibitText

    public var point: ExhibitPoint { ExhibitPoint(longitude: longitude, latitude: latitude) }
    public var source: URL? { URL(string: "https://www.wikidata.org/wiki/\(id)") }
}

public enum HistoricalExhibit {
    public static let events: [HistoricalEvent] = [
        .init(
            id: "Q699127", year: 1405, track: .china,
            title: .init("Zheng He's voyages begin", "郑和下西洋"),
            place: .init("Liujiagang, Taicang", "太仓刘家港"),
            longitude: 121.16, latitude: 31.56,
            context: .init("The Yongle emperor commissioned a fleet under Zheng He.", "明成祖命郑和率船队出海。"),
            event: .init("The first voyage began in 1405. Liujiagang served as a departure port.", "1405 年，郑和开启首次航行，刘家港是启航港口之一。"),
            consequence: .init("Seven voyages were made between 1405 and 1433.", "从 1405 年至 1433 年，郑和船队共七次下西洋。")
        ),
        .init(
            id: "Q80290", year: 1420, track: .china,
            title: .init("Forbidden City completed", "紫禁城建成"),
            place: .init("Beijing", "北京"),
            longitude: 116.39, latitude: 39.92,
            context: .init("The Ming court prepared a new imperial palace in Beijing.", "明廷在北京筹建新的皇家宫殿。"),
            event: .init("The palace complex was completed in 1420.", "紫禁城的宫殿建筑群于 1420 年建成。"),
            consequence: .init("It served as an imperial palace in both the Ming and Qing dynasties.", "紫禁城后来成为明、清两代的皇家宫殿。")
        ),
        .init(
            id: "Q160077", year: 1453, track: .world,
            title: .init("Fall of Constantinople", "君士坦丁堡陷落"),
            place: .init("Constantinople", "君士坦丁堡"),
            longitude: 28.98, latitude: 41.01,
            context: .init("Constantinople was the capital of the Byzantine Empire.", "君士坦丁堡是拜占庭帝国的首都。"),
            event: .init("An Ottoman siege ended with the capture of the city in 1453.", "1453 年，奥斯曼军队经过围攻后占领该城。"),
            consequence: .init("The conquest ended the Byzantine Empire.", "此役标志着拜占庭帝国的终结。")
        ),
        .init(
            id: "Q158075", year: 1455, track: .world,
            title: .init("Gutenberg Bible printed", "古腾堡印行《圣经》"),
            place: .init("Mainz", "美因茨"),
            longitude: 8.27, latitude: 50.00,
            context: .init("Johannes Gutenberg worked in Mainz in the mid-fifteenth century.", "十五世纪中叶，约翰内斯·古腾堡在美因茨工作。"),
            event: .init("The Latin Bible was printed with movable type in the 1450s.", "1450 年代，古腾堡以活字印刷出版拉丁文《圣经》。"),
            consequence: .init("Surviving copies document an early major work of European movable-type printing.", "现存版本见证了欧洲活字印刷史上的一项早期代表性成果。")
        ),
        .init(
            id: "Q18280110", year: 1492, track: .world,
            title: .init("Columbus crosses the Atlantic", "哥伦布横渡大西洋"),
            place: .init("Palos de la Frontera", "帕洛斯-德拉弗龙特拉"),
            longitude: -6.89, latitude: 37.23,
            context: .init("Columbus's first voyage sailed west from the Iberian Peninsula.", "哥伦布首次航行从伊比利亚半岛向西出发。"),
            event: .init("The fleet left Palos in August 1492 and reached the Caribbean in October.", "船队于 1492 年 8 月从帕洛斯启航，10 月抵达加勒比地区。"),
            consequence: .init("The crossing was followed by further voyages and European colonization in the Americas.", "此后还有多次航行，欧洲势力逐步在美洲建立殖民地。")
        ),
        .init(
            id: "Q1225170", year: 1519, track: .world,
            title: .init("Magellan–Elcano expedition", "麦哲伦—埃尔卡诺远航"),
            place: .init("Seville", "塞维利亚"),
            longitude: -5.99, latitude: 37.39,
            context: .init("The expedition set out from Seville in 1519.", "1519 年，船队从塞维利亚出发。"),
            event: .init("The expedition crossed the Pacific and continued after Magellan's death.", "船队穿越太平洋，并在麦哲伦去世后继续航行。"),
            consequence: .init("One ship returned under Elcano in 1522, completing the circumnavigation.", "1522 年，一艘船在埃尔卡诺带领下返回，完成环球航行。")
        )
    ]

    public static func search(_ query: String) -> [HistoricalEvent] {
        let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !search.isEmpty else { return events }
        return events.filter { event in
            [event.title.english, event.title.chinese, event.place.english, event.place.chinese,
             String(event.year), event.id].contains { $0.localizedStandardContains(search) }
        }
    }

    public static func nearbyEvents(at point: ExhibitPoint, maxDistance: Double) -> [HistoricalEvent] {
        events
            .map { event in (event, hypot(event.point.x - point.x, event.point.y - point.y)) }
            .filter { $0.1 <= maxDistance }
            .sorted(by: { $0.1 < $1.1 })
            .map(\.0)
    }
}
