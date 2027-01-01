import SwiftData
import SwiftUI

/// The app's own code with the invented data, without a screen. The first time
/// after changing something it takes some minutes more: macOS gets its text
/// reader ready for each new program.
@main
struct MacChecks {
    /// What has to come out of each invented screenshot. Without emoji, that can't be read.
    static let expected: [String: String] = Dictionary(uniqueKeysWithValues: SandboxCapture.named.map { id, capture in
        (id, capture.text)
    })

    @MainActor
    static func main() async {
        do {
            // With this Mac's memory full, Apple's reader stops answering. The first part
            // doesn't need it, and the others can go one at a time: MAC_CHECKS=reading …/run.sh
            let part = ProcessInfo.processInfo.environment["MAC_CHECKS"]
            // The first one: updated, the app opens the wall of 1.0 before any other.
            if part == nil || part == "updating" { try Instagram.updating() }
            if part == nil || part == "pinching" { try Pinching.all() }
            if part == nil || part == "screens" {
                try await recipes()
                lines()
                sizes()
                try opening()
            }
            if part == nil || part == "front" { try FrontPage.screens() }
            if part == nil || part == "store" {
                try Store.all()
                try Store.quickLook()
            }
            // Only if asked for: a hundred pages. STORE_LANGUAGES=es,ja for some of them.
            if part == "store-reading" { try Store.reading() }
            if part == nil || part == "waiting" { try await waiting() }
            if part == nil || part == "front" { try await FrontPage.waiting() }
            if part == nil || part == "reading" { try await reading() }
            if part == nil || part == "searching" { try await searching() }
            // Apple's reader many times: one part on its own.
            if part == "instagram" {
                try await Instagram.reading()
                try await Instagram.joining()
                try await Instagram.searching()
            }
            if part == nil || part == "sharing" { try await shareMenu() }
        } catch {
            check("Nothing stopped halfway", false, "\(error)")
        }
    }

    /// The app's own door to its posts: a context is nothing without it.
    @MainActor static var app: ModelContainer?

    @MainActor static func start(_ recipe: String?, _ orders: [String: String] = [:]) throws -> ModelContext {
        SandboxWorld.start(from: recipe, isSlow: false, orders: orders)
        let opened = try Posts.open()
        app = opened
        return opened.mainContext
    }

    @MainActor static func empty(_ store: ModelContext) throws {
        for post in try store.fetch(FetchDescriptor<Post>()) { store.delete(post) }
        try store.save()
    }

    // MARK: - The lines

