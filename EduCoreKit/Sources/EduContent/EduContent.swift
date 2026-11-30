import CryptoKit
import Foundation

public enum ContentError: Error, Equatable, Sendable {
    case resourceMissing(String)
    case resourceCorrupt(String)
    case unsupportedSchema(Int)
    case sqlite(String)
}

public struct ContentManifest: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        public let file: String
        public let itemCount: Int
        public let sha256: String

        public init(file: String, itemCount: Int, sha256: String) {
            self.file = file
            self.itemCount = itemCount
            self.sha256 = sha256
        }

        public func verify(_ data: Data) throws {
            let hash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            guard hash == sha256 else { throw ContentError.resourceCorrupt(file) }
        }
    }

    public let packId: String
    public let version: Int
    public let schemaVersion: Int
    public let licenseSummary: String
    public let entries: [Entry]

    public init(packId: String, version: Int, schemaVersion: Int, licenseSummary: String, entries: [Entry]) {
        self.packId = packId
        self.version = version
        self.schemaVersion = schemaVersion
        self.licenseSummary = licenseSummary
        self.entries = entries
    }

    public func verifySchema(_ supportedVersion: Int) throws {
        guard schemaVersion == supportedVersion else { throw ContentError.unsupportedSchema(schemaVersion) }
    }
}

public enum BundleContentLoader {
    public static func load<T: Decodable>(
        _ type: T.Type,
        resource: String,
        bundle: Bundle,
        manifest: ContentManifest? = nil
    ) throws -> T {
        guard let url = bundle.url(forResource: resource, withExtension: "json") else {
            throw ContentError.resourceMissing(resource)
        }
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        if let manifest {
            let file = url.lastPathComponent
            guard let entry = manifest.entries.first(where: { $0.file == file }) else {
                throw ContentError.resourceMissing(file)
            }
            try entry.verify(data)
        }
        return try JSONDecoder().decode(type, from: data)
    }

    public static func forEachJSONLine<T: Decodable>(
        _ type: T.Type,
        at url: URL,
        visit: (T) throws -> Void
    ) throws {
        let reader = try FileHandle(forReadingFrom: url)
        defer { try? reader.close() }
        let decoder = JSONDecoder()
        var pending = Data()
        while let chunk = try reader.read(upToCount: 16_384), !chunk.isEmpty {
            pending.append(chunk)
            var start = pending.startIndex
            while let separator = pending[start...].firstIndex(of: 10) {
                if separator > start {
                    try visit(decoder.decode(type, from: pending[start..<separator]))
                }
                start = pending.index(after: separator)
            }
            pending.removeSubrange(pending.startIndex..<start)
        }
        if !pending.isEmpty {
            try visit(decoder.decode(type, from: pending))
        }
    }
}

/// Use one store instance per saved file to serialize read-modify-write operations.
public actor AtomicJSONStore<Value: Codable & Sendable> {
    private let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func load(default value: Value) throws -> Value {
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(Value.self, from: data)
        } catch let error as NSError where error.domain == NSCocoaErrorDomain
            && error.code == NSFileReadNoSuchFileError {
            return value
        }
    }

    public func save(_ value: Value) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(value).write(to: url, options: .atomic)
    }

    @discardableResult
    public func update(default initialValue: Value, change: @Sendable (inout Value) throws -> Void) throws -> Value {
        var value = try load(default: initialValue)
        try change(&value)
        try save(value)
        return value
    }
}
