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
            let window = phone(NavigationStack { EditorView(post: post) }.modelContainer(store))
            let end = Date().addingTimeInterval(2)
            while Date() < end {
                beats.withLock { $0 += 1 }
                window.setNeedsLayout()
                window.layoutIfNeeded()
                CATransaction.flush()
                RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            }
            MacChecks.check("A post opens in «\(style.rawValue)» and the app answers", true)
            // On the iPhone it opened in Classic whatever had been chosen.
            let pages = views(in: window).compactMap { $0 as? UIScrollView }.first { $0.contentSize.width > $0.bounds.width * 2 }
            let front = pages.map { PostStyle.allCases[Int(($0.contentOffset.x / $0.bounds.width).rounded())] }
            MacChecks.check("… with «\(style.rawValue)» in front, and still saved", front == style && post.style == style, "in front: \(front?.rawValue ?? "nothing"), saved: \(post.style.rawValue)")
            window.isHidden = true
        }
        now.withLock { $0 = "" }
    }

    /// While its screen opens, a post is covered by a page with the same image: in the
    /// same place, dot by dot, or it would jump when the page goes.
    static func cover(_ post: Post, _ store: ModelContainer) {
        prepareMac()
        for style in PostStyle.allCases {
            post.style = style
            func middle(_ screen: some View) -> [UInt8] {
                let window = phone(screen.modelContainer(store))
                window.layoutIfNeeded()
                CATransaction.flush()
                RunLoop.main.run(until: Date().addingTimeInterval(0.4))
                defer { window.isHidden = true }
                // Without the buttons, which only the screen has.
                return dots(in: CGRect(x: 0, y: 110, width: 390, height: 600), of: window)
            }
            let (screen, page) = (middle(NavigationStack { EditorView(post: post) }), middle(PostPage(post: post)))
            let different = zip(screen, page).filter { abs(Int($0) - Int($1)) > 8 }.count
            let written = page.filter { $0 < 128 }.count
            MacChecks.check("«\(style.rawValue)» opens under a page like its screen", screen.count == page.count && written > 1000 && different == 0, "\(different) dots of \(page.count / 4) aren't the same, and \(written / 3) are dark")
        }
    }

    /// The screenshot, before it's cleaned, is where it was on the whole screen. On
    /// the iPhone it came out 19 points to the right, and cut off there: its place
    /// was counted without the top and the bottom of the screen, and its size with them.
    static func cleaning(_ capture: Capture) {
        prepareMac()
        let window = phone(CleaningView(capture: capture) {})
        window.layoutIfNeeded()
        CATransaction.flush()
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        let shape = CGFloat(capture.image.width) / CGFloat(capture.image.height)
        let place = layers(in: window.layer).first { $0.contents != nil && $0.bounds.height > 600 && abs($0.bounds.width / $0.bounds.height - shape) < 0.01 }
            .map { $0.convert($0.bounds, to: window.layer) }
        let isWhole = place.map { abs($0.midX - 195) < 1 && abs($0.midY - 422) < 1 && $0.height > 840 } ?? false
        MacChecks.check("The screenshot that's cleaned fills the screen", isWhole, place.map { "\($0)" } ?? "it isn't there")
        // «Post», at the top: once it's wiped, it's gone. It showed through again
        // for a moment, while the clean image was coming in.
        let start = Date()
        var seen: [Double] = []
        while Date().timeIntervalSince(start) < 2.2 {
            RunLoop.main.run(until: Date().addingTimeInterval(0.04))
            CATransaction.flush()
            seen.append(ink(in: CGRect(x: 170, y: 58, width: 50, height: 30), of: window))
        }
        let after = seen.firstIndex(of: 0).map { Array(seen[$0...]) } ?? []
        MacChecks.check("What's wiped doesn't come back", (seen.first ?? 0) > 0.05 && after.count > 15 && after.allSatisfy { $0 == 0 }, "\(after.count) of \(seen.count) moments without it, and \(after.filter { $0 > 0 }.count) with it again")
        window.isHidden = true
    }

    /// How much of that part isn't white.
    private static func ink(in place: CGRect, of window: UIWindow) -> Double {
        let all = dots(in: place, of: window)
        let dark = stride(from: 0, to: all.count, by: 4).filter { all[$0] < 245 || all[$0 + 1] < 245 || all[$0 + 2] < 245 }.count
        return all.isEmpty ? -1 : Double(dark) / Double(all.count / 4)
    }

    /// That part, as it is on screen at this moment: four numbers for each dot.
    private static func dots(in place: CGRect, of window: UIWindow) -> [UInt8] {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let picture = UIGraphicsImageRenderer(size: place.size, format: format).image {
            $0.cgContext.translateBy(x: -place.minX, y: -place.minY)
            (window.layer.presentation() ?? window.layer).render(in: $0.cgContext)
        }
        guard let image = picture.cgImage else { return [] }
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        CGContext(data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?
            .draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return bytes
    }

    /// In German, "17 Posts an deiner Wand" was cut to "17 Posts an deiner…", with room to
    /// spare: rounding took the second line. As tall as with the line break already in it.
    static func title() {
        prepareMac()
        func height(_ title: LocalizedStringKey) -> CGFloat {
            let screen = Message(title, "Die Screenshots sind noch in Fotos. Wenn du sie löschst, kannst du sie 30 Tage lang unter „Zuletzt gelöscht“ wiederherstellen.") {
                Text(verbatim: "17 Screenshots löschen").frame(minHeight: 48)
                Text(verbatim: "Behalten").frame(minHeight: 48)
            }
            let window = phone(screen)
            window.layoutIfNeeded()
            defer { window.isHidden = true }
            return views(in: window).compactMap { $0 as? UIScrollView }.first?.contentSize.height ?? 0
        }
        let (alone, broken, short) = (height("17 Posts an deiner Wand"), height("17 Posts an deiner\nWand"), height("17 Posts"))
        MacChecks.check("A title of two lines isn't cut", alone > short + 30 && abs(alone - broken) < 1, "\(alone) points tall, and \(broken) with the line break")
    }

    private static func views(in view: UIView) -> [UIView] { [view] + view.subviews.flatMap(views) }
    private static func layers(in layer: CALayer) -> [CALayer] { [layer] + (layer.sublayers ?? []).flatMap(layers) }

    /// A window as big as an iPhone 13, with its top and its bottom.
    private static func phone(_ screen: some View) -> UIWindow {
        let host = UIHostingController(rootView: screen)
        host.additionalSafeAreaInsets = UIEdgeInsets(top: 47, left: 0, bottom: 34, right: 0)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.traitOverrides.userInterfaceIdiom = .phone
        window.traitOverrides.horizontalSizeClass = .compact
        window.traitOverrides.verticalSizeClass = .regular
        window.traitOverrides.displayScale = 3
        window.rootViewController = host
        window.isHidden = false
        return window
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
