import CoreFoundation
import Foundation
import Testing
import ZippCore
import zlib

@Test func importsBOMUTF16AndGB18030TextChapters() throws {
    let text = "第一章 起航\n天亮了，小船出发。\n第二章 靠岸\n夕阳下，小船靠岸。"
    let gb18030 = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(
        CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)
    ))
    for encoding in [String.Encoding.utf8, .utf16, gb18030] {
        let data = try #require(text.data(using: encoding))
        let book = try ReadingBookImporter.read(data, filename: "河上.TXT")
        #expect(book.title == "河上")
        #expect(book.chapters.map(\.title) == ["第一章 起航", "第二章 靠岸"])
        #expect(book.chapters[0].text == "天亮了，小船出发。")
        #expect(book.chapters.allSatisfy({ $0.questions.isEmpty }))
    }
    let bytes = try #require("A book\nAnother line.".data(using: .utf16LittleEndian))
    #expect(try ReadingBookImporter.read(bytes, filename: "book.txt").chapters[0].text == "A book\nAnother line.")
}

@Test func textImportSplitsLongUnheadedPassageAndKeepsIDStable() throws {
    let data = Data(String(repeating: "One paragraph. Another paragraph.\n", count: 150).utf8)
    let original = try ReadingBookImporter.read(data, filename: "original.txt")
    let duplicate = try ReadingBookImporter.read(data, filename: "copy.txt")
    #expect(original.id == duplicate.id)
    #expect(original.chapters.count >= 3)
    #expect(original.chapters.allSatisfy { $0.text.count <= 1_800 })
    #expect(Set(original.chapters.map(\.id)).count == original.chapters.count)
}

@Test func epubReadsSpineOrderDecodesTextAndSkipsNonlinearContent() throws {
    let book = try ReadingBookImporter.read(epubFixture(), filename: "fallback.epub")
    #expect(book.title == "River & Hill")
    #expect(book.author == "Example Author")
    #expect(book.language == "en")
    #expect(book.chapters.map(\.title) == ["Chapter Two", "Chapter One"])
    #expect(book.chapters[0].text == "Chapter Two\n\nBlue water.\n\nThe café was open — even then.")
    #expect(book.chapters[1].text == "Chapter One\n\nThe travelers set out.")
    #expect(book.chapters.allSatisfy({ $0.questions.isEmpty }))
}

@Test func importReportsInvalidFormatsAndProtectedContent() throws {
    #expect(throws: ReadingImportError.unsupportedFormat) {
        try ReadingBookImporter.read(Data("title".utf8), filename: "example.pdf")
    }
    #expect(throws: ReadingImportError.unreadableText) {
        try ReadingBookImporter.read(Data("\n — ".utf8), filename: "example.txt")
    }
    #expect(throws: ReadingImportError.invalidEPUB) {
        try ReadingBookImporter.read(Data("not epub".utf8), filename: "example.epub")
    }
    #expect(throws: ReadingImportError.invalidEPUB) {
        try ReadingBookImporter.read(epubFixture(invalidReference: true), filename: "example.epub")
    }
    #expect(throws: ReadingImportError.protectedBook) {
        try ReadingBookImporter.read(epubFixture(protected: true), filename: "example.epub")
    }
    let normal = try epubFixture()
    let truncated = normal.prefix(normal.count - 8)
    #expect(throws: ReadingImportError.invalidEPUB) {
        try ReadingBookImporter.read(truncated, filename: "example.epub")
    }
}

