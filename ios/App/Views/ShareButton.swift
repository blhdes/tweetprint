import LinkPresentation
import SwiftUI
import UIKit

/// Makes the files and opens the iPhone's share menu with them.
///
/// SwiftUI has its own button, `ShareLink`, but it only promises a file, to be made once
/// an app is picked. Instagram doesn't wait for it: "Content currently unavailable".
struct ShareButton<Label: View>: View {
    let items: [any Shareable]
    @ViewBuilder let label: Label

    /// The video takes a moment: its row is dimmed meanwhile.
    @State private var isMaking = false
    @State private var failed = false

    var body: some View {
        Button { isMaking = true } label: {
            label
                .opacity(isMaking ? 0.35 : 1)
                .animation(.easeOut(duration: 0.25).delay(isMaking ? 0.15 : 0), value: isMaking)
        }
        .allowsHitTesting(!isMaking)
        // It stops if the menu is closed before the file is ready.
        .task(id: isMaking) {
            guard isMaking else { return }
            defer { isMaking = false }
            do {
                var files: [SharedFile] = []
                for item in items {
                    files.append(SharedFile(try await item.write()))
                    await Task.yield()
                    if Task.isCancelled { return }
                }
                try ShareMenu.open(files)
            } catch is CancellationError {
                return
            } catch {
                print("ShareButton: the file to share can't be made: \(error)")
                failed = true
            }
        }
        .alert("Couldn't share it", isPresented: $failed) { Button("OK") {} } message: { Text("Check that the iPhone has space left.") }
    }
}

enum ShareMenu {
    struct NoScreen: Error {}

    /// Over whatever is on screen: the sheet with the sizes.
    static func open(_ files: [SharedFile]) throws {
        let windows = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }
        guard var top = windows.first?.rootViewController else { throw NoScreen() }
        while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
        top.present(UIActivityViewController(activityItems: files, applicationActivities: nil), animated: true)
    }
}

/// A file for the share menu, with what each app understands.
final class SharedFile: NSObject {
    let url: URL
    private var isPicture: Bool { url.pathExtension == "png" }

    init(_ url: URL) { self.url = url }

    /// Instagram gets the picture itself. Everything else, the file: with its name, and
    /// just as it was made. (Burbn is the name Instagram and Threads have inside.)
    func item(for app: String?) -> Any {
        guard isPicture, app?.localizedCaseInsensitiveContains("burbn") ?? false, let picture = UIImage(contentsOfFile: url.path) else { return url }
        return picture
    }
}

#if !APP_SANDBOX
extension SharedFile: UIActivityItemSource {
    func activityViewControllerPlaceholderItem(_: UIActivityViewController) -> Any { url }

    func activityViewController(_: UIActivityViewController, itemForActivityType app: UIActivity.ActivityType?) -> Any? { item(for: app?.rawValue) }

    /// What the menu shows on top: the name, and the picture itself.
    func activityViewControllerLinkMetadata(_: UIActivityViewController) -> LPLinkMetadata? {
        let about = LPLinkMetadata()
        about.originalURL = url
        about.title = url.deletingPathExtension().lastPathComponent
        about.imageProvider = isPicture ? NSItemProvider(contentsOf: url) : nil
        return about
    }
}
#endif
