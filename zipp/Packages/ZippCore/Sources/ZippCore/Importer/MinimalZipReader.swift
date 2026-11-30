import Foundation
import zlib

/// Reads the central directory without extracting files onto the file system.
/// EPUB OCF permits stored and raw DEFLATE entries.
struct MinimalZipReader {
    private struct Entry {
        let offset: Int
        let length: Int
        let compressedLength: Int
        let flags: UInt16
        let method: UInt16
        let crc: UInt32
    }

    private let bytes: [UInt8]
    private let index: [String: Entry]
    private let directoryStart: Int

    init(_ data: Data) throws {
        let bytes = Array(data)
        self.bytes = bytes
        guard bytes.count >= 22 else { throw ReadingImportError.invalidEPUB }

        let end = bytes.count - 22
        let lower = max(0, end - Int(UInt16.max))
        guard let trailer = (lower...end).reversed().first(where: { offset in
            bytes.u32(at: offset) == 0x0605_4B50
                && offset + 22 + Int(bytes.u16(at: offset + 20) ?? 0) == bytes.count
        }),
              bytes.u16(at: trailer + 4) == 0, bytes.u16(at: trailer + 6) == 0,
              let count = bytes.u16(at: trailer + 10), count > 0, count <= 10_000,
              bytes.u16(at: trailer + 8) == count,
              let directoryLength = bytes.u32(at: trailer + 12),
              let directoryOffset = bytes.u32(at: trailer + 16),
              Int(directoryOffset) + Int(directoryLength) == trailer
        else { throw ReadingImportError.invalidEPUB }

        directoryStart = Int(directoryOffset)
        var entries: [String: Entry] = [:]
        var cursor = directoryStart
        for _ in 0..<count {
            guard cursor + 46 <= trailer, bytes.u32(at: cursor) == 0x0201_4B50,
                  let flags = bytes.u16(at: cursor + 8),
                  let method = bytes.u16(at: cursor + 10),
                  let crc = bytes.u32(at: cursor + 16),
                  let compressedLength = bytes.u32(at: cursor + 20),
                  let length = bytes.u32(at: cursor + 24),
                  let nameLength = bytes.u16(at: cursor + 28), nameLength > 0,
                  let extraLength = bytes.u16(at: cursor + 30),
                  let commentLength = bytes.u16(at: cursor + 32),
                  bytes.u16(at: cursor + 34) == 0,
                  let offset = bytes.u32(at: cursor + 42)
            else { throw ReadingImportError.invalidEPUB }
            let nameStart = cursor + 46
            let nameEnd = nameStart + Int(nameLength)
            cursor = nameEnd + Int(extraLength) + Int(commentLength)
            guard cursor <= trailer, let name = String(bytes: bytes[nameStart..<nameEnd], encoding: .utf8),
                  let path = Self.safePath(name), Int(offset) < directoryStart
            else { throw ReadingImportError.invalidEPUB }
            if name.hasSuffix("/") { continue }
            guard entries[path] == nil else { throw ReadingImportError.invalidEPUB }
            entries[path] = Entry(
                offset: Int(offset), length: Int(length), compressedLength: Int(compressedLength),
                flags: flags, method: method, crc: crc
            )
        }
        guard cursor == trailer else { throw ReadingImportError.invalidEPUB }
        index = entries
    }

    func contains(_ path: String) -> Bool { index[path] != nil }

    func data(at path: String, limit: Int) throws -> Data {
        guard let entry = index[path] else { throw ReadingImportError.invalidEPUB }
        guard entry.flags & 0x41 == 0 else { throw ReadingImportError.protectedBook }
        guard entry.length <= limit else { throw ReadingImportError.documentTooLarge }
        let header = entry.offset
        guard header + 30 <= directoryStart,
              bytes.u32(at: header) == 0x0403_4B50,
              bytes.u16(at: header + 6) == entry.flags,
              bytes.u16(at: header + 8) == entry.method,
              let nameLength = bytes.u16(at: header + 26),
              let extraLength = bytes.u16(at: header + 28)
        else { throw ReadingImportError.invalidEPUB }
        let nameStart = header + 30
        let nameEnd = nameStart + Int(nameLength)
        let start = nameEnd + Int(extraLength)
        let end = start + entry.compressedLength
        guard end <= directoryStart, String(bytes: bytes[nameStart..<nameEnd], encoding: .utf8) == path
        else { throw ReadingImportError.invalidEPUB }

        let content: Data
        switch entry.method {
        case 0:
            guard entry.length == entry.compressedLength else { throw ReadingImportError.invalidEPUB }
            content = Data(bytes[start..<end])
        case 8:
            content = try Self.inflate(bytes[start..<end], length: entry.length)
        default:
            throw ReadingImportError.invalidEPUB
        }
        let actualCRC = content.withUnsafeBytes { raw in
            UInt32(crc32(0, raw.bindMemory(to: UInt8.self).baseAddress, UInt32(content.count)))
        }
        guard actualCRC == entry.crc else { throw ReadingImportError.invalidEPUB }
        return content
    }

    private static func inflate(_ input: ArraySlice<UInt8>, length: Int) throws -> Data {
        var stream = z_stream()
        guard inflateInit2_(&stream, -MAX_WBITS, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK
        else { throw ReadingImportError.invalidEPUB }
        defer { inflateEnd(&stream) }
        let capacity = max(1, length)
        var output = [UInt8](repeating: 0, count: capacity)
        let result = input.withUnsafeBufferPointer { source in
            output.withUnsafeMutableBufferPointer { target in
                stream.next_in = UnsafeMutablePointer(mutating: source.baseAddress)
                stream.avail_in = UInt32(source.count)
                stream.next_out = target.baseAddress
                stream.avail_out = UInt32(capacity)
                return zlib.inflate(&stream, Z_FINISH)
            }
        }
        guard result == Z_STREAM_END, stream.total_out == length, stream.total_in == input.count
        else { throw ReadingImportError.invalidEPUB }
        return Data(output.prefix(length))
    }

    static func safePath(_ path: String) -> String? {
        guard !path.isEmpty, !path.hasPrefix("/"), !path.contains("\\"), !path.contains("\0") else { return nil }
        let parts = path.split(separator: "/")
        guard !parts.isEmpty, !parts.contains("."), !parts.contains("..") else { return nil }
        let canonical = parts.joined(separator: "/")
        return path == canonical || path == canonical + "/" ? canonical : nil
    }
}

private extension Array where Element == UInt8 {
    func u16(at position: Int) -> UInt16? {
        guard position >= 0, position <= count - 2 else { return nil }
        return UInt16(self[position]) | UInt16(self[position + 1]) << 8
    }

    func u32(at position: Int) -> UInt32? {
        guard let low = u16(at: position), let high = u16(at: position + 2) else { return nil }
        return UInt32(low) | UInt32(high) << 16
    }
}
