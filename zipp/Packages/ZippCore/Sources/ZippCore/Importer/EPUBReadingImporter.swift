import Foundation

enum EPUBReadingImporter {
    private static let headerLimit = 1_000_000
    private static let bodyLimit = 4_000_000
    private static let totalLimit = 12_000_000

    static func read(_ data: Data, id: String, fallbackTitle: String) throws -> ImportedReadingBook {
        let zip = try MinimalZipReader(data)
        let mimetype = try zip.data(at: "mimetype", limit: 64)
        guard String(data: mimetype, encoding: .ascii) == "application/epub+zip"
        else { throw ReadingImportError.invalidEPUB }

        let container = ContainerDocument()
        try parse(zip.data(at: "META-INF/container.xml", limit: headerLimit), with: container)
        guard let packagePath = container.path.flatMap(MinimalZipReader.safePath)
        else { throw ReadingImportError.invalidEPUB }

        let protection = EncryptionDocument()
        if zip.contains("META-INF/encryption.xml") {
            try parse(zip.data(at: "META-INF/encryption.xml", limit: headerLimit), with: protection)
        }
        guard !protection.paths.contains(packagePath) else { throw ReadingImportError.protectedBook }

        let package = PackageDocument()
        try parse(zip.data(at: packagePath, limit: headerLimit), with: package)
        guard !package.spine.isEmpty, package.spine.count <= 500
        else { throw ReadingImportError.invalidEPUB }

        var bytes = 0
        var sections: [(title: String?, text: String)] = []
        for identifier in package.spine {
            guard let item = package.items[identifier]
            else { throw ReadingImportError.invalidEPUB }
            guard item.type == "application/xhtml+xml" || item.type == "text/html" else { continue }
            guard let path = resolve(item.href, relativeTo: packagePath)
            else { throw ReadingImportError.invalidEPUB }
            guard !protection.paths.contains(path) else { throw ReadingImportError.protectedBook }
            let chapterData = try zip.data(at: path, limit: min(bodyLimit, totalLimit - bytes))
            bytes += chapterData.count
            let chapter = ChapterDocument()
            try parse(chapterData, with: chapter, normalizeEntities: true)
            let text = chapter.text
            if !text.isEmpty { sections.append((chapter.title, text)) }
        }
        return try ReadingBookImporter.makeBook(
            id: id,
            title: package.metadata["title"] ?? fallbackTitle,
            author: package.metadata["creator"],
            language: package.metadata["language"],
            sections: sections
        )
    }

    private static func resolve(_ reference: String, relativeTo packagePath: String) -> String? {
        let href = reference.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false).first
        guard let path = href?.removingPercentEncoding,
              !path.isEmpty, !path.hasPrefix("/"), !path.contains("\\"),
              !path.contains(":"), !path.contains("?"), !path.contains("\0") else { return nil }
        var parts = Array(packagePath.split(separator: "/").dropLast())
        for component in path.split(separator: "/") {
            switch component {
            case ".": continue
            case "..":
                guard parts.popLast() != nil else { return nil }
            default:
                parts.append(component)
            }
        }
        return parts.isEmpty ? nil : parts.joined(separator: "/")
    }

    private static func parse(
        _ data: Data,
        with delegate: XMLParserDelegate,
        normalizeEntities: Bool = false
    ) throws {
        let prefix = data.prefix(2)
        let encoding: String.Encoding = prefix.starts(with: [0xFE, 0xFF]) || prefix.starts(with: [0xFF, 0xFE])
            ? .utf16 : .utf8
        // EPUB XML is UTF-8 or UTF-16. Never fetch or expand a publisher's entities.
        guard let text = String(data: data, encoding: encoding),
              !text.contains("\0"),
              text.range(of: "<!ENTITY", options: .caseInsensitive) == nil
        else { throw ReadingImportError.invalidEPUB }

        let parser: XMLParser
        if normalizeEntities, encoding == .utf8 {
            parser = XMLParser(data: Data(xmlNamedEntities(in: text).utf8))
        } else {
            parser = XMLParser(data: data)
        }
        parser.shouldResolveExternalEntities = false
        parser.externalEntityResolvingPolicy = .never
        parser.delegate = delegate
        guard parser.parse() else { throw ReadingImportError.invalidEPUB }
    }

    private static func xmlNamedEntities(in text: String) -> String {
        let common = [
            "nbsp": "&#160;", "ndash": "&#8211;", "mdash": "&#8212;", "hellip": "&#8230;",
            "lsquo": "&#8216;", "rsquo": "&#8217;", "ldquo": "&#8220;", "rdquo": "&#8221;",
            "eacute": "&#233;", "Eacute": "&#201;", "copy": "&#169;", "reg": "&#174;",
            "bull": "&#8226;", "thinsp": "&#8201;", "shy": "&#173;", "laquo": "&#171;", "raquo": "&#187;"
        ]
        let predefined: Set<String> = ["amp", "lt", "gt", "quot", "apos"]
        guard let expression = try? NSRegularExpression(pattern: #"&([A-Za-z][A-Za-z0-9]{1,31});"#) else { return text }
        let source = text as NSString
        let range = NSRange(location: 0, length: source.length)
        var result = ""
        result.reserveCapacity(source.length)
        var position = 0
        for match in expression.matches(in: text, range: range) {
            let entity = source.substring(with: match.range(at: 1))
            guard !predefined.contains(entity) else { continue }
            let preceding = NSRange(location: position, length: match.range.location - position)
            result.append(source.substring(with: preceding))
            result.append(common[entity] ?? "&amp;\(entity);")
            position = NSMaxRange(match.range)
        }
        if position == 0 { return text }
        result.append(source.substring(from: position))
        return result
    }
}

