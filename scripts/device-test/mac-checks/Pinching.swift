import Accelerate
import SwiftData
import SwiftUI
import UIKit

/// The two fingers that a Mac program doesn't have: prepare.sh connects them to the wall.
@Observable final class Hand {
    static let shared = Hand()
    var fingers: WallPinch.Fingers?
}

/// Pinching the wall: what's drawn while the fingers move is the same as the wall before and
/// after, dot by dot, or it would jump. With PICTURES=folder it leaves each step.
@MainActor
enum Pinching {
    private static var window: UIWindow!

    /// No `await` before this: after one, the windows stand still.
    static func all() throws {
        plans()
        let store = try MacChecks.start("full")
        mixed(store)
        OpenPost.prepareMac()
        guard let app = MacChecks.app else { return }
        UserDefaults.standard.removeObject(forKey: WallPlan.key)
        window = OpenPost.phone(WallView().environment(\.scenePhase, .inactive).modelContainer(app))
        defer { window.isHidden = true; UserDefaults.standard.removeObject(forKey: WallPlan.key) }
        wait(3)
        save("0-dos")
        MacChecks.check("The wall starts with two columns", columns == 2)
        for (place, down) in [("at the top", CGFloat(0)), ("in the middle", 9_000), ("at the end", 1_000_000)] {
            scroll(to: down, of: 2)
            for wanted in [1, 2, 3, 5, 3, 2, 5, 1, 2] { pinch(to: wanted, place) }
        }
        // More than a third of the way: it goes on alone.
        pinch(to: 3, "let go halfway", part: 0.4)
        pinch(to: 2, "let go halfway", part: 0.4)
        // Less than a third of the way: back to where it was.
        let before = picture()
        for grown in [1, 1.06, 1.12] {
            Hand.shared.fingers = .init(middle: CGPoint(x: 120, y: 400), grown: grown)
            wait(0.1)
        }
        let moved = differences(before, picture())
        Hand.shared.fingers = nil
        wait(0.8)
        MacChecks.check("A small pinch goes back to where it was", columns == 2 && moved > 2_000 && differences(before, picture()) < 40, "\(moved) dots moved, and \(differences(before, picture())) are left")
        try MacChecks.empty(store)
    }

    // MARK: - Where things go

    private static func plans() {
        let screen = CGSize(width: 390, height: 763), two = WallPlan(columns: 2, screen: screen), feed = WallPlan(columns: 1, screen: screen)
        MacChecks.check("With two columns, the wall is as it was", two.width == 173.5 && two.spacing == 11 && two.radius == 4.5 && abs(two.distance(to: 3) - (12 + 173.5 * 1.25 + 11)) < 0.34)
        let heights: [CGFloat] = [200, 90, 400, 120, 300], tall = { (i: Int) in heights[i] }
        MacChecks.check("The feed doesn't go past its first post", feed.rest(1, at: 400, count: 5, height: tall) == 200)
        // 420 under the top of the one before the last, and the room for the buttons.
        MacChecks.check("… nor past its last one", feed.rest(3, at: -100, count: 5, height: tall) == 763 - 96 - 420)
        MacChecks.check("… and with few posts it starts at the top", feed.rest(0, at: 300, count: 1, height: tall) == 0 && two.rest(1, at: -50, count: 2, height: tall) == 12)
        let places = feed.around(2, at: 100, from: 0, to: 763, count: 5, height: tall)
        MacChecks.check("… and its posts go one right after another", places.map(\.id) == [0, 1, 2, 3, 4] && places.map(\.frame.minY) == [-190, 10, 100, 500, 620], "\(places.map(\.frame.minY))")
    }

