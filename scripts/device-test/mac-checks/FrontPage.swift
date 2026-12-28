import SwiftData
import SwiftUI
import UIKit

/// The front page: the welcome, the wall with the last screenshot waiting on it, and
/// when that one is there and when it isn't. With PICTURES=folder it also leaves
/// pictures of each screen, to look at them (without the glass, that a Mac doesn't draw).
@MainActor
enum FrontPage {
    /// No `await` in here, and before the parts that have one: after one, the windows
    /// stand still.
    static func screens() throws {
        middle()
        places()
        welcome()
        bars()
        tiles()
        do {
            try onTheWall()
        } catch is Patience.GaveUp {
            print("— The last screenshot on the whole wall wasn't looked at: Apple's reader doesn't answer")
        }
    }

    /// Before the tap, as many as fit on a screen. It doesn't need Apple's reader.
    private static func tiles() {
        OpenPost.prepareMac()
        let ids = ["timeline", "largo", "foto", "oscuro", "varias", "alta"]
        let captures = ids.compactMap(read)
        let window = OpenPost.phone(WallGrid(items: captures) { WaitingTile(capture: $0, width: $1) {} save: { true } } header: { EmptyView() }
            .background(Color.wall(dark: false)).environment(\.locale, Locale(identifier: "es")))
        wait(0.6)
        let picture = OpenPost.picture(of: window)
        save(picture, "esperando")
        // The dark one takes all of its place, from side to side: it came out narrow.
        let place = CGRect(x: 52, y: 74, width: 43.5, height: 54), black = picture.map { Posters.Pixels($0).share(of: place) { r, g, b in r + g + b < 60 } } ?? 0
        MacChecks.check("A screenshot that waits fills its place", captures.count == ids.count && black > 0.7, String(format: "%.0f %%", black * 100))
        window.isHidden = true
    }

    // MARK: - The sample

    /// What's around the sample is placed by how tall the post is.
    private static func middle() {
        for (name, capture) in SandboxCapture.named where capture.photos.count < 2 {
            let canvas = PostCanvas(content: PostContent(capture.reading), style: .classic, dark: false)
            guard let image = try? Exporter.image(canvas) else { MacChecks.check("«\(name)» can be drawn", false); continue }
            let rows = Posters.Pixels(image).writtenRows(), top = (125 - canvas.blockHeight / 4.4) / 2
            // The author's picture is the highest, and the last line can have letters that go under it.
            let isFine = abs(rows.lowerBound - top) < 0.6 && (-0.6...2.6).contains(rows.upperBound - (125 - top))
            if !isFine { MacChecks.check("How tall «\(name)» is", false, "from \(rows.lowerBound) to \(rows.upperBound) u, and it says from \(top) to \(125 - top)") }
        }
        MacChecks.check("Each post is as tall as it says", true)
    }

    private static func welcome() {
        OpenPost.prepareMac()
        for (name, dark, size, language) in [("claro", false, DynamicTypeSize.large, "es"), ("oscuro", true, .large, "es"), ("grande", false, .accessibility5, "de"), ("grande-es", false, .accessibility5, "es"), ("aleman", false, .large, "de"), ("japones", false, .large, "ja"), ("frances", false, .xxxLarge, "fr")] {
            let screen = Welcome(picked: .constant(nil), reading: false) {} findPosts: {}
                .background(Color.wall(dark: dark))
                .environment(\.locale, Locale(identifier: language)).environment(\.dynamicTypeSize, size).environment(\.colorScheme, dark ? .dark : .light)
            let window = OpenPost.phone(screen)
            window.overrideUserInterfaceStyle = dark ? .dark : .light
            wait(0.5)
            let before = OpenPost.picture(of: window)
            save(before, "bienvenida-\(name)-antes")
            wait(2.2)
            let after = OpenPost.picture(of: window)
            save(after, "bienvenida-\(name)")
            if name == "claro" { MacChecks.check("The sample loses what's around it by itself", written(before) > written(after) + 300, "\(written(before)) dots, and then \(written(after))") }
            window.isHidden = true
        }
    }