private func localName(_ name: String) -> String {
    name.split(separator: ":").last?.lowercased() ?? name.lowercased()
}

private final class ContainerDocument: NSObject, XMLParserDelegate {
    var path: String?

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?,
                attributes: [String: String]) {
        if localName(name) == "rootfile", path == nil { path = attributes["full-path"] }
    }
}

private final class EncryptionDocument: NSObject, XMLParserDelegate {
    var paths: Set<String> = []

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?,
                attributes: [String: String]) {
        if localName(name) == "cipherreference", let uri = attributes["URI"],
           let path = uri.removingPercentEncoding.flatMap(MinimalZipReader.safePath) {
            paths.insert(path)
        }
    }
}

private final class PackageDocument: NSObject, XMLParserDelegate {
    struct Item {
        let href: String
        let type: String
    }

    var metadata: [String: String] = [:]
    var items: [String: Item] = [:]
    var spine: [String] = []
    private var stack: [String] = []
    private var field: String?
    private var content = ""

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?,
                attributes: [String: String]) {
        let element = localName(name)
        switch (stack.last, element) {
        case ("metadata", "title"), ("metadata", "creator"), ("metadata", "language"):
            field = element
            content = ""
        case ("manifest", "item"):
            if let id = attributes["id"], let href = attributes["href"], let type = attributes["media-type"] {
                items[id] = Item(href: href, type: type)
            }
        case ("spine", "itemref"):
            if attributes["linear"] != "no", let id = attributes["idref"] { spine.append(id) }
        default: break
        }
        stack.append(element)
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if field != nil { content.append(string) }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        if let field, localName(name) == field, stack.dropLast().last == "metadata" {
            let value = content.trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty, metadata[field] == nil { metadata[field] = value }
            self.field = nil
        }
        _ = stack.popLast()
    }
}

private final class ChapterDocument: NSObject, XMLParserDelegate {
    private static let headings: Set<String> = ["h1", "h2", "h3", "h4", "h5", "h6"]
    private static let blocks: Set<String> = headings.union(["p", "div", "section", "li", "blockquote", "br", "hr", "tr"])
    private static let omitted: Set<String> = ["script", "style", "nav", "svg", "math", "rt", "rp", "form", "iframe"]
    private var body = false
    private var skip = 0
    private var titleElement: String?
    private var provisionalTitle = ""
    private var heading: String?
    private var documentTitle: String?
    private var content = ""

    var title: String? { heading ?? documentTitle }
    var text: String {
        content.split(whereSeparator: \.isNewline)
            .map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?,
                attributes: [String: String]) {
        let element = localName(name)
        if skip > 0 || Self.omitted.contains(element) {
            skip += 1
            return
        }

        if element == "body" { body = true }
        if (body && heading == nil && Self.headings.contains(element)) || (!body && element == "title") {
            titleElement = element
            provisionalTitle = ""
        }
        if body, Self.blocks.contains(element) { content.append("\n") }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard skip == 0 else { return }
        if body { content.append(string) }
        if titleElement != nil { provisionalTitle.append(string) }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        guard skip == 0 else {
            skip -= 1
            return
        }
        let element = localName(name)
        if element == titleElement {
            let value = provisionalTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty {
                if body { heading = value } else { documentTitle = value }
            }
            titleElement = nil
        }
        if element == "body" { body = false }
        if body, Self.blocks.contains(element) { content.append("\n") }
    }
}
