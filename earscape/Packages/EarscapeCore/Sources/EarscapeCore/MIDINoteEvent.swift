public struct MIDINoteEvent: Equatable, Sendable {
    public let note: PitchNote
    public let channel: UInt8
    public let velocity: UInt8
    public let isPressed: Bool

    public static func decodeMIDI1Word(_ word: UInt32) -> MIDINoteEvent? {
        guard word >> 28 == 0x2 else { return nil }
        let status = UInt8(truncatingIfNeeded: word >> 16)
        let pitch = UInt8(truncatingIfNeeded: word >> 8)
        let velocity = UInt8(truncatingIfNeeded: word)
        let operation = status & 0xF0
        guard pitch < 128, velocity < 128, operation == 0x90 || operation == 0x80 else { return nil }
        return MIDINoteEvent(
            note: PitchNote(Int(pitch)), channel: status & 0x0F, velocity: velocity,
            isPressed: operation == 0x90 && velocity > 0
        )
    }
}
