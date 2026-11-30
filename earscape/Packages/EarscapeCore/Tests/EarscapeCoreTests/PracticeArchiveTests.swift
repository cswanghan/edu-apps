import Foundation
import Testing
@testable import EarscapeCore

@Test func practiceArchiveUsesLocalDaysAndRanksWeakSkills() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(secondsFromGMT: 28_800))
    let today = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_796_054_400))
    let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: today))
    let twoDaysAgo = try #require(calendar.date(byAdding: .day, value: -2, to: today))
    let interval = HearingAnswer.interval(.minorSixth)
    let chord = HearingAnswer.chord(.majorTriad)
    let attempts = [
        PracticeAttempt(isListening: true, correct: false, time: today, seconds: 14, heardSkill: interval),
        PracticeAttempt(isListening: true, correct: true, time: today, seconds: 6, heardSkill: interval),
        PracticeAttempt(isListening: true, correct: true, time: yesterday, seconds: 305, heardSkill: chord),
        PracticeAttempt(isListening: false, correct: true, time: twoDaysAgo, seconds: 301)
    ]
    let archive = PracticeArchive(attempts: attempts, now: today, calendar: calendar)
    #expect(archive.secondsToday == 20)
    #expect(archive.streak == 2)
    #expect(archive.skills.map(\.skill) == [interval, chord])
    #expect(archive.skills.map(\.accuracy) == [0.5, 1])
}

@Test func practiceArchiveRetainsEarlierAttemptsAndFocusesOnlyAvailableSkills() throws {
    let legacy = Data("""
    {"id":"39BE7D3B-7FDE-443D-ABE1-5A18C0EF80B4","time":0,"isListening":true,"correct":false}
    """.utf8)
    let record = try JSONDecoder().decode(PracticeAttempt.self, from: legacy)
    #expect(record.isListening && !record.correct)
    #expect(record.seconds == nil && record.heardSkill == nil)

    let minorSixth = HearingAnswer.interval(.minorSixth)
    let advanced = HearingRound.make(.interval, advanced: true, assessing: minorSixth)
    #expect(advanced.options.contains(minorSixth) && advanced.answer == minorSixth)
    let beginner = HearingRound.make(.interval, advanced: false, assessing: minorSixth)
    #expect(!beginner.options.contains(minorSixth) && beginner.answer != minorSixth)
}