    /// The main button says its name whenever it fits. In German it was as wide as its
    /// name and had a «+» in it. With PICTURES, in every language.
    private static func bars() {
        OpenPost.prepareMac()
        var wrong: [String] = []
        let languages = ProcessInfo.processInfo.environment["PICTURES"].map { _ in ["es", "en", "de", "fr", "it", "ja", "pt-BR", "zh-Hans"] } ?? ["en"]
        for language in languages {
            for (name, size) in [("s", DynamicTypeSize.small), ("m", .medium), ("l", .large), ("xl", .xLarge)] {
                let bar = WallBar(picked: .constant(nil), query: .constant(""), searching: .constant(false), canSearch: true, isReading: false) {}
                    .padding(.horizontal, 20)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.wall(dark: false))
                    .environment(\.locale, Locale(identifier: language)).environment(\.dynamicTypeSize, size)
                let window = OpenPost.phone(bar)
                wait(0.15)
                let picture = OpenPost.picture(of: window)
                if name == "l" { save(picture, "barra-\(language)") }
                // Two dots a point: what's written takes all of it but the 20 points of each side.
                let button = picture.map { Posters.Pixels($0).button() } ?? (whole: 0, name: 0)
                if button.name < 52 || abs(button.whole - 80 - button.name) > 14 { wrong.append("\(language) \(name): \(button.name) of \(button.whole)") }
                window.isHidden = true
            }
        }
        MacChecks.check("The button to add says its name", wrong.isEmpty, wrong.joined(separator: ", "))
    }

    // MARK: - The last screenshot

    /// An invented screenshot, and where its author, its words and its photo are, as the
    /// reader would say. They're drawn at 3 pixels for each point (`SandboxCapture`).
    private static func read(_ id: String) -> Capture? {
        let capture = SandboxWorld.capture(id)
        guard let image = CGImage.decode(capture.file()) else { return nil }
        let isTimeline = capture.kind == .timeline, left: CGFloat = isTimeline ? 64 : 16, start: CGFloat = isTimeline ? 90 : 96
        let words = (capture.text as NSString).boundingRect(with: CGSize(width: 386 - left, height: 2000), options: .usesLineFragmentOrigin, attributes: [.font: UIFont.systemFont(ofSize: 17)], context: nil).height
        var boxes = [CGRect(x: 16, y: start, width: 200, height: 40), CGRect(x: left, y: start + (isTimeline ? 23 : 54), width: 386 - left, height: words)]
        if !capture.photos.isEmpty { boxes.append(CGRect(x: 16, y: boxes[1].maxY + 12, width: 370, height: capture.isTall ? 734 - boxes[1].maxY - 12 : capture.photos.count == 1 ? 230 : 250)) }
        var reading = capture.reading
        reading.kept = boxes.map { CGRect(x: $0.minX * 3, y: $0.minY * 3, width: $0.width * 3, height: $0.height * 3) }
        reading.background = PixelMap.background(of: image) ?? reading.background
        return Capture(image: image, reading: reading, screenshot: id)
    }

    /// In its place on the wall, what stays is whole and in the middle.
    private static func places() {
        var wrong: [String] = []
        var seen = 0
        for (name, _) in SandboxCapture.named {
            guard let found = read(name) else { continue }
            let image = found.image, width: CGFloat = 170, height: CGFloat = 212.5
            seen += 1
            let top = WaitingTile.place(of: found, width: width, height: height), scale = width / CGFloat(image.width)
            let first = found.reading.kept.map(\.minY).min()! * scale + top, last = found.reading.kept.map(\.maxY).max()! * scale + top
            if first < 0 || first > height / 2 || (last - first < height - 24 && last > height) || top > 0 || top + CGFloat(image.height) * scale < height - 1 { wrong.append("\(name): from \(Int(first)) to \(Int(last))") }
        }
        MacChecks.check("In its place on the wall, the post of each screenshot can be seen", wrong.isEmpty && seen == SandboxCapture.named.count, wrong.joined(separator: ", "))
    }

    static func waiting() async throws {
        forget()
        var store = try MacChecks.start("normal")
        let last = NewScreenshots()
        await last.look(saved: [])
        MacChecks.check("Without access to Photos, it asks for nothing and nothing waits", last.first == nil && SandboxWorld.report.access == "not asked" && SandboxWorld.report.opened.isEmpty)
        store = try MacChecks.start("normal", ["SANDBOX_ACCESS": "some"])
        await last.look(saved: [])
        MacChecks.check("With access to some, neither", last.first == nil && SandboxWorld.report.opened.isEmpty)

        store = try MacChecks.start("normal", ["SANDBOX_ACCESS": "all"])
        async let one: Void = last.look(saved: [])
        async let two: Void = last.look(saved: [])
        _ = await (one, two)
        SandboxWorld.refresh()
        MacChecks.check("With access to all, the last one waits", last.first?.screenshot == "corto" && last.first?.reading.text == MacChecks.expected["corto"], last.first?.reading.text ?? "nothing")
        MacChecks.check("… read only once", SandboxWorld.report.opened["corto"] == 1, "\(SandboxWorld.report.opened)")

        guard let capture = last.first else { return }
        let post = try store.keep(Post(capture))
        await last.look(saved: [post])
        MacChecks.check("Once it's cleaned, it doesn't wait any more", last.first == nil)
        NewScreenshots.hide([post.screenshot!])
        store.delete(post)
        try store.save()
        let again = NewScreenshots()
        await again.look(saved: [])
        MacChecks.check("Deleted from the wall, it doesn't come back", again.first == nil)

        forget()
        // Added with the button: nobody knows which screenshot it was.
        let byHand = try store.keep(Post(Capture(image: capture.image, reading: capture.reading)))
        await again.look(saved: [byHand])
        MacChecks.check("One that was added by hand doesn't wait either", again.first == nil)
        store.delete(byHand)
        try store.save()
        await again.look(saved: [])
        MacChecks.check("… not even if its post is deleted", again.first == nil)

        forget()
        let other = SandboxCapture.others[0]
        SandboxLibrary.change { $0.photos.insert(.init(id: "otra-cosa", capture: other.capture, date: .now), at: 0) }
        await again.look(saved: [])
        MacChecks.check("The first time, if the last one has no post, nothing waits", again.first == nil && Screenshots.withoutTweet().contains("otra-cosa"))
        try await several()
        forget()
    }

    /// The ones captured after the app was opened: all of them, one after another.
    private static func several() async throws {
        forget()
        let store = try MacChecks.start("normal", ["SANDBOX_ACCESS": "all"]), new = NewScreenshots()
        func opened(_ id: String) -> Int { SandboxLibrary.read { $0.opened[id] ?? 0 } }
        await new.look(saved: [])
        let before = new.newest
        // The last one has nothing to clean, and it hid the ones before.
        for id in ["largo", "colores", SandboxCapture.others[0].id] { SandboxWorld.captured(id) }
        let end = Date().addingTimeInterval(5)
        while Date() < end, new.newest == before { try await Task.sleep(for: .seconds(0.05)) }
        MacChecks.check("A screenshot that's saved with the app open is noticed", before == "corto" && new.newest == "\(SandboxCapture.others[0].id)-nueva", new.newest ?? "none")
        await new.look(saved: [])
        MacChecks.check("Of several, the last one with a post waits first", new.first?.screenshot == "colores-nueva", new.first?.screenshot ?? "nothing")
        MacChecks.check("… and only the next one is read meanwhile", opened("largo-nueva") == 1 && opened("corto") == 1)
        guard let one = new.first else { return }
        let post = try store.keep(Post(one)), start = Date()
        await new.look(saved: [post])
        let took = Date().timeIntervalSince(start)
        MacChecks.check("Once it's cleaned, the next one comes in", new.first?.screenshot == "largo-nueva" && opened("largo-nueva") == 1, new.first?.screenshot ?? "nothing")
        MacChecks.check("… after a moment to see the clean one", took > 0.6, String(format: "%.1f s", took))
        new.hide()
        MacChecks.check("Hidden, the one after it takes its place", new.first?.screenshot == "corto", new.first?.screenshot ?? "nothing")
        NewScreenshots.hide(["corto"])
        await new.look(saved: [post])
        MacChecks.check("After the last one, nothing waits", new.first == nil)
        // Opened again: only what's newer counts.
        let later = NewScreenshots()
        await later.look(saved: [post])
        MacChecks.check("The old ones don't come back", later.first == nil && opened("largo-nueva") == 1 && opened("largo") == 0)
        SandboxWorld.captured("foto")
        await later.look(saved: [post])
        MacChecks.check("… and a new one waits", later.first?.screenshot == "foto-nueva", later.first?.screenshot ?? "nothing")
        store.delete(post)
        try store.save()
    }

    private static func onTheWall() throws {
        // The first reading of a new program can take minutes on a Mac.
        if let image = CGImage.decode(SandboxWorld.capture("corto").file()) { _ = try ScreenshotReader.read(image) }
        let store = try MacChecks.start("six", ["SANDBOX_ACCESS": "all"])
        let new = SandboxWorld.capture("timeline")
        SandboxLibrary.change { $0.photos.insert(.init(id: "nueva", capture: new, date: .now), at: 0) }
        guard let app = MacChecks.app else { return }
        OpenPost.prepareMac()
        // Without a real screen, a Mac says the app is in the background.
        let window = OpenPost.phone(WallView().environment(\.scenePhase, .active).modelContainer(app))
        // The first post of that wall is the only one with this picture. When another
        // comes in, it goes to the second place.
        func isFirst() -> Bool { violet(window, CGRect(x: 4, y: 15, width: 45, height: 55)) }
        wait(0.6)
        let before = isFirst(), end = Date().addingTimeInterval(90)
        while Date() < end, isFirst() { wait(0.3) }
        wait(0.6)
        let after = violet(window, CGRect(x: 51, y: 15, width: 45, height: 55))
        MacChecks.check("The last screenshot goes in the first place of the wall", before && !isFirst() && after && SandboxWorld.report.postCount == 6, "\(before), \(isFirst()), \(after), \(SandboxWorld.report.opened)")
        save(OpenPost.picture(of: window), "muro-esperando")
        window.isHidden = true
        try MacChecks.empty(store)
    }

    private static func forget() { for key in ["hiddenScreenshots", "screenshotsSeen"] { UserDefaults.standard.removeObject(forKey: key) } }

    // MARK: - Pictures

    private static func wait(_ seconds: Double) {
        let end = Date().addingTimeInterval(seconds)
        while Date() < end {
            RunLoop.main.run(until: Date().addingTimeInterval(0.04))
            CATransaction.flush()
        }
    }

    private static func violet(_ window: UIWindow, _ place: CGRect) -> Bool { (OpenPost.picture(of: window).map { Posters.Pixels($0).violet(in: place) } ?? 0) > 0.003 }

    private static func written(_ image: CGImage?) -> Int { image.map { Posters.Pixels($0).darkDots() } ?? 0 }

    private static func save(_ image: CGImage?, _ name: String) {
        guard let folder = ProcessInfo.processInfo.environment["PICTURES"] else { return }
        do {
            try image?.encoded(as: .png)?.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
        } catch {
            print("The picture «\(name)» can't be saved: \(error)")
        }
    }
}
