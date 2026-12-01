import EduContent
import EduGeo
import Foundation

public struct AtlasCatalogEntry: Identifiable, Codable, Equatable, Sendable {
    public struct City: Codable, Equatable, Sendable {
        public let english: String
        public let chinese: String?
        public let latitude: Double
        public let longitude: Double
    }

    public let id: String
    public let english: String
    public let chinese: String
    public let continent: String
    public let capital: City?

    public var flag: String? {
        let letters = id.unicodeScalars
        guard letters.count == 2, letters.allSatisfy({ (65...90).contains($0.value) }) else { return nil }
        return String(String.UnicodeScalarView(letters.compactMap { UnicodeScalar(127_397 + $0.value) }))
    }

    public var point: AtlasPlace? {
        guard let capital else { return nil }
        let coordinate = AtlasCoordinate(latitude: capital.latitude, longitude: capital.longitude)
        return AtlasPlace(id: id, city: capital.english, coordinate: coordinate)
    }
}

public enum AtlasCatalog {
    public static let countries = (try? BundleContentLoader.load(
        [AtlasCatalogEntry].self, resource: "countries_195", bundle: .module
    )) ?? []

    public static let provinces = (try? BundleContentLoader.load(
        [AtlasCatalogEntry].self, resource: "china_provinces_34", bundle: .module
    )) ?? []

    public static let worldFeatures = geometry(named: "world_50m")

    static func geometry(named resource: String) -> [GeoFeature] {
        guard let url = Bundle.module.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url, options: .mappedIfSafe)
        else { return [] }
        return (try? GeoJSON.features(from: data)) ?? []
    }
}

public enum AtlasPracticeScope: String, CaseIterable, Identifiable, Sendable {
    case europeanCapitals
    case europeanCountries
    case worldCountries
    case worldCapitals
    case chinaProvinces
    case flags

    public var id: Self { self }

    public var usesCountryBorders: Bool { self == .europeanCountries || self == .worldCountries }

    public var entries: [AtlasCatalogEntry] {
        switch self {
        case .europeanCapitals, .europeanCountries: AtlasCatalog.countries.filter { $0.continent == "Europe" }
        case .worldCapitals, .worldCountries, .flags: AtlasCatalog.countries
        case .chinaProvinces: AtlasCatalog.provinces
        }
    }
}

public enum RegionMapCompliancePolicy {
    public enum Backend: Equatable, Sendable {
        case nativeCompliantMapKit
        case offlineVectorAtlas
    }

    public static func backend(
        storefront: String?, region: String?, scope: AtlasPracticeScope
    ) -> Backend {
        guard scope != .chinaProvinces,
              let storefront = storefront?.uppercased(), isCountryCode(storefront, length: 3),
              storefront != "CHN",
              let region = region?.uppercased(), isCountryCode(region, length: 2),
              Locale.Region.isoRegions.contains(.init(region)), region != "CN"
        else { return .nativeCompliantMapKit }
        return .offlineVectorAtlas
    }

    private static func isCountryCode(_ code: String, length: Int) -> Bool {
        code.utf8.count == length && code.utf8.allSatisfy { (65...90).contains($0) }
    }
}

public struct FlagQuestion: Identifiable, Equatable, Sendable {
    public let target: AtlasCatalogEntry
    public let choices: [AtlasCatalogEntry]
    public var id: String { target.id }
}

public enum FlagQuiz {
    public static func questions<R: RandomNumberGenerator>(
        from entries: [AtlasCatalogEntry], count: Int, using generator: inout R
    ) -> [FlagQuestion] {
        let pool = entries.filter { $0.flag != nil }
        guard pool.count >= 4, count > 0 else { return [] }
        return pool.shuffled(using: &generator).prefix(count).map { entry in
            let candidates = pool.filter { $0.id != entry.id }.shuffled(using: &generator)
            return FlagQuestion(target: entry, choices: ([entry] + candidates.prefix(3)).shuffled(using: &generator))
        }
    }
}
