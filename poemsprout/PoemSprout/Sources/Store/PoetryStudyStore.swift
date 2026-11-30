import Foundation
import Observation
import PoemSproutCore

@MainActor @Observable
final class PoetryStudyStore {
    private let storage = LocalPoemProgress(url: .applicationSupportDirectory.appending(path: "PoemSprout/study.json"))
    private(set) var progress = PoemProgress()
    private(set) var failedToLoad = false

    init() {
        do {
            progress = try storage.load()
        } catch {
            failedToLoad = true
        }
    }

    func record(_ poem: Poem, mistakes: Int, date: Date = .now) throws -> Date {
        guard !failedToLoad else { throw CocoaError(.fileReadCorruptFile) }
        var updated = progress
        let due = updated.record(poem, mistakes: mistakes, at: date)
        try storage.save(updated)
        progress = updated
        return due
    }
}
