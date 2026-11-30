import AVFoundation
import Observation
import PoemSproutCore

@MainActor @Observable
final class PoemNarrator: NSObject, AVSpeechSynthesizerDelegate {
    private let speech = AVSpeechSynthesizer()
    private var utteranceID: ObjectIdentifier?
    private var lines: [Poem.Line] = []
    private var end = 0
    private(set) var activeLine: Int?
    private(set) var unavailable = false
    var slow = false

    override init() {
        super.init()
        speech.delegate = self
    }

    func play(_ poem: Poem, singleLine: Int? = nil) {
        stop()
        lines = poem.lines
        end = singleLine.map { $0 + 1 } ?? lines.count
        speak(at: singleLine ?? 0)
    }

    func stop() {
        utteranceID = nil
        activeLine = nil
        speech.stopSpeaking(at: .immediate)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in
            guard let self, self.utteranceID == id, let line = self.activeLine else { return }
            self.speak(at: line + 1)
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in
            guard let self, self.utteranceID == id else { return }
            self.utteranceID = nil
            self.activeLine = nil
        }
    }

    private func speak(at index: Int) {
        guard index < end, lines.indices.contains(index) else {
            activeLine = nil
            utteranceID = nil
            return
        }
        guard let voice = AVSpeechSynthesisVoice(language: "zh-CN") else {
            unavailable = true
            return
        }
        unavailable = false
        let utterance = AVSpeechUtterance(string: lines[index].text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * (slow ? 0.72 : 0.90)
        utterance.postUtteranceDelay = 0.17
        utteranceID = ObjectIdentifier(utterance)
        activeLine = index
        speech.speak(utterance)
    }
}
