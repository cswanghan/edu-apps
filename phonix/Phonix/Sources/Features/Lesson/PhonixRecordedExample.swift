import Foundation
import PhonixCore

struct PhonixRecordedExample: Identifiable {
    let id: String
    let lesson: String
    let label: String
    let accent: PhonixAccent
    var isSentence = false

    var url: URL? { Bundle.main.url(forResource: id, withExtension: "m4a") }

    static let catalog: [Self] = [
        .init(id: "ga-english", lesson: "kit", label: "English", accent: .american),
        .init(id: "ga-i", lesson: "price", label: "I", accent: .american),
        .init(id: "ga-thin", lesson: "theta", label: "thin", accent: .american),
        .init(id: "ga-this", lesson: "eth", label: "this", accent: .american),
        .init(id: "ga-tree", lesson: "tr", label: "tree", accent: .american),
        .init(id: "aru-ship", lesson: "kit", label: "ship", accent: .british, isSentence: true),
        .init(id: "aru-thin", lesson: "theta", label: "thin", accent: .british, isSentence: true),
        .init(id: "aru-this", lesson: "eth", label: "this", accent: .british, isSentence: true),
        .init(id: "aru-tree", lesson: "tr", label: "tree", accent: .british, isSentence: true)
    ]
}
