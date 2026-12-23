import SwiftData
import SwiftUI

@main struct PostApp: App {
    private let container: ModelContainer
    /// The app opens on the newest post, full screen. It's looked up before
    /// the first frame, so the wall never flashes by.
    private let newest: Post?

    init() {
        do {
            container = try ModelContainer(for: Post.self)
        } catch {
            fatalError("PostApp: the saved posts can't be opened: \(error)")
        }
        // What came through the share menu goes on the wall first: it's the newest.
        for case .ready(let item, let place) in Inbox.arrivals() {
            _ = container.mainContext.keep(Post(item))
            Inbox.remove(place)
        }
        var search = FetchDescriptor<Post>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        search.fetchLimit = 1
        do {
            newest = try container.mainContext.fetch(search).first
        } catch {
            print("PostApp: finding the newest post failed, opening on the wall: \(error)")
            newest = nil
        }
    }

    var body: some Scene {
        WindowGroup { WallView(opening: newest) }
            .modelContainer(container)
    }
}
