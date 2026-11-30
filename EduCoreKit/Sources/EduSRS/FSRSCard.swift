import Foundation

public enum FSRSRating: Int, Codable, Sendable, CaseIterable {
    case again = 1
    case hard
    case good
    case easy
}

public enum FSRSState: Int, Codable, Sendable {
    case new
    case learning
    case review
    case relearning
}

public struct FSRSCard: Codable, Sendable, Equatable {
    public var id: String
    public var due: Date
    public var stability: Double = 0
    public var difficulty: Double = 0
    public var elapsedDays: Int = 0
    public var scheduledDays: Int = 0
    public var reps: Int = 0
    public var lapses: Int = 0
    public var state: FSRSState = .new
    public var lastReview: Date?
    public var learningStep: Int = 0

    public init(id: String, due: Date = .distantPast) {
        self.id = id
        self.due = due
    }
}

public struct FSRSReviewLog: Codable, Sendable, Equatable {
    public let cardID: String
    public let reviewedAt: Date
    public let rating: FSRSRating
    public let previousState: FSRSState
    public let elapsedDays: Int
    public let scheduledDays: Int
    public let nextDue: Date
}
