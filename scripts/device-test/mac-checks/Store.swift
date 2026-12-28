import SwiftData
import SwiftUI

/// The world of the App Store screenshots, in every language. Its photos aren't in the
/// repo: `prepare.sh` brings them, and without them this part isn't done. With PICTURES,
/// each screen is left there to look at (glass doesn't come out on the Mac).
@MainActor
enum Store {
    private static let languages = ["en", "es", "de", "fr", "it", "pt-BR", "ja", "zh-Hans"]
    private static var some: [String] { ProcessInfo.processInfo.environment["STORE_LANGUAGES"].map { $0.split(separator: ",").map(String.init) } ?? languages }

    static func all() throws {
        guard FileManager.default.fileExists(atPath: SandboxStart.storePhotos.path) else { return print("— The App Store's world: its photos aren't on this Mac") }
        OpenPost.prepareMac()
        for language in languages {
            setenv("SANDBOX_LANGUAGE", language, 1)
            words(language)
            try screens(language)
        }
    }

    /// What the app reads in each page, for the picture of the posts it finds.
    static func reading() throws {
        for language in some {
            setenv("SANDBOX_LANGUAGE", language, 1)
            var wrong: [String] = []
            for post in SandboxStorePost.voice(language).posts {
                let capture = SandboxStore.capture(post.role)
                guard let image = CGImage.decode(capture.file()) else { continue }
                let read = try ScreenshotReader.read(image)
                // As the robot does on the iPhone: the letters and numbers, not which quotation marks.
                func plain(_ text: String) -> String { String(text.filter { $0.isLetter || $0.isNumber }) }
                if plain(read.text) != plain(capture.text) { wrong.append("\(post.role): \(read.text)") }
                if read.name.filter({ $0 != " " }) != capture.author.name.filter({ $0 != " " }) || read.handle != capture.author.handle { wrong.append("\(post.role): \(read.name) @\(read.handle)") }
                if read.badge != capture.badge { wrong.append("\(post.role): \(read.badge?.rawValue ?? "no badge")") }
                if (read.photo != nil) != (capture.picture != nil) { wrong.append("\(post.role): photo \(read.photo != nil)") }
                if !read.isPost { wrong.append("\(post.role): not a post") }
            }
            MacChecks.check("\(language): the app reads them all", wrong.isEmpty, wrong.joined(separator: "\n      "))
            fflush(stdout)
        }
    }

    /// The first look at each screenshot, the one that decides whether it's read at all.
    static func quickLook() throws {
        guard FileManager.default.fileExists(atPath: SandboxStart.storePhotos.path) else { return }
        for language in some {
            setenv("SANDBOX_LANGUAGE", language, 1)
            var missed: [String] = []
            var looks = 0
            for post in SandboxStorePost.voice(language).posts { for (kind, isDark) in [(SandboxCapture.Kind.page, false), (.page, true), (.timeline, false)] {
                var capture = SandboxStore.capture(post.role)
                (capture.kind, capture.isDark) = (kind, isDark)
                guard let drawn = CGImage.decode(capture.file()) else { continue }
                // As wide as each iPhone's: the quick look doesn't read the same in all of them.
                for width in [1080, 1170, 1206, 1290, 1320] { try autoreleasepool {
                    guard let image = resized(drawn, to: width) else { return }
                    looks += 1
                    guard try !ScreenshotReader.mayHoldPost(image) else { return }
                    let seen = try Patience.recognize(image, cpuOnly: false) { ($0.recognitionLevel, $0.usesLanguageCorrection) = (.fast, false) }
                    missed.append("\(post.role) \(width) \(kind) \(isDark ? "dark" : "light") @\(capture.author.handle): \(seen.compactMap { $0.topCandidates(1).first?.string })")
                } }
            } }
            MacChecks.check("\(language): the quick look lets them all through", missed.isEmpty, "\(missed.count) of \(looks)" + missed.map { "\n—    \($0)" }.joined())
            fflush(stdout)
        }
    }

