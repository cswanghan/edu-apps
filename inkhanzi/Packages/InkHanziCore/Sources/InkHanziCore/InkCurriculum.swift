import EduContent
import EduStore
import Foundation

public enum InkCurriculumSeries: String, CaseIterable, Identifiable, Sendable {
    case primary
    case hsk

    public var id: Self { self }

    public var productID: String {
        switch self {
        case .primary: "com.hanwang.inkhanzi.pack.primary_sync"
        case .hsk: "com.hanwang.inkhanzi.pack.hsk"
        }
    }

    public func isUnlocked(by snapshot: EntitlementSnapshot) -> Bool {
        snapshot.isPro || snapshot.activeProductIDs.contains(productID)
    }
}

public struct InkCurriculumVolume: Codable, Equatable, Identifiable, Sendable {
    public enum Term: Int, Codable, Sendable {
        case first = 1
        case second = 2
    }

    public let level: Int
    public let term: Term?
    public let characters: String
    public let source: URL
    public let edition: String

    public var id: String { "\(level)-\(term?.rawValue ?? 0)" }
}

public struct InkCurriculum: Sendable {
    public let volumes: [InkCurriculumVolume]
    public let characters: Set<String>
    public let trialCharacters: Set<String>

    public func permits(_ character: String, unlocked: Bool) -> Bool {
        (unlocked ? characters : trialCharacters).contains(character)
    }

    public static let hsk = load("hsk_gf0025_2021", expectedIDs: (1...6).map { "\($0)-0" })
    public static let primary = load("primary_character_volumes", expectedIDs: (1...6).flatMap { ["\($0)-1", "\($0)-2"] })

    public static let availableSeries = InkCurriculumSeries.allCases.filter { !catalog(for: $0).volumes.isEmpty }

    public static func catalog(for series: InkCurriculumSeries) -> Self {
        switch series {
        case .hsk: hsk
        case .primary: primary
        }
    }

    private static func load(_ resource: String, expectedIDs: [String]) -> Self {
        guard let volumes = try? BundleContentLoader.load(
            [InkCurriculumVolume].self, resource: resource, bundle: .module
        ), volumes.map(\.id) == expectedIDs,
           volumes.allSatisfy({ !$0.characters.isEmpty && $0.source.scheme == "https" }) else {
            return Self(volumes: [], characters: [], trialCharacters: [])
        }
        var ordered: [String] = []
        var characters: Set<String> = []
        for volume in volumes {
            for character in volume.characters.map(String.init) where characters.insert(character).inserted {
                ordered.append(character)
            }
        }
        return Self(volumes: volumes, characters: characters, trialCharacters: Set(ordered.prefix(3)))
    }
}
