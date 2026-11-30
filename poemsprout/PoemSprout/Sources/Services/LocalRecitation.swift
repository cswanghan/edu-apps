import AVFoundation
import Observation
import Speech

@MainActor @Observable
final class LocalRecitation {
    enum State {
        case ready
        case askingPermission
        case listening
        case review
        case manualFallback
    }

    private(set) var state = State.ready
    private(set) var transcript = ""
    private let engine = AVAudioEngine()
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var recognition: SFSpeechRecognitionTask?
    private var timer: Task<Void, Never>?
    private var activeID: UUID?
    private var hasTap = false
    private var audioSessionActive = false

    func begin() async {
        guard state != .listening, state != .askingPermission else { return }
        guard let recognizer, recognizer.isAvailable, recognizer.supportsOnDeviceRecognition else {
            state = .manualFallback
            return
        }

        let id = UUID()
        activeID = id
        state = .askingPermission
        transcript = ""
        let speechAllowed = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
        guard activeID == id else { return }
        guard speechAllowed else {
            state = .manualFallback
            return
        }
        let micAllowed = await AVAudioApplication.requestRecordPermission()
        guard activeID == id else { return }
        guard micAllowed else {
            state = .manualFallback
            return
        }

        do {
            let audio = AVAudioSession.sharedInstance()
            try audio.setCategory(.record, mode: .measurement)
            try audio.setActive(true)
            audioSessionActive = true
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.channelCount > 0, format.sampleRate > 0 else { throw CocoaError(.featureUnsupported) }

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.requiresOnDeviceRecognition = true
            request.shouldReportPartialResults = true
            self.request = request
            input.installTap(onBus: 0, bufferSize: 1_024, format: format) { buffer, _ in
                request.append(buffer)
            }
            hasTap = true
            recognition = recognizer.recognitionTask(with: request) { [weak self] result, error in
                let text = result?.bestTranscription.formattedString
                let finished = result?.isFinal == true || error != nil
                Task { @MainActor [weak self] in
                    guard let self, self.activeID == id else { return }
                    if let text { self.transcript = text }
                    if finished { self.stop() }
                }
            }
            engine.prepare()
            try engine.start()
            state = .listening
            timer = Task { [weak self] in
                try? await Task.sleep(for: .seconds(90))
                guard !Task.isCancelled else { return }
                self?.stop()
            }
        } catch {
            stop()
        }
    }

    func stop() {
        activeID = nil
        timer?.cancel()
        timer = nil
        engine.stop()
        if hasTap {
            engine.inputNode.removeTap(onBus: 0)
            hasTap = false
        }
        request?.endAudio()
        request = nil
        recognition?.cancel()
        recognition = nil
        if audioSessionActive {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            audioSessionActive = false
        }
        state = transcript.isEmpty ? .manualFallback : .review
    }
}
