import AVFoundation
import EduAudio
import EarscapeCore
import Observation

@MainActor
@Observable
final class EarscapeTonePlayer: NSObject, AVAudioPlayerDelegate {
    private let sampleRate = 44_100.0
    private var player: AVAudioPlayer?
    private var sessionIsActive = false
    private(set) var isPlaying = false
    private(set) var failed = false

    @discardableResult
    func play(_ groups: [[PitchNote]]) -> Bool {
        stop()
        failed = false
        do {
            let audio = try render(groups)
            let next = try AVAudioPlayer(data: audio)
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            sessionIsActive = true

            next.delegate = self
            guard !session.currentRoute.outputs.isEmpty, next.play() else {
                throw PlaybackError.outputUnavailable
            }
            player = next
            isPlaying = true
            return true
        } catch {
            suspend()
            failed = true
            return false
        }
    }

    func suspend() {
        stop()
        if sessionIsActive {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            sessionIsActive = false
        }
    }

    func stop() {
        player?.stop()
        player = nil
        isPlaying = false
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        finishPlayback(ObjectIdentifier(player), successfully: flag)
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?) {
        finishPlayback(ObjectIdentifier(player), successfully: false)
    }

    private nonisolated func finishPlayback(_ identifier: ObjectIdentifier, successfully: Bool) {
        Task { @MainActor [weak self] in
            guard let self, let player, ObjectIdentifier(player) == identifier else { return }
            if successfully {
                stop()
            } else {
                suspend()
                failed = true
            }
        }
    }

    private enum PlaybackError: Error {
        case invalidSamples
        case renderFailed
        case outputUnavailable
    }

    private func render(_ groups: [[PitchNote]]) throws -> Data {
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
              let source = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = source.floatChannelData?[0] else { throw PlaybackError.invalidSamples }
        source.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { input in
            if let base = input.baseAddress { channel.update(from: base, count: input.count) }
        }

        let temporaryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString).appendingPathExtension("caf")
        defer { try? FileManager.default.removeItem(at: temporaryURL) }
        try applyReverb(to: source, writingTo: temporaryURL)
        return try Data(contentsOf: temporaryURL)
    }

    private func applyReverb(to source: AVAudioPCMBuffer, writingTo url: URL) throws {
        let engine = AVAudioEngine()
        let tone = AVAudioPlayerNode()
        let reverb = AVAudioUnitReverb()
        reverb.loadFactoryPreset(.mediumRoom)
        reverb.wetDryMix = 14
        engine.attach(tone)
        engine.attach(reverb)
        engine.connect(tone, to: reverb, format: source.format)
        engine.connect(reverb, to: engine.mainMixerNode, format: source.format)

        // Render the reverb without starting the engine's hardware output unit.
        let blockSize: AVAudioFrameCount = 4096
        try engine.enableManualRenderingMode(.offline, format: source.format, maximumFrameCount: blockSize)
        guard let block = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat, frameCapacity: blockSize) else {
            throw PlaybackError.renderFailed
        }
        let file = try AVAudioFile(forWriting: url, settings: block.format.settings)
        tone.scheduleBuffer(source)
        try engine.start()
        defer { engine.stop() }
        tone.play()

        let tailFrames = AVAudioFramePosition(sampleRate * 0.12)
        let end = AVAudioFramePosition(source.frameLength) + tailFrames
        while engine.manualRenderingSampleTime < end {
            let remaining = AVAudioFrameCount(end - engine.manualRenderingSampleTime)
            guard try engine.renderOffline(min(blockSize, remaining), to: block) == .success,
                  block.frameLength > 0 else { throw PlaybackError.renderFailed }
            try file.write(from: block)
        }
    }
}