private func epubFixture(invalidReference: Bool = false, protected: Bool = false) throws -> Data {
    let two = invalidReference ? "../../Part%20Two.xhtml" : "../Text/Part%20Two.xhtml#section"
    var entries = [
        ZipEntry(path: "mimetype", content: "application/epub+zip"),
        ZipEntry(path: "META-INF/container.xml", content: """
        <container><rootfiles><rootfile full-path="Book/contents.opf"/></rootfiles></container>
        """),
        ZipEntry(path: "Book/contents.opf", content: """
        <package xmlns:dc="http://purl.org/dc/elements/1.1/">
          <metadata><dc:title>River &amp; Hill</dc:title><dc:creator>Example Author</dc:creator><dc:language>en</dc:language></metadata>
          <manifest>
            <item id="one" href="../Text/PartOne.xhtml" media-type="application/xhtml+xml"/>
            <item id="two" href="\(two)" media-type="application/xhtml+xml"/>
            <item id="extra" href="notes.xhtml" media-type="application/xhtml+xml"/>
          </manifest>
          <spine><itemref idref="two"/><itemref idref="extra" linear="no"/><itemref idref="one"/></spine>
        </package>
        """),
        ZipEntry(path: "Text/PartOne.xhtml", content: """
        <html><head><title>Chapter One</title></head>
        <body><h1>Chapter One</h1><p>The <em>travelers</em> set out.</p></body></html>
        """),
        ZipEntry(path: "Text/Part Two.xhtml", content: """
        <html><head><title>Alternate title</title><style>hidden</style></head>
        <body><h2>Chapter Two</h2><p>Blue water.<br/>The caf&eacute; was open &mdash; even then.</p>
        <script>unwanted()</script><nav>Navigation entry</nav></body></html>
        """, compress: true)
    ]
    if protected {
        entries.append(ZipEntry(path: "META-INF/encryption.xml", content: """
        <encryption><EncryptedData><CipherData><CipherReference URI="Text/Part%20Two.xhtml"/>
        </CipherData></EncryptedData></encryption>
        """))
    }
    return try zip(entries)
}

private struct ZipEntry {
    let path: String
    let content: String
    var compress: Bool = false
}

/// Encodes a small ZIP fixture without any filesystem dependencies.
private func zip(_ entries: [ZipEntry]) throws -> Data {
    var output = Data()
    var directory = Data()
    for entry in entries {
        let name = Data(entry.path.utf8)
        let plaintext = Data(entry.content.utf8)
        let content = entry.compress ? try rawDeflate(plaintext) : plaintext
        let crc = plaintext.withUnsafeBytes { UInt32(crc32(0, $0.bindMemory(to: UInt8.self).baseAddress, UInt32(plaintext.count))) }
        let method: UInt16 = entry.compress ? 8 : 0
        let offset = UInt32(output.count)

        output.put(UInt32(0x0403_4B50))
        for value in [20, 0, method, 0, 0] { output.put(value) }
        output.put(crc)
        output.put(UInt32(content.count))
        output.put(UInt32(plaintext.count))
        output.put(UInt16(name.count))
        output.put(UInt16(0))
        output.append(name)
        output.append(content)

        directory.put(UInt32(0x0201_4B50))
        for value in [20, 20, 0, method, 0, 0] { directory.put(value) }
        directory.put(crc)
        directory.put(UInt32(content.count))
        directory.put(UInt32(plaintext.count))
        for value in [UInt16(name.count), 0, 0, 0, 0] { directory.put(value) }
        directory.put(UInt32(0))
        directory.put(offset)
        directory.append(name)
    }
    let offset = UInt32(output.count)
    output.append(directory)
    output.put(UInt32(0x0605_4B50))
    for value in [0, 0, UInt16(entries.count), UInt16(entries.count)] { output.put(value) }
    output.put(UInt32(directory.count))
    output.put(offset)
    output.put(UInt16(0))
    return output
}

private func rawDeflate(_ data: Data) throws -> Data {
    var stream = z_stream()
    try #require(deflateInit2_(
        &stream, Z_DEFAULT_COMPRESSION, Z_DEFLATED, -MAX_WBITS, 8, Z_DEFAULT_STRATEGY,
        ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)
    ) == Z_OK)
    defer { deflateEnd(&stream) }
    let capacity = max(128, data.count * 2)
    var output = [UInt8](repeating: 0, count: capacity)
    let result = data.withUnsafeBytes { source in
        output.withUnsafeMutableBufferPointer { target in
            stream.next_in = UnsafeMutablePointer(mutating: source.bindMemory(to: UInt8.self).baseAddress)
            stream.avail_in = UInt32(source.count)
            stream.next_out = target.baseAddress
            stream.avail_out = UInt32(capacity)
            return deflate(&stream, Z_FINISH)
        }
    }
    try #require(result == Z_STREAM_END)
    return Data(output.prefix(Int(stream.total_out)))
}

private extension Data {
    mutating func put<T: FixedWidthInteger>(_ value: T) {
        var littleEndian = value.littleEndian
        let bytes = Swift.withUnsafeBytes(of: &littleEndian) { Data($0) }
        append(bytes)
    }
}
