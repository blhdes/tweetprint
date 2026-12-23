import SwiftData
import SwiftUI

@main struct PostApp: App {
    var body: some Scene {
        WindowGroup { WallView() }
            .modelContainer(for: Post.self)
    }
}