    /// Photos, long posts, every style, and some always dark.
    private static func mixed(_ store: ModelContext) {
        guard let posts = try? store.fetch(FetchDescriptor<Post>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])) else { return }
        let ids = ["foto", "largo", "colores", "varias", "corto"]
        for (i, post) in posts.enumerated() {
            post.style = PostStyle.allCases[(i / 2) % 3]
            if i % 7 == 3 { post.dark = true }
            guard i % 4 == 1 else { continue }
            let reading = SandboxWorld.capture(ids[(i / 4) % ids.count]).reading
            (post.text, post.photo) = (reading.text, reading.photo?.encoded(as: .jpeg))
        }
    }

    // MARK: - One pinch

    /// The fingers stop right where the other wall begins. When they leave, the real one takes
    /// its place, and nobody has to notice.
    private static func pinch(to wanted: Int, _ place: String, part: CGFloat = 1) {
        let from = columns, name = "From \(from) to \(wanted), \(place)", still = picture()
        let hand = CGPoint(x: 120, y: 400), screen = CGSize(width: 390, height: 763)
        let grown = pow(WallPlan(columns: wanted, screen: screen).width / WallPlan(columns: from, screen: screen).width, part)
        save("\(place)-\(from)-\(wanted)-antes")
        let start = Date()
        // Almost nothing, but it says which way it goes.
        let first: CGFloat = grown > 1 ? 1.01 : 0.99
        Hand.shared.fingers = .init(middle: hand, grown: first)
        wait(0.001)
        if ProcessInfo.processInfo.environment["PICTURES"] != nil { print("— \(name): \(Int(Date().timeIntervalSince(start) * 1000)) ms to begin") }
        wait(0.1)
        let touched = differences(still, picture())
        if touched > most(from) { save("\(place)-\(from)-\(wanted)-toca") }
        for i in 1...6 {
            Hand.shared.fingers = .init(middle: hand, grown: first * pow(grown, CGFloat(i) / 6))
            wait(0.03)
            if i == 3 { save("\(place)-\(from)-\(wanted)") }
        }
        wait(0.1)
        let held = picture()
        if part == 1 { save("\(place)-\(from)-\(wanted)-dedos") }
        Hand.shared.fingers = nil
        wait(1)
        let jump = part == 1 ? differences(held, picture()) : 0
        save("\(place)-\(from)-\(wanted)-fin")
        MacChecks.check("\(name): nothing jumps", columns == wanted && touched <= most(from) && jump <= most(wanted), "\(columns) columns, \(touched) dots when the fingers touch and \(jump) when they leave")
    }

    private static func most(_ columns: Int) -> Int { columns == 1 ? 50_000 : 400 }

    private static var columns: Int { UserDefaults.standard.object(forKey: WallPlan.key) as? Int ?? WallPlan.usual }

    private static var wall: UIScrollView? {
        func views(in view: UIView) -> [UIView] { [view] + view.subviews.flatMap(views) }
        return views(in: window).compactMap { $0 as? UIScrollView }.first
    }

    private static func scroll(to down: CGFloat, of wanted: Int) {
        guard let wall, columns == wanted else { return MacChecks.check("There's a wall to scroll", false, "\(columns) columns") }
        let most = wall.contentSize.height + wall.adjustedContentInset.bottom - wall.bounds.height
        wall.setContentOffset(CGPoint(x: 0, y: min(down, most) - wall.adjustedContentInset.top), animated: false)
        wait(0.6)
    }

    private static func wait(_ seconds: TimeInterval) {
        window?.layoutIfNeeded()
        CATransaction.flush()
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    }

    /// All of it but the clock's place and the buttons, which aren't part of this.
    private static func picture() -> [UInt8] { OpenPost.dots(in: CGRect(x: 0, y: 64, width: 390, height: 670), of: window, scale: 3) }

    private static func differences(_ one: [UInt8], _ other: [UInt8]) -> Int {
        guard one.count == other.count else { return .max }
        // Under 90 of 255, it moved less than a third of a dot, and that can't be seen. In the
        // feed, iOS puts each post up to half a dot away from a whole one: some edges still
        // show, one in two hundred. With a real jump it's one in five, or more.
        // With a loop it would take seconds: there are more than two million dots.
        let apart = vDSP.absolute(vDSP.subtract(vDSP.integerToFloatingPoint(one, floatingPointType: Float.self), vDSP.integerToFloatingPoint(other, floatingPointType: Float.self)))
        return Int(vDSP.sum(vDSP.threshold(vDSP.add(-90, apart), to: 0, with: .zeroFill).map { $0 > 0 ? Float(1) : 0 }))
    }

    private static func save(_ name: String) {
        guard ProcessInfo.processInfo.environment["PICTURES"] != nil else { return }
        FrontPage.save(OpenPost.picture(of: window), "pellizco-\(name)")
    }
}
