import Foundation
import SwiftData

/// Where the posts are saved, with a number for the shape of the data.
///
/// Before changing `Post` once a version with it is in the App Store: copy today's
/// `Post` inside its number, as in `PostsV1`, make the next one with the new `Post`,
/// and say in `stages` how to go from one to the other. Without that, the app can't
/// open what the person had saved. `check/keep.swift` opens a wall of each version.
enum PostsV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)
    static var models: [any PersistentModel.Type] { [Post.self] }
}

/// The one of Postprint 1.0, build 1. Never changes.
enum PostsV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [PostsV1.Post.self] }

    @Model final class Post {
        var text: String
        var name: String
        var handle: String
        @Attribute(.externalStorage) var avatar: Data?
        @Attribute(.externalStorage) var photo: Data?
        var createdAt: Date
        var screenshot: String?
        @Attribute(.externalStorage) var original: Data?
        var phrase: String?
        private var styleName: String
        var dark: Bool?
        private var badgeName: String?
        private var badgeOwner: String?
        private(set) var readAs: String = ""

        init(text: String, name: String, handle: String, createdAt: Date, styleName: String) {
            (self.text, self.name, self.handle, self.createdAt, self.styleName) = (text, name, handle, createdAt, styleName)
        }
    }
}

enum Posts: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [PostsV1.self, PostsV2.self] }
    static var stages: [MigrationStage] { [.lightweight(fromVersion: PostsV1.self, toVersion: PostsV2.self)] }

    static func open(_ place: ModelConfiguration = ModelConfiguration()) throws -> ModelContainer {
        try ModelContainer(for: Schema(versionedSchema: PostsV2.self), migrationPlan: Posts.self, configurations: place)
    }
}
