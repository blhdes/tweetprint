#if APP_SANDBOX
import SwiftData
import SwiftUI

/// The world of the App Store screenshots: the wall of someone who has used the app
/// for months (`store`), and the same posts still among the screenshots of someone
/// who has just installed it (`storeFirst`). Always the same, in each language.
@MainActor
enum SandboxStore {
    /// The app's own, unless the Mac checks ask for another.
    static var language: String { ProcessInfo.processInfo.environment["SANDBOX_LANGUAGE"] ?? Bundle.main.preferredLocalizations.first ?? "en" }
    private static var voice: SandboxStorePost.Voice { SandboxStorePost.voice(language) }

    typealias Role = SandboxStorePost.Role

    private static let pictures: [Role: String] = [
        .selfie: "courbet.jpg", .cats: "gatos.jpg", .friday: "perro.jpg", .plans: "ducreux.jpg", .coffee: "cafe.jpg", .cat: "gato.jpg", .sky: "cielo.jpg",
    ]

    /// The accounts with X's badge, by their place in `people`: the one of the first post
    /// and the one of the long one. The user asked for them to be seen (2026-12-28).
    static let verified: Set<Int> = [3, 4]

    /// The wall, newest first. What each one chose for it: nil follows the iPhone.
    private static let wall: [(role: Role, style: PostStyle, isDark: Bool?)] = [
        (.selfie, .classic, nil), (.focus, .poster, true), (.group, .classic, nil), (.cat, .classic, nil), (.friday, .classic, true), (.worries, .poster, nil),
        (.toast, .mono, nil), (.sky, .poster, nil), (.long, .classic, nil), (.cats, .classic, nil), (.hardware, .classic, true), (.coffee, .classic, nil),
        (.plans, .classic, nil), (.accordion, .poster, nil),
    ]

    /// Among the screenshots, what isn't a post too.
    static var library: [(id: String, capture: SandboxCapture)] {
        let found: [Role] = [.selfie, .toast, .cats, .friday, .group, .sky, .worries, .coffee, .focus, .plans, .hardware, .cat, .long, .accordion]
        let posts = found.map { ($0.rawValue, capture($0)) }
        return Array(posts.prefix(3)) + SandboxCapture.others + posts.dropFirst(3)
    }

    static func capture(_ role: Role) -> SandboxCapture {
        let voice = voice
        guard let post = voice.posts.first(where: { $0.role == role }) else { fatalError("[sandbox] there's no «\(role)» in \(language)") }
        let who = voice.people[post.author]
        return SandboxCapture(
            author: .init(name: who.name, handle: who.handle, hue: 0, picture: "cara-\(post.author + 1).jpg"),
            text: post.text, badge: verified.contains(post.author) ? .blue : nil, picture: pictures[role], title: voice.title, date: voice.date
        )
    }

    /// The first post in X, with everything around it, and with only what the app keeps.
    static func beforeAndAfter(dark: Bool) -> (before: UIImage, after: UIImage) {
        let voice = voice
        var before = capture(.selfie), after = before
        before.isDark = dark
        before.around = .init(follow: voice.follow, answer: voice.answer, replies: zip([6, 7], voice.replies).map { place, text in
            (.init(name: voice.people[place].name, handle: voice.people[place].handle, hue: 0, picture: "cara-\(place + 1).jpg"), text)
        })
        after.isClean = true
        return (before.image(), after.image())
    }

    static func fillWall(in store: ModelContext, but last: String?, from day: Date) throws {
        for (i, one) in wall.enumerated() where one.role.rawValue != last {
            let capture = capture(one.role)
            // The first one is shared, and the video needs its screenshot: only posts that came from one have it.
            let original = i == 0 ? capture.image().cgImage.flatMap(Capture.original) : nil
            let post = Post(capture.reading, date: day.addingTimeInterval(-86_400 - 3600 * Double(i)), original: original)
            (post.style, post.dark) = (one.style, one.isDark)
            store.insert(post)
        }
        try store.save()
    }

    /// For the widgets, as the app leaves it for them.
    static func tweet(_ role: Role) -> Shelf.Tweet {
        let reading = capture(role).reading, chosen = wall.first { $0.role == role }!
        return .init(text: reading.text, name: reading.name, handle: reading.handle, badge: reading.badge, avatar: reading.avatar?.encoded(as: .png), style: chosen.style.rawValue, dark: chosen.isDark, date: .distantPast)
    }
}

