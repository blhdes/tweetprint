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

    /// A dark post on a light iPhone, and the other way round. Only its screen is, with the
    /// clock over it: it was the whole app, and going back the wall turned from one to the other.
    static func ownLook(_ post: Post, _ store: ModelContainer) {
        prepareMac()
        for dark in [true, false] {
            let way = Way(), phoneStyle: UIUserInterfaceStyle = dark ? .light : .dark, own: UIUserInterfaceStyle = dark ? .dark : .light
            let window = phone(Stack(way: way).modelContainer(store))
            window.traitOverrides.userInterfaceStyle = phoneStyle
            draw(window)
            // What the wall is painted with, at each moment, and what iOS would paint the clock with.
            var wall: Set<UIUserInterfaceStyle> = []
            func look(_ seconds: Double) {
                let end = Date().addingTimeInterval(seconds)
                while Date() < end {
                    RunLoop.main.run(until: Date().addingTimeInterval(0.02))
                    CATransaction.flush()
                    wall.insert(way.wall)
                    if let root = window.rootViewController { wall.insert(root.traitCollection.userInterfaceStyle) }
                }
            }
            post.dark = nil
            way.path = [post]
            look(0.8)
            let before = clock(window)
            post.dark = dark
            look(0.8)
            let during = clock(window), middle = darkest(in: CGRect(x: 4, y: 300, width: 6, height: 6), of: window)
            way.path = []
            look(0.8)
            let after = clock(window)
            way.path = [post]
            look(0.8)
            let again = clock(window)
            way.path = []
            look(0.8)
            let name = dark ? "A dark post on a light iPhone" : "A light post on a dark iPhone"
            MacChecks.check("\(name): the wall never changes", wall == [phoneStyle], "\(wall.map(\.rawValue).sorted())")
            MacChecks.check("… and its screen does, with its clock", before == phoneStyle && during == own && again == own && after == phoneStyle && (dark ? middle < 10 : middle > 245), "\([before, during, after, again].map(\.rawValue)), \(middle)")
            window.isHidden = true
        }
        post.dark = nil
    }

    @Observable fileprivate final class Way {
        var path: [Post] = []
        @ObservationIgnored var wall = UIUserInterfaceStyle.unspecified
    }

    /// The way in and out of a post, as on the wall.
    private struct Stack: View {
        @Bindable var way: Way
        @Environment(\.colorScheme) private var scheme

        var body: some View {
            let _ = way.wall = scheme == .dark ? .dark : .light
            NavigationStack(path: $way.path) {
                Color.wall(dark: scheme == .dark).ignoresSafeArea().toolbar(.hidden, for: .navigationBar)
                    .navigationDestination(for: Post.self) { EditorView(post: $0) }
            }
        }
    }

    /// Whoever is in front says how the clock is.
    private static func clock(_ window: UIWindow) -> UIUserInterfaceStyle {
        var asked = window.rootViewController
        while let next = asked?.childForStatusBarStyle { asked = next }
        return asked?.traitCollection.userInterfaceStyle ?? .unspecified
    }

    /// A style chosen in the share menu: the image behind it goes to that one, and stays.
    static func fromTheShareMenu(_ post: Post, _ store: ModelContainer) {
        prepareMac()
        post.style = .classic
        let window = phone(NavigationStack { EditorView(post: post) }.modelContainer(store))
        draw(window)
        for style in [PostStyle.mono, .classic, .poster] {
            post.style = style
            draw(window)
            RunLoop.main.run(until: Date().addingTimeInterval(0.8))
            let pages = views(in: window).compactMap { $0 as? UIScrollView }.first { $0.contentSize.width > $0.bounds.width * 2 }
            let front = pages.map { PostStyle.allCases[Int(($0.contentOffset.x / $0.bounds.width).rounded())] }
            MacChecks.check("Choosing «\(style.rawValue)» in the share menu changes the post behind it", front == style && post.style == style, "in front: \(front?.rawValue ?? "nothing"), saved: \(post.style.rawValue)")
        }
        window.isHidden = true
        for width in [375.0, 390, 402, 440] {
            let host = UIHostingController(rootView: StylePicker(post: post, dark: false).buttonStyle(.plain))
            let tall = host.sizeThatFits(in: CGSize(width: width - 56, height: 900)).height, said = StylePicker.height(width)
            MacChecks.check("The sheet leaves room for the three styles, \(Int(width)) wide", abs(tall - said) < 3, "\(tall) tall, and it leaves \(said)")
        }
        post.style = .classic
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
            seen.append(ink(in: heading, of: window))
        }
        let after = seen.firstIndex(of: 0).map { Array(seen[$0...]) } ?? []
        MacChecks.check("What's wiped doesn't come back", (seen.first ?? 0) > 0.05 && after.count > 15 && after.allSatisfy { $0 == 0 }, "\(after.count) of \(seen.count) moments without it, and \(after.filter { $0 > 0 }.count) with it again")
        window.isHidden = true
    }

    /// While it's read, the screenshot is where it will be cleaned, and just as dimmed: when
    /// one takes the place of the other, nothing can be noticed.
    ///
    /// No `await` in here: after one, the windows stand still.
    static func waiting(_ capture: Capture) {
        prepareMac()
        let whole = CGRect(x: 0, y: 0, width: 390, height: 844)
        var unread = Unread()
        let empty = phone(UnreadView(unread: unread))
        draw(empty)
        MacChecks.check("Until the screenshot is here, the clock of the iPhone stays", !hidesClock(empty))
        empty.isHidden = true
        var picture: Unread.Picture?
        Task { picture = await Unread.Picture(capture.image) }
        while picture == nil { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        unread.picture = picture
        let before = phone(UnreadView(unread: unread))
        draw(before)
        // Not a moment more: it starts getting brighter right away.
        let after = phone(CleaningView(capture: capture) {})
        after.layoutIfNeeded()
        CATransaction.flush()
        let (one, other) = (dots(in: whole, of: before), dots(in: whole, of: after))
        let different = zip(one, other).filter { abs(Int($0) - Int($1)) > 8 }.count
        let written = one.filter { $0 < 200 }.count
        MacChecks.check("The screenshot waits right where it's cleaned", one.count == other.count && written > 1000 && different == 0, "\(different) dots of \(one.count / 4) aren't the same, and \(written / 3) are written")
        MacChecks.check("… and dimmed", (150...185).contains(darkest(in: heading, of: before)), "\(darkest(in: heading, of: before))")
        MacChecks.check("With a screenshot on screen, only its own clock is there", hidesClock(before) && hidesClock(after))
        RunLoop.main.run(until: Date().addingTimeInterval(2.4))
        MacChecks.check("… and the one of the iPhone comes back with the clean image", !hidesClock(after))
        (before.isHidden, after.isHidden) = (true, true)
    }

    /// One that comes in over a post waits for the iPhone's clock to go. On the iPhone 13
    /// it took 0.25 s, and both clocks could be seen, one over the other.
    static func comingIn(_ capture: Capture) {
        prepareMac()
        var new = capture
        new.isNew = true
        let window = phone(ZStack { Color(white: 0.5).ignoresSafeArea(); CleaningView(capture: new) {} })
        window.layoutIfNeeded()
        CATransaction.flush()
        let start = Date(), hidden = hidesClock(window)
        var seen: [(Double, Int)] = []
        while Date().timeIntervalSince(start) < 1 {
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
            CATransaction.flush()
            seen.append((Date().timeIntervalSince(start), darkest(in: heading, of: window)))
        }
        // First only its background, over the post. Then the screenshot, up to all its strength.
        let empty = seen.firstIndex { $0.1 > 250 } ?? 0
        let comes = seen[empty...].first { $0.1 < 245 }?.0 ?? 0
        let isFine = hidden && empty > 0 && comes >= 0.24 && comes < 0.45 && (seen.map(\.1).min() ?? 255) < 60
        MacChecks.check("Over a post, the screenshot waits for the iPhone's clock to go", isFine, String(format: "it comes in after %.2f s", comes))
        window.isHidden = true
    }

    /// All of it on the wall, as the button of the Control Center asks for it: the
    /// screenshot comes in dimmed, gets brighter without moving or going away, and is wiped.
    static func fromTheWall(_ store: ModelContainer) {
        prepareMac()
        let window = phone(WallView().modelContainer(store))
        draw(window)
        let start = hidesClock(window)
        Errand.shared.cleanLast = true
        var seen: [Int] = [], clocks: [Bool] = []
        let end = Date().addingTimeInterval(60)
        // Until it's been wiped: nothing there, all white.
        while Date() < end, !(seen.contains { $0 < 60 } && seen.suffix(10).allSatisfy { $0 > 250 }) {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            CATransaction.flush()
            seen.append(darkest(in: heading, of: window))
            clocks.append(hidesClock(window))
        }
        let story = seen.reduce(into: [(Int, Int)]()) { story, now in
            if let last = story.last, abs(last.0 - now) < 4 { story[story.count - 1].1 += 1 } else { story.append((now, 1)) }
        }.map { "\($0.0)×\($0.1)" }.joined(separator: " ")
        let dimmed = seen.firstIndex { (150...185).contains($0) } ?? 0, bright = seen.min().flatMap(seen.firstIndex) ?? 0
        let isFine = bright - dimmed > 15 && zip(seen[dimmed...bright], seen[dimmed...bright].dropFirst()).allSatisfy { $1 <= $0 + 3 }
        MacChecks.check("On the wall, the screenshot waits dimmed, and then gets brighter", isFine, story)
        // It takes a moment to go once the screenshot is there.
        MacChecks.check("… with its own clock, and nobody else's", !start && isFine && clocks[min(dimmed + 3, bright)...bright].allSatisfy(\.self))
        RunLoop.main.run(until: Date().addingTimeInterval(1.5))
        MacChecks.check("… until its post opens", !hidesClock(window) && !SandboxWorld.report.opened.isEmpty)
        window.isHidden = true
    }

    /// «Post», at the top of the invented screenshots.
    private static let heading = CGRect(x: 170, y: 58, width: 50, height: 30)

    private static func draw(_ window: UIWindow) {
        window.layoutIfNeeded()
        CATransaction.flush()
        RunLoop.main.run(until: Date().addingTimeInterval(0.4))
    }

    /// What iOS would do: it asks whoever is in front.
    private static func hidesClock(_ window: UIWindow) -> Bool {
        var asked = window.rootViewController
        while let next = asked?.childForStatusBarHidden { asked = next }
        return asked?.prefersStatusBarHidden ?? false
    }

    /// From 0, black, to 255, white.
    private static func darkest(in place: CGRect, of window: UIWindow) -> Int {
        let all = dots(in: place, of: window)
        return stride(from: 0, to: all.count, by: 4).map { (Int(all[$0]) + Int(all[$0 + 1]) + Int(all[$0 + 2])) / 3 }.min() ?? -1
    }

    /// How much of that part isn't white.
    private static func ink(in place: CGRect, of window: UIWindow) -> Double {
        let all = dots(in: place, of: window)
        let dark = stride(from: 0, to: all.count, by: 4).filter { all[$0] < 245 || all[$0 + 1] < 245 || all[$0 + 2] < 245 }.count
        return all.isEmpty ? -1 : Double(dark) / Double(all.count / 4)
    }

    /// All of it, to look at.
    static func picture(of window: UIWindow) -> CGImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        return UIGraphicsImageRenderer(size: window.bounds.size, format: format).image { (window.layer.presentation() ?? window.layer).render(in: $0.cgContext) }.cgImage
    }

    /// That part, as it is on screen at this moment: four numbers for each dot.
    static func dots(in place: CGRect, of window: UIWindow, scale: CGFloat = 1) -> [UInt8] {
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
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
    static func phone(_ screen: some View) -> UIWindow {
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
    static func prepareMac() {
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
