import SwiftData
import SwiftUI

@main struct PostApp: App {
    /// Nil if the saved posts can't be opened.
    private let container: ModelContainer?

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
            container = nil
            return
        }
        if let container { Self.takeShared(in: container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                WallView().modelContainer(container)
                    #if APP_SANDBOX
                    .statusBarHidden(SandboxStart.isForTheStore)
                    #endif
            } else {
                CantOpen()
            }
        }
    }

    /// What came through the share menu is on the wall from the first frame, in the
    /// first place.
    private static func takeShared(in store: ModelContext) {
        for case .ready(let item, let place) in Inbox.arrivals() {
            do {
                _ = try store.keep(Post(item))
                Inbox.remove(place)
            } catch {
                print("PostApp: saving what was shared failed, it stays in the inbox: \(error)")
            }
        }
    }
}

/// The posts are still on the iPhone, and deleting the app would lose them.
private struct CantOpen: View {
    var body: some View {
        Message("Your posts can't be opened", "They are still on this iPhone, so don't delete the app. Restart the iPhone, or see if the app has an update.")
    }
}
