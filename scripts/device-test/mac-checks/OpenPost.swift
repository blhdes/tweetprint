import SwiftData
import SwiftUI
import Synchronization
import UIKit

/// A post opens, in a window as big as an iPhone's that nobody sees. The app
/// froze right there, for good, the first time it ran on an iPhone: the height
/// of each style came from the scroll view, and the scroll view's from them.
@MainActor
enum OpenPost {
    /// Goes up while the main thread answers. Another thread keeps an eye on it.
    nonisolated private static let beats = Mutex(0)
    nonisolated private static let now = Mutex("")

    static func inEveryStyle(_ post: Post, _ store: ModelContainer) {
        prepareMac()
        watch()
        for style in PostStyle.allCases {
            now.withLock { $0 = style.rawValue }
            post.style = style
            let host = UIHostingController(rootView: NavigationStack { EditorView(post: post) }.modelContainer(store))
            host.additionalSafeAreaInsets = UIEdgeInsets(top: 47, left: 0, bottom: 34, right: 0)
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
            window.traitOverrides.userInterfaceIdiom = .phone
            window.traitOverrides.horizontalSizeClass = .compact
            window.traitOverrides.verticalSizeClass = .regular
            window.traitOverrides.displayScale = 3
            window.rootViewController = host
            window.isHidden = false
            let end = Date().addingTimeInterval(2)
            while Date() < end {
                beats.withLock { $0 += 1 }
                window.setNeedsLayout()
                window.layoutIfNeeded()
                CATransaction.flush()
                RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            }
            MacChecks.check("A post opens in «\(style.rawValue)» and the app answers", true)
            window.isHidden = true
        }
        now.withLock { $0 = "" }
    }

    /// Ten seconds without an answer: it isn't coming back.
    private static func watch() {
        Thread.detachNewThread {
            var last = -1, still = 0
            while true {
                Thread.sleep(forTimeInterval: 0.5)
                let style = now.withLock { $0 }, beat = beats.withLock { $0 }
                if style.isEmpty { return }
                still = beat == last ? still + 1 : 0
                last = beat
                guard still >= 20 else { continue }
                print("❌ A post opens in «\(style)» and the app answers: it froze")
                fflush(stdout)
                exit(1)
            }
        }
    }

    /// UIKit wants a Mac program and a scene. This one has no icon and no scene.
    private static func prepareMac() {
        if let kind = NSClassFromString("NSApplication") as? NSObject.Type, let made = kind.perform(NSSelectorFromString("sharedApplication"))?.takeUnretainedValue() as? NSObject {
            made.setValue(2, forKey: "activationPolicy")
        }
        for name in ["_sceneWillConnect:", "_sceneDidDisconnect:"] {
            guard let kind = NSClassFromString("UINSUIKitBackgroundingController"), let method = class_getInstanceMethod(kind, NSSelectorFromString(name)) else { continue }
            let nothing: @convention(block) (AnyObject, AnyObject) -> Void = { _, _ in }
            method_setImplementation(method, imp_implementationWithBlock(nothing))
        }
    }
}