    /// In the App Store screenshots, German and French had lines starting with “ and with ».
    @MainActor static func lines() {
        for text in ["hab „kein Problem!“ geschrieben. es gab mehrere Probleme", "j’ai répondu « pas de souci ! » avec pas mal de soucis", "Quoi ? Rien : juste ça ; voilà !", "er sagt »kein Problem« und geht wieder nach Hause", "ho scritto “nessun problema!” con diversi problemi"] {
            var wrong: [String] = []
            for width in stride(from: CGFloat(140), to: 420, by: 7) {
                for face in [Typeface(choice: .inter, weight: .semibold, tracking: -0.025), Typeface(choice: .sanFrancisco), Typeface()] {
                    let cut = WordFitter(text: text, face: face, width: width, u: 4).fit(height: 400, room: 400, max: 48)
                    // Nothing lost, nothing split, and no line with the end of the one before.
                    let isWhole = cut.lines.joined(separator: " ") == text
                    let isRight = !cut.lines.contains { $0.wholeMatch(of: #/[!?:;”].*|» .*|»|“ .*|“|.*(?:„| «)|«/#) != nil }
                    if !isWhole || !isRight { wrong.append("\(Int(width)): \(cut.lines)") }
                }
            }
            check("No line starts with what closes the one before: \(text.prefix(24))…", wrong.isEmpty, wrong.first ?? "")
        }
    }

    /// The size chosen in Settings is as big as the words may get: what was smaller already
    /// stays as it was, and nothing gets hard to read.
    @MainActor static func sizes() {
        var wrong: [String] = [], changed = 0
        for (name, capture) in SandboxCapture.named where !capture.text.isEmpty {
            for style in PostStyle.allCases {
                let content = PostContent(capture.reading)
                func letters(_ size: TextSize) -> CGFloat { PostCanvas(content: content, style: style, dark: false, look: Look(size: size)).letterSize ?? 0 }
                let large = letters(.large), most = style.maxSize * (content.isInstagram && content.photo != nil ? PhotoFirst.letters : 1)
                for size in [TextSize.small, .medium] {
                    let (found, expected) = (letters(size), min(large, max(WordFitter.smallest, most * size.scale)))
                    if abs(found - expected) > 0.06 { wrong.append("\(name), \(style), \(size): \(found), not \(expected)") }
                    if found < large - 0.06 { changed += 1 }
                }
            }
        }
        check("The size of the text: only what's bigger than the one chosen changes", wrong.isEmpty && changed > 0, wrong.isEmpty ? "\(changed) images are smaller" : wrong.joined(separator: "\n      "))
    }

    // MARK: - The recipes

    @MainActor static func recipes() async throws {
        for (recipe, posts, photos) in [("normal", 0, 25), ("six", 6, 25), ("wall", 8, 25), ("full", 300, 25), ("many", 0, 161), ("nothing", 0, 1)] {
            let store = try start(recipe)
            let there = SandboxWorld.report
            check("Recipe «\(recipe)»", there.postCount == posts && there.photoCount == photos, "\(there.postCount) posts, \(there.photoCount) pictures")
            try empty(store)
        }
        let texts = (0..<300).map { SandboxCapture.filler($0).text }
        check("The 300 posts are all different", Set(texts).count == 300)
    }

    // MARK: - A post, full screen

    @MainActor static func opening() throws {
        let store = try start("six")
        guard let app, let post = try store.fetch(FetchDescriptor<Post>()).first else { return check("There's a post to open", false) }
        OpenPost.inEveryStyle(post, app)
        OpenPost.cover(post, app)
        OpenPost.fromTheShareMenu(post, app)
        OpenPost.ownLook(post, app)
        try empty(store)
        let capture = SandboxWorld.capture("foto")
        guard let picture = CGImage.decode(capture.file()) else { return check("The invented screenshot can be opened", false) }
        OpenPost.cleaning(Capture(image: picture, reading: capture.reading))
        OpenPost.waiting(Capture(image: picture, reading: capture.reading))
        OpenPost.comingIn(Capture(image: picture, reading: capture.reading))
        // The color behind it, before anything is read.
        let wrong = SandboxCapture.named.filter { _, capture in
            guard let image = CGImage.decode(capture.file()), let map = PixelMap(image) else { return true }
            return PixelMap.background(of: image) != PixelMap.color(map.background)
        }
        check("The color behind each screenshot is the same before it's read", wrong.isEmpty, "\(wrong.map(\.0))")
        OpenPost.title()
        try Phrases.all(store)
        try Posters.all()
        try Badges.all()
    }

    /// Needs Apple's reader, slowed down so there's something to see. The wall goes first:
    /// see `OpenPost.waiting`.
    @MainActor static func waiting() async throws {
        // The first reading of a new program can take minutes on a Mac.
        if let image = CGImage.decode(SandboxWorld.capture("corto").file()) { _ = try ScreenshotReader.read(image) }
        let store = try start("six", ["SANDBOX_ACCESS": "all", "SANDBOX_READER": "1.5x1"])
        if let app { OpenPost.fromTheWall(app) }
        try empty(store)

        _ = try start("normal", ["SANDBOX_READER": "1.5x1"])
        let adding = Adding()
        let work = Task { await adding.read(PhotosPickerItem(id: "corto")) }
        try await Task.sleep(for: .seconds(1))
        check("While it's read, its picture is already there", adding.unread.count == 1 && adding.waiting?.picture != nil && adding.captures.isEmpty)
        adding.putAside()
        check("Put aside, it's still being read", adding.waiting == nil && adding.unread.count == 1)
        await work.value
        check("… and it's cleaned all the same", adding.captures.count == 1 && adding.unread.isEmpty, "\(String(describing: adding.problem))")
        check("… but coming in over what's there", adding.captures.first?.isNew == true)
        let another = Adding()
        await another.read(PhotosPickerItem(id: "corto"))
        check("One that was on screen goes on from there", another.captures.first?.isNew == false, "\(String(describing: another.problem))")
        await another.read(PhotosPickerItem(id: "largo"))
        check("… and the next one comes in over it", another.captures.count == 2 && another.captures.last?.isNew == true, "\(String(describing: another.problem))")
    }

    // MARK: - Each kind of screenshot

    @MainActor static func reading() async throws {
        let store = try start("normal", ["SANDBOX_LAST": "cita"])
        for (id, capture) in SandboxCapture.named {
            let adding = Adding()
            await adding.read(PhotosPickerItem(id: id))
            guard let found = adding.captures.first else {
                check("Reading «\(id)»", false, "\(String(describing: adding.problem))")
                continue
            }
            let read = found.reading
            let isFine = plain(read.text) == plain(expected[id] ?? "") && read.name == capture.author.name && read.handle == capture.author.handle
                && read.avatar != nil && (read.photo != nil) == !capture.photos.isEmpty && read.isPost && read.badge == capture.badge
            check("Reading «\(id)»", isFine, "\(read.name) @\(read.handle), \(read.photo == nil ? "no photo" : "photo"), \(read.badge?.rawValue ?? "no badge"): \(read.text.debugDescription)")
            _ = adding.save(found, in: store)
        }
        let quotation = Adding()
        await quotation.read(PhotosPickerItem(id: "cita"))
        let words = quotation.captures.first?.reading.text ?? ""
        check("Reading «cita»: the quote opens and closes", words.hasPrefix("\"A veces") && words.contains("excusa.\"") && words.hasSuffix("— Mi abuela"), words.debugDescription)
        for id in ["guion", "mencion"] {
            let read = try ScreenshotReader.read(SandboxWorld.capture(id).image().cgImage!), capture = SandboxWorld.capture(id)
            check("Reading «\(id)»: the user whole, and the number", read.handle == capture.author.handle && plain(read.text) == plain(capture.text), "@\(read.handle): \(read.text.debugDescription)")
        }
        SandboxWorld.refresh()
        check("All of them stay on the wall", SandboxWorld.report.postCount == SandboxCapture.named.count, "\(SandboxWorld.report.postCount)")

        let again = Adding()
        await again.read(PhotosPickerItem(id: "corto-otra-vez"))
        if let found = again.captures.first { _ = again.save(found, in: store) }
        SandboxWorld.refresh()
        check("One that was there doesn't come in twice", SandboxWorld.report.postCount == SandboxCapture.named.count, "\(SandboxWorld.report.postCount)")

        let camera = Adding()
        await camera.read(PhotosPickerItem(id: "paisaje"))
        check("A photo without words says so", camera.captures.isEmpty && camera.problem?.key == "There is no text in this picture.", camera.problem?.key ?? "nothing")
        try empty(store)
    }

    /// Spaces and lines apart: only the words.
    static func plain(_ text: String) -> [Substring] { text.split(whereSeparator: \.isWhitespace) }

    // MARK: - Among the screenshots

    @MainActor static func searching() async throws {
        let store = try start("normal", ["SANDBOX_ACCESS": "all"])
        let first = Rescue()
        await first.start(saved: [])
        check("It finds every post, once", first.found.count == SandboxCapture.named.count, "\(first.found.count): \(first.found.map(\.id))")
        check("The photo from the camera isn't looked at", first.total == 24, "\(first.total)")
        check("The ones in iCloud wait to be asked for", first.inCloud.count == 2 && SandboxWorld.report.downloaded.isEmpty, "\(first.inCloud.count)")
        await first.lookInCloud()
        check("Asked for, they come too", first.found.count == SandboxCapture.named.count + 2, "\(first.found.count)")
        if let one = first.found.first { first.toggle(one) }
        try first.save(in: store)
        SandboxWorld.refresh()
        check("All but the one that was tapped are saved", SandboxWorld.report.postCount == first.found.count - 1, "\(SandboxWorld.report.postCount)")

        let second = Rescue()
        await second.start(saved: try store.fetch(FetchDescriptor<Post>()))
        check("The next search only looks at what's left", second.total == 2, "\(second.total): \(second.found.map(\.id))")
        try empty(store)

        _ = try start("normal", ["SANDBOX_ACCESS": "some"])
        let some = Rescue()
        await some.start(saved: [])
        check("With access to some, it says so", some.limited && some.total > 0 && some.total <= 5, "\(some.total)")
        _ = try start("normal", ["SANDBOX_ACCESS": "none"])
        let none = Rescue()
        await none.start(saved: [])
        check("With no access, it says so", none.stage == .denied)

        // As when the app closes halfway: what was found isn't saved, and what
        // had been looked at isn't looked at again.
        try? FileManager.default.removeItem(at: .applicationSupportDirectory.appending(path: "not-tweets-2.json"))
        _ = try start("many", ["SANDBOX_ACCESS": "all"])
        let long = Rescue()
        let work = Task { await long.start(saved: []) }
        while long.checked < 104 { try await Task.sleep(for: .milliseconds(50)) }
        let skipped = Screenshots.withoutTweet().count
        long.stop()
        await work.value
        check("Halfway, it has written down the ones without a post", skipped == 80, "\(skipped)")
        check("Stopped, it keeps what it found", long.stage == .choosing && long.found.count >= 20, "\(long.found.count)")
        let rest = Rescue()
        await rest.start(saved: [])
        check("The next one doesn't start over", rest.total <= 80 && rest.found.count == 32, "\(rest.total) looked at, \(rest.found.count) found")
    }

    // MARK: - The share menu

    @MainActor static func shareMenu() async throws {
        let store = try start("normal")
        SandboxWorld.meanwhile("share:corto")
        check("What was shared waits its turn", SandboxWorld.report.inbox == 1, "\(SandboxWorld.report.inbox)")
        let post = await Adding().collect(in: store)
        SandboxWorld.refresh()
        check("… and the app finishes it", post?.text == expected["corto"] && SandboxWorld.report.inbox == 0 && SandboxWorld.report.postCount == 1, post?.text ?? "nothing")

        if let post {
            post.style = .mono
            try store.save()
            Shelf.fill(with: [post])
            SandboxWorld.refresh()
            check("The widget gets it", SandboxWorld.report.shelf.count == 1 && SandboxWorld.report.posts.first?.style == "mono", "\(SandboxWorld.report.shelf)")
            Shelf.remove(post.createdAt)
            SandboxWorld.refresh()
            check("Deleted, it goes from the widget too", SandboxWorld.report.shelf.isEmpty)

            let image = SharedImage(canvas: PostCanvas(content: post.content, style: .classic, format: .portrait, dark: true, look: Look()), name: post.fileName)
            let place = try image.write(), file = await SandboxShare.describe(file: place)
            check("The image to share", file.text.contains("1080 × 1350 · oscuro") && file.text.hasPrefix("ejemplo1-perder-el-tren-y"), file.text)
            let shared = SharedFile(place), forInstagram = shared.item(for: "com.burbn.instagram.shareextension") as? UIImage
            check("Instagram gets the picture itself, and the rest the file", forInstagram?.size == CGSize(width: 1080, height: 1350) && shared.item(for: "com.apple.UIKit.activity.Mail") as? URL == place && shared.item(for: nil) as? URL == place)
            let paper = await SandboxShare.describe(file: try SharedSheets(canvases: [image.canvas], name: "hoja").write())
            check("The page to print", paper.text.contains("1 pages · 595 × 842 pt"), paper.text)
            // Twelve short ones, one after another: none is cut in two and none is left out.
            let strip = StripCanvas(content: post.content, style: .classic, dark: false, look: Look()), many = Array(repeating: strip, count: 12)
            let sheets = Exporter.sheets(of: many.map(\.height)), most = Int(StripCanvas.page.height / strip.height)
            check("In strips, as many in each page as fit", sheets.flatMap(Array.init) == Array(0..<12) && sheets.dropLast().allSatisfy { $0.count == most }, "\(sheets)")
            for cut in CutMark.allCases {
                let page = await SandboxShare.describe(file: try SharedStrips(strips: many, cut: cut, name: "tiras").write())
                check("The page in strips, with «\(cut)»", page.text.contains("\(sheets.count) pages · 595 × 842 pt"), page.text)
            }
            let film = await SandboxShare.describe(file: try await SharedVideo(screenshot: post.original ?? Data(), clean: image).write())
            check("The video", film.text.contains("1080 × 1920") && film.picture != nil, film.text)
        }
        try empty(store)
    }

    static func check(_ title: String, _ passed: Bool, _ note: String = "") {
        print("\(passed ? "✅" : "❌") \(title)\(note.isEmpty ? "" : " · \(note)")")
    }
}