    private static func resized(_ image: CGImage, to width: Int) -> CGImage? {
        guard width != image.width else { return image }
        let height = image.height * width / image.width
        let page = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        page?.interpolationQuality = .high
        page?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return page?.makeImage()
    }

    private static func words(_ language: String) {
        let voice = SandboxStorePost.voice(language)
        MacChecks.check("\(language): one post of each", Set(voice.posts.map(\.role)).count == SandboxStorePost.Role.allCases.count && voice.posts.count == 14)
        let wrong = voice.people.map(\.handle).filter { $0.wholeMatch(of: #/[A-Za-z0-9_]{5,15}/#) == nil }
        MacChecks.check("\(language): usernames as X's", wrong.isEmpty, wrong.joined(separator: ", "))
        let picker = PhrasePicker(voice.posts.first { $0.role == .long }!.text)
        MacChecks.check("\(language): the phrase is one sentence of the long one", picker.sentences.contains { picker.text[$0] == voice.phrase }, "\(picker.sentences.map { String(picker.text[$0]) })")
        for (role, size) in [(SandboxStore.Role.focus, CGSize(width: 306, height: 322)), (.worries, CGSize(width: 126, height: 126))] {
            MacChecks.check("\(language): «\(role)» fits in its widget", WidgetTweet.fits(SandboxStore.tweet(role), in: .init(size: size), look: Look()))
        }
    }

    private static func screens(_ language: String) throws {
        let store = try MacChecks.start("store")
        let posts = try store.fetch(FetchDescriptor<Post>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))
        MacChecks.check("\(language): the wall has them all", posts.count == 14, "\(posts.count)")
        let marked = posts.filter { $0.badge == .blue }.count
        MacChecks.check("\(language): two accounts have the badge, in three posts", marked == 3 && Set(posts.filter { $0.badge != nil }.map(\.handle)).count == 2 && SandboxStore.tweet(.worries).badge == .blue, "\(marked)")
        guard ProcessInfo.processInfo.environment["PICTURES"] != nil, let app = MacChecks.app else { return try MacChecks.empty(store) }
        func keep(_ screen: some View, _ name: String, dark: Bool = false) { autoreleasepool { draw(screen, name, dark) } }
        func draw(_ screen: some View, _ name: String, _ dark: Bool) {
            let window = OpenPost.phone(screen.modelContainer(app))
            window.overrideUserInterfaceStyle = dark ? .dark : .light
            window.layoutIfNeeded()
            RunLoop.main.run(until: .now + 0.6)
            FrontPage.save(OpenPost.picture(of: window), "\(language)-\(name)")
            window.isHidden = true
            // Its posts are deleted before the next language, and it would still look at them.
            window.rootViewController = nil
            RunLoop.main.run(until: .now + 0.1)
        }
        let long = posts.max { $0.text.count < $1.text.count }!
        keep(WallView(), "wall")
        keep(EditorView(post: posts[0]), "post")
        keep(EditorView(post: posts.first { $0.style == .poster }!), "poster")
        keep(PhraseView(post: long, dark: true), "phrase", dark: true)
        long.phrase = SandboxStorePost.voice(language).phrase
        keep(EditorView(post: long), "phrase-done", dark: true)
        keep(SandboxHomeScreen(), "home")
        for dark in [false, true] { keep(SandboxSplitScreen(dark: dark), dark ? "split-dark" : "split") }
        for (key, value) in [(FontChoice.key, FontChoice.newYork.rawValue), (Ink.key, "#FF4500")] { UserDefaults.group.set(value, forKey: key) }
        keep(EditorView(post: posts[13]), "look-post")
        keep(SettingsView {}, "look")
        for key in [FontChoice.key, Ink.key] { UserDefaults.group.removeObject(forKey: key) }
        for (i, post) in posts.enumerated() { FrontPage.save(SandboxStore.capture(SandboxStorePost.voice(language).posts.first { $0.text == post.text }!.role).image().cgImage, "\(language)-page-\(i)") }
        try MacChecks.empty(store)
    }
}
