import EduContent
import Foundation

public enum ElementaContent {
    public static func manifest() throws -> ContentManifest {
        let manifest = try BundleContentLoader.load(ContentManifest.self, resource: "content_manifest", bundle: .module)
        try manifest.verifySchema(1)
        return manifest
    }

    static func load<T: Decodable>(_ type: T.Type, resource: String) throws -> T {
        let manifest = try manifest()
        return try BundleContentLoader.load(type, resource: resource, bundle: .module, manifest: manifest)
    }

    public struct ReactionTemplate: Decodable, Equatable, Sendable {
        public let equation: String
        public let category: String
    }

    public static let reactionTemplates = (try? load([ReactionTemplate].self, resource: "reaction_templates_v1")) ?? []
}
