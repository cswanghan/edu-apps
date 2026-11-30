import Testing
@testable import AtlasGoCore

@Test func bundledCatalogAndVectorFeaturesCoverTheSameCountries() {
    let countries = AtlasCatalog.countries
    let features = AtlasCatalog.worldFeatures
    let provinces = AtlasCatalog.provinces
    #expect(countries.count == 195)
    #expect(features.count == 195)
    #expect(Set(countries.map(\.id)).count == countries.count)
    #expect(Set(features.map(\.id)) == Set(countries.map(\.id)))
    #expect(Set(countries.filter { $0.capital == nil }.map(\.id)) == ["GQ", "IL", "NR", "PS"])
    #expect(countries.first { $0.id == "KZ" }?.capital?.english == "Astana")
    #expect(provinces.count == 34)
    #expect(Set(provinces.map(\.id)).count == provinces.count)
    #expect(provinces.allSatisfy { $0.point != nil && $0.flag == nil })
    #expect(provinces.first { $0.id == "CN-MO" }?.point?.city == "Macao")
    for place in (countries + provinces).compactMap(\.point) {
        #expect((-90...90).contains(place.coordinate.latitude))
        #expect((-180...180).contains(place.coordinate.longitude))
    }
}

@Test func mapRoutingRequiresKnownOverseasStorefrontAndRegion() {
    for scope in AtlasPracticeScope.allCases {
        #expect(RegionMapCompliancePolicy.backend(storefront: "chn", region: "US", scope: scope) == .nativeCompliantMapKit)
        #expect(RegionMapCompliancePolicy.backend(storefront: "USA", region: "cn", scope: scope) == .nativeCompliantMapKit)
        #expect(RegionMapCompliancePolicy.backend(storefront: nil, region: "US", scope: scope) == .nativeCompliantMapKit)
        #expect(RegionMapCompliancePolicy.backend(storefront: "USA", region: nil, scope: scope) == .nativeCompliantMapKit)
        #expect(RegionMapCompliancePolicy.backend(storefront: "123", region: "US", scope: scope) == .nativeCompliantMapKit)
        #expect(RegionMapCompliancePolicy.backend(storefront: "USA", region: "ZZ", scope: scope) == .nativeCompliantMapKit)
    }
    #expect(RegionMapCompliancePolicy.backend(storefront: "USA", region: "us", scope: .worldCapitals) == .offlineVectorAtlas)
    #expect(RegionMapCompliancePolicy.backend(storefront: "GBR", region: "GB", scope: .europeanCapitals) == .offlineVectorAtlas)
    #expect(RegionMapCompliancePolicy.backend(storefront: "USA", region: "US", scope: .chinaProvinces) == .nativeCompliantMapKit)
}

@Test func flagQuestionsUseUniqueTargetsAndFourDistinctChoices() {
    var random = SystemRandomNumberGenerator()
    let questions = FlagQuiz.questions(from: AtlasCatalog.countries, count: 195, using: &random)
    #expect(questions.count == 195)
    #expect(Set(questions.map(\.id)).count == questions.count)
    for question in questions {
        #expect(question.choices.count == 4)
        #expect(Set(question.choices.map(\.id)).count == 4)
        #expect(question.choices.contains(question.target))
        #expect(question.target.flag != nil)
    }
    #expect(FlagQuiz.questions(from: AtlasCatalog.provinces, count: 5, using: &random).isEmpty)
}
