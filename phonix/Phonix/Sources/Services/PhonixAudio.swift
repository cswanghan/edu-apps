import AVFoundation
import Observation
import PhonixCore

@MainActor
@Observable
final class PhonixAudio: NSObject, AVSpeechSynthesizerDelegate {
    enum RecordingStatus {
        case idle, pending, recording, denied, failed
    }

    private(set) var status = RecordingStatus.idle
    private(set) var levels: [Double] = []
    private(set) var referenceLevels: [Double] = []
    private(set) var hasTake = false
    private let speech = AVSpeechSynthesizer()
    private let waveformSpeaker = AVSpeechSynthesizer()
    private var comparisonUtterance: ObjectIdentifier?
    private var referenceID: UUID?
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var metering: Task<Void, Never>?
    private let fileURL = FileManager.default.temporaryDirectory
        .appending(path: "phonix-" + UUID().uuidString, directoryHint: .notDirectory)
        .appendingPathExtension("caf")

    override init() {
        super.init()
        speech.delegate = self
    }

    func speak(_ word: String, accent: PhonixAccent, slow: Bool = false) {
        playReference(word, accent: accent, slow: slow, compare: false)
    }

    func playRecordedReference(_ url: URL, slow: Bool) {
        guard status != .pending, status != .recording else { return }
        stop()
        if status == .failed { status = .idle }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback)
            try session.setActive(true)
            let playback = try AVAudioPlayer(contentsOf: url)
            playback.enableRate = true
            playback.rate = slow ? 0.75 : 1
            if playback.play() {
                player = playback
            } else {
                status = .failed
            }
        } catch {
            status = .failed
        }
    }

    func playComparison(_ word: String, accent: PhonixAccent, slow: Bool) {
        guard hasTake else { return }
        playReference(word, accent: accent, slow: slow, compare: true)
    }

    func prepareReference(_ word: String, accent: PhonixAccent, slow: Bool) {
        let id = UUID()
        referenceID = id
        referenceLevels = []
        waveformSpeaker.stopSpeaking(at: .immediate)
        let waveform = ReferenceSamples()
        waveformSpeaker.write(utterance(word, accent: accent, slow: slow)) { [weak self] buffer in
            guard let pcm = buffer as? AVAudioPCMBuffer else { return }
            if pcm.frameLength != 0 {
                waveform.append(pcm)
            } else {
                let bars = WaveformEnvelope.levels(for: waveform.samples)
                Task { @MainActor [weak self] in
                    guard self?.referenceID == id else { return }
                    self?.referenceLevels = bars
                }
            }
        }
    }

    private func playReference(_ word: String, accent: PhonixAccent, slow: Bool, compare: Bool) {
        guard status != .pending, status != .recording else { return }
        player?.stop()
        speech.stopSpeaking(at: .immediate)
        let reference = utterance(word, accent: accent, slow: slow)
        comparisonUtterance = compare ? ObjectIdentifier(reference) : nil
        speech.speak(reference)
    }

    private func utterance(_ word: String, accent: PhonixAccent, slow: Bool) -> AVSpeechUtterance {
        let utterance = AVSpeechUtterance(string: word)
        utterance.voice = AVSpeechSynthesisVoice(language: accent.voiceLanguage)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * (slow ? 0.75 : 1)
        return utterance
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let identity = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in
            guard self?.comparisonUtterance == identity else { return }
            self?.playTake()
        }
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
        comparisonUtterance = nil
        speech.stopSpeaking(at: .immediate)
        hasTake = false
        levels = []
        try? FileManager.default.removeItem(at: fileURL)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 1,
                AVLinearPCMBitDepthKey: 32,
                AVLinearPCMIsFloatKey: true,
                AVLinearPCMIsBigEndianKey: false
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
        readTake()
        status = .idle
        releaseSession()
    }

    func playTake() {
        guard hasTake, status != .recording, status != .pending else { return }
        comparisonUtterance = nil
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
        comparisonUtterance = nil
        speech.stopSpeaking(at: .immediate)
    }

    func discard() {
        stop()
        referenceID = nil
        referenceLevels = []
        waveformSpeaker.stopSpeaking(at: .immediate)
        hasTake = false
        levels = []
        player = nil
        try? FileManager.default.removeItem(at: fileURL)
    }

    private func releaseSession() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        try? AVAudioSession.sharedInstance().setCategory(.playback)
    }

    private func readTake() {
        levels = []
        hasTake = false
        guard let file = try? AVAudioFile(forReading: fileURL), file.length > 0, file.length <= 180_000,
              let pcm = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)) else { return }
        do {
            try file.read(into: pcm)
            guard let channel = pcm.floatChannelData?[0], pcm.frameLength > 0 else { return }
            let waveform = Array(UnsafeBufferPointer(start: channel, count: Int(pcm.frameLength)))
            levels = WaveformEnvelope.levels(for: waveform)
            hasTake = true
        } catch {
            try? FileManager.default.removeItem(at: fileURL)
        }
    }
}

private final class ReferenceSamples: @unchecked Sendable {
    private let lock = NSLock()
    private var pcmSamples: [Float] = []

    var samples: [Float] { lock.withLock { pcmSamples } }

    func append(_ pcm: AVAudioPCMBuffer) {
        let length = Int(pcm.frameLength)
        lock.withLock {
            guard length <= 480_000 - pcmSamples.count else { return }
            if let channel = pcm.floatChannelData?[0] {
                pcmSamples.append(contentsOf: UnsafeBufferPointer(start: channel, count: length))
            } else if let channel = pcm.int16ChannelData?[0] {
                pcmSamples.append(contentsOf: UnsafeBufferPointer(start: channel, count: length).map { Float($0) / 32_768 })
            }
        }
    }
}
