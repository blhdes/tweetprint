import SwiftData
import SwiftUI

@main struct PostApp: App {
    /// Nil if the saved posts can't be opened.
    private let container: ModelContainer?
    /// The app opens on the newest post, full screen. It's looked up before
    /// the first frame, so the wall never flashes by.
    private let newest: Post?

    init() {
        #if APP_SANDBOX
        DeviceTestLog.start()
        SandboxStart.run()
        #endif
        Patience.prepare()
        SharedFiles.clear()
        do {
            container = try Posts.open()
        } catch {
            print("PostApp: the saved posts can't be opened: \(error)")
            (container, newest) = (nil, nil)
            return
        }
        newest = container.flatMap { Self.newest(in: $0.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            if let container { WallView(opening: newest).modelContainer(container) } else { CantOpen() }
        }
    }

    private static func newest(in store: ModelContext) -> Post? {
        // What came through the share menu goes on the wall first: it's the newest.
        for case .ready(let item, let place) in Inbox.arrivals() {
            do {
                _ = try store.keep(Post(item))
                Inbox.remove(place)
            } catch {
                print("PostApp: saving what was shared failed, it stays in the inbox: \(error)")
            }
        }
        var search = FetchDescriptor<Post>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        search.fetchLimit = 1
        do {
            return try store.fetch(search).first
        } catch {
            print("PostApp: finding the newest post failed, opening on the wall: \(error)")
            return nil
        }
    }
}

/// The posts are still on the iPhone, and deleting the app would lose them.
private struct CantOpen: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your posts can't be opened").font(.largeTitle.bold())
            Text("They are still on this iPhone, so don't delete the app. Restart the iPhone, or see if the app has an update.").foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 28)
    }
}
