#if APP_SANDBOX
import SwiftUI

/// Gets the test app ready before the app reads anything: `SandboxStart.run()`
/// goes first in the app's `init()`, before its database opens.
///
/// The robot says how it wants to find the app through the launch environment.
/// Opened by hand there's none of that: it's as the last time left it.
///
/// - `SANDBOX_TEST`: the check's name, for the log.
/// - `SANDBOX_START_OVER`: the recipe to start from (`normal`, `empty`…), as if just installed.
/// - `SANDBOX_LOOK`: `light` or `dark`, without touching the iPhone's own setting.
/// - `SANDBOX_AWAY`: what happened outside the app while it was in the background.
/// - `SANDBOX_SLOW`: what takes long in real life takes long here too.
/// - The app's own ones: `SandboxWorld` says which.
@MainActor
enum SandboxStart {
    static let bundleIdentifier = "agu.postprint.pruebas"

    /// Real photos for the App Store screenshots. They aren't in the repo:
    /// `device-test.sh shots` copies them here from this app's `store.photos`.
    static nonisolated let storePhotos = URL.documentsDirectory.appendingPathComponent("StorePhotos")

    /// The App Store screenshots go without the iPhone's hour, signal and battery.
    static var isForTheStore: Bool { ProcessInfo.processInfo.environment["SANDBOX_STORE"] != nil }

    static func run() {
        // Starting over erases the app's own data: never in the real app.
        guard Bundle.main.bundleIdentifier == bundleIdentifier else {
            fatalError("[sandbox] the invented data is only for \(bundleIdentifier)")
        }
        let wanted = ProcessInfo.processInfo.environment
        if let test = wanted["SANDBOX_TEST"] { print("[sandbox] ── \(test) ──") }
        let recipe = wanted["SANDBOX_START_OVER"]
        if recipe != nil { forgetEverything() }
        do {
            // iOS doesn't make this folder: SwiftData does, but later.
            try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        } catch {
            print("[sandbox] couldn't make the folder for the app's data: \(error)")
        }
        SandboxDismissals.start()
        SandboxWorld.start(from: recipe, isSlow: wanted["SANDBOX_SLOW"] != nil, orders: wanted)
        SandboxScreen.start(look: wanted["SANDBOX_LOOK"])

        if let whileAway = wanted["SANDBOX_AWAY"] { once(whileAway) }
    }

    /// Does what the robot asked for the first time the app comes back from the background.
    private static func once(_ whileAway: String) {
        var hasLeft = false, isPending = true
        NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { hasLeft = true }
        }
        // iOS can also send this one when it opens, so it only counts after leaving.
        NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
                guard isPending, hasLeft else { return }
                isPending = false
                print("[sandbox] while the app was away: \(whileAway)")
                SandboxWorld.meanwhile(whileAway)
            }
        }
    }

    /// Erases the test app's own data: database, settings, files and caches. The
    /// robot's log stays, or each check would erase the last one's.
    private static func forgetEverything() {
        UserDefaults.standard.removePersistentDomain(forName: bundleIdentifier)
        // The font and the color. It has the name of the real app's shared folder,
        // but without its key iOS keeps it inside the test app.
        UserDefaults.standard.removePersistentDomain(forName: SharedFolder.id)
        for folder in [URL.applicationSupportDirectory, .cachesDirectory, .documentsDirectory, .temporaryDirectory] {
            for name in (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [] where name != DeviceTestLog.fileName && name != storePhotos.lastPathComponent {
                do {
                    try FileManager.default.removeItem(at: folder.appendingPathComponent(name))
                } catch {
                    // iOS keeps a few files of its own in there.
                    print("[sandbox] couldn't erase \(name): \(error.localizedDescription)")
                }
            }
        }
    }
}

extension View {
    /// Only for the screenshots of the App Store. Saying «not hidden» the rest of the time kept
    /// the clock there when a screen inside wanted it away.
    @ViewBuilder func withoutClockForTheStore() -> some View {
        if SandboxStart.isForTheStore { statusBarHidden() } else { self }
    }
}
#endif
