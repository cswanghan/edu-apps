import CryptoKit
import Foundation
import ImageIO

public enum CardRasterImage {
    static let fileSizeLimit = 15 * 1_024 * 1_024
    private static let types: Set<String> = ["public.png", "public.jpeg", "org.webmproject.webp"]

    public static func id(for bytes: Data) -> String? {
        guard !bytes.isEmpty, bytes.count <= fileSizeLimit,
              let source = CGImageSourceCreateWithData(bytes as CFData, nil),
              let type = CGImageSourceGetType(source), types.contains(type as String),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int,
              (1...8192).contains(width), (1...8192).contains(height),
              width * height <= 16_777_216,
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete
        else { return nil }
        return SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
    }

    public static func isID(_ value: String) -> Bool {
        value.utf8.count == 64 && value.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
    }
}