/// The same screenshot in two halves, before and after: «La limpias tú», from the workshop
/// of the front page (`workshop/home.html`, first=finger). The app does it by itself, all at
/// once, so this is only to tell it in one picture.
struct SandboxSplitScreen: View {
    private static let bar: CGFloat = 3
    let before: UIImage, after: UIImage
    /// Where the bar is, as a part of the width.
    private let half: CGFloat

    init(dark: Bool) {
        (before, after) = SandboxStore.beforeAndAfter(dark: dark)
        half = Self.quietest(after)
    }

    /// The place to the left of the title where the bar covers the fewest letters:
    /// the words fall differently in each language.
    private static func quietest(_ clean: UIImage) -> CGFloat {
        guard let image = clean.cgImage, let map = PixelMap(image) else { return 0.45 }
        let point = CGFloat(image.width) / clean.size.width
        func ink(_ y: Int, _ columns: some Sequence<Int>) -> Int { columns.reduce(0) { $0 + (map.isInk($1, y) ? 1 : 0) } }
        // The author and the words: from under the title to the picture, the first row that's nearly full.
        let across = Array(stride(from: Int(24 * point), to: Int(376 * point), by: 4))
        var end = Int(96 * point)
        while end < Int(400 * point), ink(end, across) * 10 < across.count * 7 { end += 1 }

        var best: CGFloat = 180, fewest = Int.max
        // From the middle to the left: between equals, the nearest to the middle.
        for place in stride(from: CGFloat(180), through: 150, by: -0.5) {
            let columns = Int((place - bar / 2 - 1) * point)...Int((place + bar / 2 + 1) * point)
            var covered = 0
            for y in Int(96 * point)..<end where ink(y, columns) > 0 { covered += 1 }
            if covered < fewest { (best, fewest) = (place, covered) }
        }
        return best / clean.size.width
    }

    var body: some View {
        GeometryReader { screen in
            let width = screen.size.width
            ZStack(alignment: .topLeading) {
                page(before, width)
                page(after, width).mask(alignment: .leading) { Rectangle().frame(width: width * half) }
                Rectangle().fill(.black).frame(width: Self.bar).offset(x: width * half - Self.bar / 2)
            }
        }
        .background(.white)
        .ignoresSafeArea()
        .statusBarHidden()
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "sandbox.split"))
    }

    private func page(_ picture: UIImage, _ width: CGFloat) -> some View {
        Image(uiImage: picture).resizable().frame(width: width, height: width * picture.size.height / picture.size.width)
    }
}

/// A Home Screen with two of the app's widgets, that the robot can't have: the test app
/// goes without them. What's in each one is the widget's own code (`WidgetTweet`), in
/// the sizes and places of an iPhone 13. No other app in it.
struct SandboxHomeScreen: View {
    private static let left: CGFloat = 26, top: CGFloat = 77, row: CGFloat = 98, column = (338 - 60) / CGFloat(3)

    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear.overlay { if let picture = SandboxCapture.stored("fondo.jpg") { Image(uiImage: picture).resizable().scaledToFill() } }
            widget(SandboxStore.tweet(.focus), CGSize(width: 338, height: 354)).offset(x: Self.left, y: Self.top)
            widget(SandboxStore.tweet(.worries), CGSize(width: 158, height: 158)).offset(x: Self.left, y: Self.top + 4 * Self.row)
            if let icon = SandboxCapture.stored("icono.png") {
                VStack(spacing: 5) {
                    Image(uiImage: icon).resizable().frame(width: 60, height: 60)
                    Text(verbatim: "Postprint").font(.system(size: 12)).foregroundStyle(.white).fixedSize()
                }
                .frame(width: 60)
                .offset(x: Self.left + 2 * Self.column, y: Self.top + 4 * Self.row)
            }
        }
        .ignoresSafeArea()
        .statusBarHidden()
    }

    /// As `TurnView` in `Extensions/Widgets`.
    private func widget(_ tweet: Shelf.Tweet, _ size: CGSize) -> some View {
        let dark = tweet.dark ?? (scheme == .dark)
        return WidgetTweet(tweet: tweet, space: .init(size: CGSize(width: size.width - 32, height: size.height - 32)), dark: dark, look: look)
            .frame(width: size.width, height: size.height)
            .background(dark ? Color.black : .white, in: .rect(cornerRadius: 24, style: .continuous))
    }
}
#endif
