import Foundation
import Testing
@testable import ElementaCore

struct ClassroomReactionTests {
    struct Example: Decodable {
        let equation: String
        let coefficients: [Int64]
        let category: String
    }

    @Test func verifiedCoefficientsAcrossClassroomCorpus() throws {
        let url = try #require(Bundle.module.url(forResource: "balanced_equations_100", withExtension: "json"))
        let examples = try JSONDecoder().decode([Example].self, from: Data(contentsOf: url))
        #expect(examples.count >= 100)
        #expect(Set(examples.map(\.equation)).count == examples.count)
        #expect(Set(examples.map(\.category)).count == 6)
        for fixture in examples {
            do {
                let result = try EquationBalancer.balance(fixture.equation)
                let terms = result.reactants + result.products
                #expect(terms.map(\.coefficient) == fixture.coefficients, "\(fixture.equation)")
                #expect(result.conservation.allSatisfy { $0.reactants == $0.products }, "\(fixture.equation)")
            } catch {
                Issue.record("\(fixture.equation) failed with \(error)")
            }
        }
    }
}
