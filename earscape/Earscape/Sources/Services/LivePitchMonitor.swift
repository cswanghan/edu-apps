import AVFoundation
import EarscapeCore
import EduAudio
import Foundation
import Observation

@MainActor
@Observable
final class LivePitchMonitor {
    enum Status {
        case idle, permissionPending, listening, denied, unavailable

        var canPlayReference: Bool { self != .permissionPending && self != .listening }
    }

    private struct AudioChunk: Sendable {
        let samples: [Float]
        let sampleRate: Double
        let start: Double
    }

    private(set) var status: Status = .idle
    private(set) var frame: SmoothedPitchFrame?
    private var sessionID: UUID?
    private var engine: AVAudioEngine?
    private var analysis: Task<Void, Never>?
    private var continuation: AsyncStream<AudioChunk>.Continuation?
    private var filter = PitchStabilityFilter()
    private var target = PitchNote(69)
    private var lastFrameTime: Double?

    func start(target: PitchNote) async {
        guard status != .listening, status != .permissionPending else { return }
        self.target = target
        status = .permissionPending
        let id = UUID()
        sessionID = id

        let allowed = await AVAudioApplication.requestRecordPermission()
        guard sessionID == id else { return }
        guard allowed else {
            finish(with: .denied)
            return
        }

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement)
            try session.setActive(true)
        } catch {
            finish(with: .unavailable)
            return
        }
        let audioEngine = AVAudioEngine()
        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0, format.commonFormat == .pcmFormatFloat32 else {
            finish(with: .unavailable, deactivate: true)
            return
        }

        let source = AsyncStream<AudioChunk>.makeStream(bufferingPolicy: .bufferingNewest(2))
        continuation = source.continuation
        input.installTap(onBus: 0, bufferSize: 2_048, format: format, block: Self.tap(into: source.continuation))
        engine = audioEngine
        do {
            try audioEngine.start()
        } catch {
            finish(with: .unavailable)
            return
        }

        status = .listening
        analysis = Task.detached(priority: .userInitiated) { [weak self] in
            var window = [Float]()
            var windowStart: Double?
            for await chunk in source.stream {
                if Task.isCancelled { break }
                let expected = windowStart.map { $0 + Double(window.count) / chunk.sampleRate }
                if expected.map({ abs(chunk.start - $0) > 0.02 }) ?? true {
                    window.removeAll(keepingCapacity: true)
                    windowStart = chunk.start
                }
                window.append(contentsOf: chunk.samples)
                var position = windowStart ?? chunk.start
                while window.count >= 2_048, !Task.isCancelled {
                    let estimate = YINPitchDetector.estimate(
                        samples: Array(window.prefix(2_048)),
                        sampleRate: chunk.sampleRate
                    )
                    let end = position + 2_048 / chunk.sampleRate
                    await self?.accept(estimate, at: end, sessionID: id)
                    position += 1_024 / chunk.sampleRate
                    window.removeFirst(1_024)
                }
                windowStart = position
            }
        }
    }

    func changeTarget(_ target: PitchNote) {
        self.target = target
        resetMeasurements()
    }

    func stop() {
        finish(with: .idle)
    }

    private func finish(with status: Status, deactivate: Bool = false) {
        sessionID = nil
        continuation?.finish()
        continuation = nil
        analysis?.cancel()
        analysis = nil
        if let engine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            self.engine = nil
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } else if deactivate {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        resetMeasurements()
        self.status = status
    }

    private func resetMeasurements() {
        filter = PitchStabilityFilter()
        frame = nil
        lastFrameTime = nil
    }

    private func accept(_ pitch: PitchEstimate?, at time: Double, sessionID: UUID) {
        guard self.sessionID == sessionID, status == .listening else { return }
        let elapsed = lastFrameTime.map { time - $0 } ?? 0
        lastFrameTime = time
        frame = filter.ingest(pitch, target: target, deltaTime: elapsed)
    }

    private nonisolated static func tap(
        into continuation: AsyncStream<AudioChunk>.Continuation
    ) -> AVAudioNodeTapBlock {
        { buffer, time in
            guard let channel = buffer.floatChannelData?.pointee, buffer.frameLength > 0 else { return }
            let rate = buffer.format.sampleRate
            guard rate > 0 else { return }
            let frames = Int(buffer.frameLength)
            let count = min(frames, 8_192)
            let offset = frames - count
            let samples = (offset..<frames).map { channel[$0 * buffer.stride] }
            let start = time.isSampleTimeValid
                ? Double(time.sampleTime + Int64(offset)) / rate
                : Date.now.timeIntervalSinceReferenceDate - Double(count) / rate
            continuation.yield(AudioChunk(samples: samples, sampleRate: rate, start: start))
        }
    }
}
