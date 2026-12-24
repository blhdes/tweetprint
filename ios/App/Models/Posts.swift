import SwiftData

/// Where the posts are saved, with a number for the shape of the data.
///
/// Before changing `Post` once the app is in the App Store: copy today's
/// `Post` inside `PostsV1`, make a `PostsV2` with the new one, and say in
/// `stages` how to go from one to the other. Without that, a new property that
/// is neither optional nor has a value of its own leaves the app unable to
/// open what the person had saved.
enum PostsV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [Post.self] }
}

enum Posts: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [PostsV1.self] }
    static var stages: [MigrationStage] { [] }

    static func open(_ place: ModelConfiguration = ModelConfiguration()) throws -> ModelContainer {
        try ModelContainer(for: Schema(versionedSchema: PostsV1.self), migrationPlan: Posts.self, configurations: place)
    }
}
