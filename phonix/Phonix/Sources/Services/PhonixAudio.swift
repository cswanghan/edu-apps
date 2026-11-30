import AVFoundation
import Observation
import PhonixCore

@MainActor
@Observable
final class PhonixAudio {
    enum RecordingStatus {
        case idle, pending, recording, denied, failed
    }

    private(set) var status = RecordingStatus.idle
    private(set) var levels: [Double] = []
    private(set) var hasTake = false
    private let speech = AVSpeechSynthesizer()
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var metering: Task<Void, Never>?
    private let fileURL = FileManager.default.temporaryDirectory
        .appending(path: "phonix-" + UUID().uuidString, directoryHint: .notDirectory)
        .appendingPathExtension("m4a")

    func speak(_ word: String, accent: PhonixAccent, slow: Bool = false) {
        guard status != .pending, status != .recording else { return }
        player?.stop()
        speech.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: word)
        utterance.voice = AVSpeechSynthesisVoice(language: accent.voiceLanguage)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * (slow ? 0.75 : 1)
        speech.speak(utterance)
    }

    func toggleRecording() async {
        if status == .recording {
            stopRecording()
            return
        }
        guard status != .pending else { return }
        status = .pending
        let allowed = await AVAudioApplication.requestRecordPermission()
        guard !Task.isCancelled, status == .pending else { return }
        guard allowed else {
            status = .denied
            return
        }
        player?.stop()
        speech.stopSpeaking(at: .immediate)
        hasTake = false
        levels = []
        try? FileManager.default.removeItem(at: fileURL)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 1,
                AVEncoderBitRateKey: 64_000
            ]
            let active = try AVAudioRecorder(url: fileURL, settings: settings)
            active.isMeteringEnabled = true
            guard active.record(forDuration: 4) else {
                status = .failed
                releaseSession()
                return
            }
            recorder = active
            status = .recording
            metering = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(85))
                    guard let self, !Task.isCancelled else { return }
                    guard let active = self.recorder, active.isRecording else {
                        self.stopRecording()
                        return
                    }
                    active.updateMeters()
                    let db = Double(active.averagePower(forChannel: 0))
                    self.levels.append(pow(10, max(db, -60) / 20))
                }
            }
        } catch {
            status = .failed
            hasTake = false
            releaseSession()
        }
    }

    func stopRecording() {
        guard status == .recording, let recorder else { return }
        metering?.cancel()
        metering = nil
        recorder.stop()
        self.recorder = nil
        hasTake = FileManager.default.fileExists(atPath: fileURL.path)
        status = .idle
        releaseSession()
    }

    func playTake() {
        guard hasTake, status != .recording, status != .pending else { return }
        speech.stopSpeaking(at: .immediate)
        do {
            let player = try AVAudioPlayer(contentsOf: fileURL)
            if player.play() {
                self.player = player
            } else {
                status = .failed
            }
        } catch {
            status = .failed
        }
    }

    func stop() {
        if status == .pending { status = .idle }
        stopRecording()
        player?.stop()
        speech.stopSpeaking(at: .immediate)
    }

    func discard() {
        stop()
        hasTake = false
        levels = []
        player = nil
        try? FileManager.default.removeItem(at: fileURL)
    }

    private func releaseSession() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        try? AVAudioSession.sharedInstance().setCategory(.playback)
    }
}
