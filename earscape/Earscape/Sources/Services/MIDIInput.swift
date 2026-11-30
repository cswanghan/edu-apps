import CoreMIDI
import EarscapeCore
import Observation

@MainActor
@Observable
final class MIDIInput {
    private(set) var listening = false
    private(set) var sourceCount = 0
    private(set) var failed = false
    private var client: MIDIClientRef = 0
    private var port: MIDIPortRef = 0
    private var connected = Set<MIDIEndpointRef>()
    private var stream: AsyncStream<PitchNote>.Continuation?
    private var consume: Task<Void, Never>?

    func start(received: @escaping @MainActor (PitchNote) -> Void) {
        guard !listening else { return }
        failed = false
        let notes = AsyncStream<PitchNote>.makeStream(bufferingPolicy: .bufferingNewest(16))
        stream = notes.continuation

        guard MIDIClientCreateWithBlock("Earscape" as CFString, &client, Self.notifications({ [weak self] in
            Task { @MainActor [weak self] in self?.reconnect() }
        })) == noErr,
        MIDIInputPortCreateWithProtocol(client, "Music practice" as CFString, ._1_0, &port, Self.capture(notes.continuation)) == noErr
        else {
            stop()
            failed = true
            return
        }

        listening = true
        reconnect()
        consume = Task { @MainActor in
            for await note in notes.stream {
                if Task.isCancelled { break }
                received(note)
            }
        }
    }

    func stop() {
        consume?.cancel()
        consume = nil
        stream?.finish()
        stream = nil
        if port != 0 { MIDIPortDispose(port) }
        if client != 0 { MIDIClientDispose(client) }
        connected.removeAll()
        client = 0
        port = 0
        sourceCount = 0
        listening = false
    }

    private func reconnect() {
        guard listening, port != 0 else { return }
        let sources = Set((0..<MIDIGetNumberOfSources()).map { MIDIGetSource($0) }.filter { $0 != 0 })
        for removed in connected.subtracting(sources) {
            _ = MIDIPortDisconnectSource(port, removed)
            connected.remove(removed)
        }
        for added in sources.subtracting(connected) where MIDIPortConnectSource(port, added, nil) == noErr {
            connected.insert(added)
        }
        sourceCount = connected.count
    }

    private nonisolated static func notifications(_ action: @escaping @Sendable () -> Void) -> MIDINotifyBlock {
        { _ in action() }
    }

    private nonisolated static func capture(_ notes: AsyncStream<PitchNote>.Continuation) -> MIDIReceiveBlock {
        { events, _ in
            var receiver = notes
            withUnsafeMutablePointer(to: &receiver) { context in
                MIDIEventListForEachEvent(events, { context, _, message in
                    guard message.type == .channelVoice1, let context else { return }
                    let voice = message.channelVoice1
                    guard voice.status == .noteOn || voice.status == .noteOff else { return }
                    let status: UInt32 = voice.status == .noteOn ? 0x90 : 0x80
                    let word = UInt32(0x2000_0000)
                        | (status | UInt32(voice.channel)) << 16
                        | UInt32(voice.note.number) << 8
                        | UInt32(voice.note.velocity)
                    if let event = MIDINoteEvent.decodeMIDI1Word(word), event.isPressed {
                        context.assumingMemoryBound(to: AsyncStream<PitchNote>.Continuation.self).pointee.yield(event.note)
                    }
                }, context)
            }
        }
    }
}
