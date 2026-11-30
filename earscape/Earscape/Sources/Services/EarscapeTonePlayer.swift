import AVFoundation
import EduAudio
import EarscapeCore
import Observation

@MainActor
@Observable
final class EarscapeTonePlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let reverb = AVAudioUnitReverb()
    private let sampleRate = 44_100.0
    private var runID: UUID?
    private(set) var isPlaying = false
    private(set) var failed = false

    init() {
        engine.attach(player)
        engine.attach(reverb)
        reverb.loadFactoryPreset(.mediumRoom)
        reverb.wetDryMix = 14
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
        engine.connect(player, to: reverb, format: format)
        engine.connect(reverb, to: engine.mainMixerNode, format: format)
    }

    @discardableResult
    func play(_ groups: [[PitchNote]]) -> Bool {
        stop()
        failed = false
        var samples: [Float] = []
        let gap = Array(repeating: Float(0), count: Int(sampleRate * 0.065))
        for group in groups where !group.isEmpty {
            if !samples.isEmpty { samples.append(contentsOf: gap) }
            samples.append(contentsOf: SynthToneGenerator.samples(
                frequencies: group.map { $0.frequency() }, duration: 0.49, sampleRate: sampleRate
            ))
        }
        guard !samples.isEmpty,
              let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else {
            failed = true
            return false
        }

        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { source in
            if let base = source.baseAddress { channel.update(from: base, count: source.count) }
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            if !engine.isRunning { try engine.start() }
        } catch {
            failed = true
            return false
        }
        let token = UUID()
        runID = token
        isPlaying = true
        player.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard self?.runID == token else { return }
                self?.isPlaying = false
            }
        }
        player.play()
        return true
    }

    func suspend() {
        stop()
        if engine.isRunning {
            engine.stop()
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    func stop() {
        runID = nil
        isPlaying = false
        player.stop()
    }
}
