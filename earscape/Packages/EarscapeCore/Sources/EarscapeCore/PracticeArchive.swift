import Foundation

public struct PracticeAttempt: Identifiable, Codable, Sendable {
    public let id: UUID
    public let isListening: Bool
    public let isSinging: Bool?
    public let correct: Bool
    public let time: Date
    public let seconds: Double?
    public let heardSkill: HearingAnswer?

    public init(
        isListening: Bool,
        correct: Bool,
        isSinging: Bool? = nil,
        time: Date = .now,
        seconds: Double? = nil,
        heardSkill: HearingAnswer? = nil
    ) {
        id = UUID()
        self.isListening = isListening
        self.isSinging = isSinging
        self.correct = correct
        self.time = time
        self.seconds = seconds
        self.heardSkill = heardSkill
    }
}

public struct PracticeArchive: Sendable {
    public struct SkillScore: Identifiable, Sendable {
        public var id: HearingAnswer { skill }
        public let skill: HearingAnswer
        public let correct: Int
        public let attempts: Int
        public var accuracy: Double { Double(correct) / Double(attempts) }
    }

    public static let dailyGoal = 300.0
    public let secondsToday: Double
    public let streak: Int
    public let skills: [SkillScore]

    public init(attempts: [PracticeAttempt], now: Date = .now, calendar: Calendar = .current) {
        let daily = Dictionary(grouping: attempts, by: { calendar.startOfDay(for: $0.time) })
            .mapValues { day in day.compactMap(\.seconds).filter { $0.isFinite && $0 > 0 }.reduce(0, +) }
        let today = calendar.startOfDay(for: now)
        secondsToday = daily[today] ?? 0
        var cursor = today
        if secondsToday < Self.dailyGoal, let yesterday = calendar.date(byAdding: .day, value: -1, to: today) {
            cursor = yesterday
        }
        var count = 0
        while (daily[cursor] ?? 0) >= Self.dailyGoal {
            count += 1
            guard let prior = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prior
        }
        streak = count

        let scored = attempts.compactMap { item in item.heardSkill.map { ($0, item.correct) } }
        skills = Dictionary(grouping: scored, by: \.0).map { skill, results in
            SkillScore(skill: skill, correct: results.filter(\.1).count, attempts: results.count)
        }.sorted { lhs, rhs in
            if lhs.accuracy != rhs.accuracy { return lhs.accuracy < rhs.accuracy }
            if lhs.attempts != rhs.attempts { return lhs.attempts > rhs.attempts }
            return String(describing: lhs.skill) < String(describing: rhs.skill)
        }
    }
}

/// Listening and staff-reading answers share a daily sequence of ten-question sets.
public struct DailyPracticeSets: Sendable {
    public static let length = 10
    public static let freeSets = 3
    public static let freeQuestionLimit = length * freeSets

    public let answered: Int
    public let latestSetCorrect: Int?

    public var completed: Int { answered / Self.length }
    public var nextPosition: Int { answered % Self.length + 1 }

    public init(attempts: [PracticeAttempt], now: Date = .now, calendar: Calendar = .current) {
        let graded = attempts.filter {
            $0.isSinging != true && calendar.isDate($0.time, inSameDayAs: now)
        }
        answered = graded.count
        if answered > 0, answered.isMultiple(of: Self.length) {
            let latest = graded.sorted { $0.time > $1.time }.prefix(Self.length)
            latestSetCorrect = latest.filter(\.correct).count
        } else {
            latestSetCorrect = nil
        }
    }
}
