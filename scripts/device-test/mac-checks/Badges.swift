import SwiftUI
import UIKit

/// The badge of a verified account: where it goes in each style, and that it's only
/// there when it was in the screenshot.
@MainActor
enum Badges {
    /// How much of each official file isn't see-through.
    private static let filled: [Badge: CGFloat] = [.blue: 0.475, .business: 0.513, .government: 0.463]

    static func all() throws {
        let known = [Badge.blue: "verificada", .business: "timeline", .government: "oscuro"]
        for (badge, id) in known.sorted(by: { $0.key.rawValue < $1.key.rawValue }) {
            let with = SandboxWorld.capture(id).reading
            var without = with
            without.badge = nil
            for style in PostStyle.allCases {
                for dark in [false, true] {
                    // The row of the name in Classic, and the foot in the other two.
                    let (one, other) = (try Posters.pixels(with, style, dark: dark), try Posters.pixels(without, style, dark: dark))
                    let page = CGRect(x: 0, y: 0, width: 100, height: 125), foot = CGRect(x: 9, y: 125 - 9 - 7, width: 82, height: 8)
                    let place = style == .classic ? CGRect(x: 10, y: 0, width: 80, height: 125) : foot
                    // What's different is the badge, and nothing else has moved.
                    let there = one.changed(from: other, in: place) * place.width * place.height, all = one.changed(from: other, in: page) * 12_500
                    let side = 1.2 * (style == .classic ? 3.4 : style.signatureSize)
                    let whole = filled[badge]! * side * side
                    let isFine = there > whole * 0.88 && there < whole * 1.12 && all - there < 0.01 && one.painted(badge, in: place) * place.width * place.height > whole * 0.6
                    MacChecks.check("\(badge.rawValue) in \(style.rawValue), \(dark ? "dark" : "light")", isFine && other.painted(badge, in: page) * 12_500 < 0.5, String(format: "%.2f u² of %.2f, and %.2f anywhere else", there, whole, all - there))
                }
            }
        }
        try cut()
        widget()
    }

    /// A name that doesn't fit is cut, and the badge is still whole after it.
    private static func cut() throws {
        var long = SandboxWorld.capture("verificada").reading
        long.name = "Un nombre larguísimo que no cabe de ninguna manera en la línea"
        let page = try Posters.pixels(long, .classic), column = CGRect(x: 10, y: 0, width: 80, height: 125)
        let there = page.painted(.blue, in: column) * column.width * column.height
        MacChecks.check("After a name that's cut, the badge is whole", there > 7, String(format: "%.1f u²", there))
    }

    private static func widget() {
        let post = Post(SandboxWorld.capture("verificada").reading)
        for (style, isLock) in [(PostStyle.classic, false), (.poster, false), (.mono, false), (.classic, true)] {
            post.style = style
            Shelf.fill(with: [post])
            guard let tweet = Shelf.tweets().first else { return MacChecks.check("The widget has the post", false) }
            let space = WidgetTweet.Space(size: isLock ? CGSize(width: 160, height: 72) : CGSize(width: 138, height: 138), isLockScreen: isLock)
            let renderer = ImageRenderer(content: WidgetTweet(tweet: tweet, space: space, dark: false, look: Look()))
            renderer.scale = 3
            guard let image = renderer.cgImage else { return MacChecks.check("The widget can be drawn", false) }
            let isThere = Posters.Pixels(image).painted(.blue, in: CGRect(x: 0, y: 0, width: 100, height: 100 * CGFloat(image.height) / CGFloat(image.width))) > 0.001
            MacChecks.check("The widget in \(style.rawValue)\(isLock ? ", on the Lock Screen" : ""): \(isLock ? "without" : "with") the badge", isThere == !isLock)
        }
    }
}

private extension Posters.Pixels {
    func painted(_ badge: Badge, in place: CGRect) -> Double {
        share(of: place) { r, g, b in
            switch badge {
            case .blue: b > 180 && b - r > 100
            case .business: r > 170 && r - b > 90 && g > 100
            case .government: abs(r - 130) < 12 && abs(g - 154) < 12 && abs(b - 171) < 12
            }
        }
    }
}
