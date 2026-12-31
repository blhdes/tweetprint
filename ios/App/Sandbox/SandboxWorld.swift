#if APP_SANDBOX
import Photos   // Only for Apple's plain lists of values. They touch nothing.
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// The invented data: recipes to start from, and what the robot can read of how
/// everything ended up. The wall is read from the disk, as it was really saved.
///
/// The app's own orders, besides the ones in `SandboxStart`:
/// - `SANDBOX_ACCESS`: `all`, `some` or `none`, as if iOS had already asked.
/// - `SANDBOX_LAST`: a picture's name, to be the last screenshot.
/// - `SANDBOX_READER`: `8x2`, the next two pictures take eight seconds more to be read.
/// - `SANDBOX_ERRAND`: opened with «Clean the last screenshot».
/// - `SANDBOX_SHARE`: a picture's name, to open the share menu's screen with it.
/// - `SANDBOX_SPLIT`: `light` or `dark`, over the app, a screenshot half cleaned (`SandboxSplitScreen`).
/// - `SANDBOX_HOME`: over the app, a Home Screen with its widgets (`SandboxHomeScreen`).
@MainActor
enum SandboxWorld {
    struct Report: Encodable {
        struct Row: Encodable {
            var text, name, handle, style: String
            var hasPhoto, hasOriginal: Bool
            var dark: Bool?
            /// The only part that's shown, if one was chosen.
            var phrase: String?
            /// The one that's shown, if its account is verified.
            var badge: String?
            var isInstagram: Bool
        }

        var recipe = ""
        /// The wall, newest first: how many, and the first ones.
        var postCount = 0
        var posts: [Row] = []
        /// What the widget could show, and what waits to come in from the share menu.
        var shelf: [String] = []
        var inbox = 0

        // Photos.
        var photoCount = 0
        var access = ""
        var deleted: [String] = [], downloaded: [String] = []
        var opened: [String: Int] = [:]

        // What was asked of the iPhone.
        var copied = ""
        var staysAwake = false, timesAwake = 0
        var settingsAsked = 0
    }

    private(set) static var report = Report() { didSet { SandboxScreen.show(report) } }

    /// Another door to the same file as the app's.
    private static var wall: ModelContainer?

    static func note(_ change: (inout Report) -> Void) { change(&report) }

    // MARK: - Starting

    static func start(from recipe: String?, isSlow: Bool, orders: [String: String]) {
        do {
            try FileManager.default.createDirectory(at: .applicationSupportDirectory.appending(path: "shared"), withIntermediateDirectories: true)
            let saved = try recipe.map(Saved.init(recipe:)) ?? Saved.last()
            if recipe == "store" {
                // The last screenshot isn't on the wall yet.
                try SandboxStore.fillWall(in: door().mainContext, but: orders["SANDBOX_LAST"], from: day)
            } else if recipe == "before" {
                try fillWallBefore()
            } else if recipe != nil {
                try fillWall(saved.recipe)
            }
            fillLibrary(saved, access: orders["SANDBOX_ACCESS"], last: orders["SANDBOX_LAST"])
            report.recipe = recipe ?? "last time"
        } catch {
            fatalError("[sandbox] the invented data can't be made: \(error)")
        }
        // Everyone who saves says so: the app's own, and this one. What was shared
        // leaves the inbox right after it's saved, so it's looked at again then.
        NotificationCenter.default.addObserver(forName: ModelContext.didSave, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { refresh() }
            DispatchQueue.main.async { refresh() }
        }
        NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { refresh() }
        }
        if isSlow { VNImageRequestHandler.slowDown(by: 0.4, times: .max) }
        if let wait = orders["SANDBOX_READER"] { slowDown(wait) }
        if orders["SANDBOX_ERRAND"] != nil { Errand.shared.cleanLast = true }
        if let id = orders["SANDBOX_SHARE"] { openShareScreen(with: id) }
        if let split = orders["SANDBOX_SPLIT"] { SandboxScreen.cover { _ in UIHostingController(rootView: SandboxSplitScreen(dark: split == "dark")) } }
        if orders["SANDBOX_HOME"] != nil { SandboxScreen.cover { _ in UIHostingController(rootView: SandboxHomeScreen()) } }
        refresh()
    }

    private static func slowDown(_ order: String) {
        let parts = order.split(separator: "x")
        guard parts.count == 2, let seconds = Double(parts[0]), let times = Int(parts[1]) else { fatalError("[sandbox] don't understand «\(order)»") }
        VNImageRequestHandler.slowDown(by: seconds, times: times)
    }

    /// `SANDBOX_AWAY`: what someone did outside the app meanwhile.
    static func meanwhile(_ order: String) {
        let parts = order.split(separator: ":", maxSplits: 1).map(String.init)
        switch parts[0] {
        case "clean": Errand.shared.cleanLast = true
        case "dark": SandboxScreen.turn(dark: true)
        case "light": SandboxScreen.turn(dark: false)
        case "share":
            // The share menu was closed before it was read: only the screenshot is there.
            do { _ = try Inbox.add(capture(parts[1]).file()) } catch { fatalError("[sandbox] \(error)") }
        case "captured":
            // iOS saves them when their thumbnail goes away: here, with the app back on screen.
            let ids = parts[1].split(separator: ",").map(String.init)
            Task {
                for id in ids {
                    try? await Task.sleep(for: .seconds(1.5))
                    captured(id)
                }
            }
        default: fatalError("[sandbox] don't understand «\(order)»")
        }
        refresh()
    }

    /// A screenshot more in Photos: the last one, until the next.
    static func captured(_ id: String) {
        let picture = capture(id)
        SandboxLibrary.change { state in
            let last = state.photos.map(\.date).max() ?? day
            state.photos.insert(.init(id: "\(id)-nueva", capture: picture, date: last.addingTimeInterval(60)), at: 0)
        }
        PHPhotoLibrary.tell()
    }

    // MARK: - Recipes

    /// Kept, so that closing the app and opening it again finds the same Photos.
    private struct Saved: Codable {
        var recipe: String
        var access: Int?
        var last: String?
        var deleted: [String] = [], downloaded: [String] = []

        private static let file = URL.applicationSupportDirectory.appending(path: "sandbox-world.json")
        init(recipe: String) throws { self.recipe = recipe }
        static func last() throws -> Saved {
            FileManager.default.fileExists(atPath: file.path) ? try JSONDecoder().decode(Saved.self, from: Data(contentsOf: file)) : try Saved(recipe: "normal")
        }
        func write() {
            do { try JSONEncoder().encode(self).write(to: Self.file, options: .atomic) } catch { print("[sandbox] what was done to Photos can't be saved: \(error)") }
        }
    }

    private static var saved: Saved?

    /// A fixed day, so that nothing depends on today.
    nonisolated private static let day = Date(timeIntervalSinceReferenceDate: 818_000_000)

    static func capture(_ id: String) -> SandboxCapture {
        if id == "paisaje" { return SandboxCapture(kind: .camera) }
        if let role = SandboxStorePost.Role(rawValue: id) { return SandboxStore.capture(role) }
        guard let found = (SandboxCapture.named + SandboxCapture.extra + SandboxCapture.others + SandboxCapture.instagram).first(where: { $0.id == id }) else { fatalError("[sandbox] there's no picture called «\(id)»") }
        return found.capture
    }

    /// The posts that are already on the wall, newest first.
    static func captures(of recipe: String) -> [SandboxCapture] {
        let some = ["colores", "foto", "corto", "horas", "solofoto-a", "verificada", "oscuro", "largo"].map(capture)
        return switch recipe {
        case "normal", "many", "nothing", "store", "storeFirst", "instagram": []
        // One with all its words, one with only its photo, one with several lines, and one of X.
        case "photos": ["ig-corta", "ig-faro", "ig-noche-pie", "foto"].map(capture)
        case "six": Array(some.prefix(6))
        case "wall", "before": some
        case "full": (0..<300).map(SandboxCapture.filler)
        default: fatalError("[sandbox] there's no recipe called «\(recipe)»")
        }
    }

    private static func library(_ recipe: String, last: String?) -> [SandboxLibrary.Photo] {
        var all: [(id: String, capture: SandboxCapture, isInCloud: Bool)] = []
        switch recipe {
        case "nothing": break
        case "store", "storeFirst": all = SandboxStore.library.map { ($0.id, $0.capture, false) }
        // The ones of Instagram, one of X, and what isn't a post.
        case "instagram", "photos": all = (SandboxCapture.instagram + [("corto", capture("corto"))] + SandboxCapture.others).map { ($0.id, $0.capture, false) }
        case "many":
            // One post in five, and the rest nothing to do with it.
            for i in 0..<160 {
                let other = SandboxCapture.others[i % SandboxCapture.others.count]
                all.append(i % 5 == 0 ? ("post-\(i)", .filler(i / 5), false) : ("\(other.id)-\(i)", other.capture, false))
            }
        default:
            all = (SandboxCapture.named + SandboxCapture.others).map { ($0.id, $0.capture, false) }
            // The same post captured twice, and two that are only in iCloud.
            all.append(("corto-otra-vez", capture("corto"), false))
            all += [("nube-1", .filler(21), true), ("nube-2", .filler(42), true)]
        }
        if let last, let one = SandboxCapture.extra.first(where: { $0.id == last }) { all.append((last, one.capture, false)) }
        if let place = all.firstIndex(where: { $0.id == last }) { all.insert(all.remove(at: place), at: 0) }
        var photos = all.enumerated().map { i, one in
            SandboxLibrary.Photo(id: one.id, capture: one.capture, date: day.addingTimeInterval(-3600 * Double(i)), isInCloud: one.isInCloud)
        }
        // Newer than all of them, and not a screenshot.
        photos.insert(SandboxLibrary.Photo(id: "paisaje", capture: capture("paisaje"), date: day.addingTimeInterval(3600), isScreenshot: false), at: 0)
        return photos
    }

    private static func fillWall(_ recipe: String) throws {
        let posts = captures(of: recipe)
        guard !posts.isEmpty else { return }
        let store = try door().mainContext
        for (i, capture) in posts.enumerated() {
            store.insert(Post(capture.reading, date: day.addingTimeInterval(-86_400 - 3600 * Double(i))))
        }
        try store.save()
    }

    /// A wall as Postprint 1.0 left it on the disk. Opening it is what updating the app does.
    private static func fillWallBefore() throws {
        let place = ModelConfiguration(), store = try ModelContainer(for: Schema(versionedSchema: PostsV1.self), configurations: place)
        for (i, capture) in captures(of: "before").enumerated() {
            let reading = capture.reading
            let post = PostsV1.Post(text: reading.text, name: reading.name, handle: reading.handle, createdAt: day.addingTimeInterval(-86_400 - 3600 * Double(i)), styleName: i == 1 ? PostStyle.poster.rawValue : PostStyle.classic.rawValue)
            (post.avatar, post.photo) = (reading.avatar?.encoded(as: .png), reading.photo?.encoded(as: .jpeg))
            store.mainContext.insert(post)
        }
        try store.mainContext.save()
    }

    private static func fillLibrary(_ saved: Saved, access: String?, last: String?) {
        var saved = saved
        if let last { saved.last = last }
        switch access {
        case "all": saved.access = PHAuthorizationStatus.authorized.rawValue
        case "some": saved.access = PHAuthorizationStatus.limited.rawValue
        case "none": saved.access = PHAuthorizationStatus.denied.rawValue
        case nil: break
        default: fatalError("[sandbox] don't understand the access «\(access!)»")
        }
        self.saved = saved
        saved.write()
        let photos = library(saved.recipe, last: saved.last).filter { !saved.deleted.contains($0.id) }.map { photo in
            var photo = photo
            if saved.downloaded.contains(photo.id) { photo.isInCloud = false }
            return photo
        }
        let status = saved.access.flatMap(PHAuthorizationStatus.init) ?? .notDetermined, deleted = saved.deleted
        SandboxLibrary.change { $0 = .init(photos: photos, access: status, deleted: deleted) }
    }

    // MARK: - How everything is

    private static func door() throws -> ModelContainer {
        if let wall { return wall }
        let made = try Posts.open()
        wall = made
        return made
    }

    static func refresh() {
        var new = report
        do {
            // A new one each time: it only knows what's on the disk.
            let store = ModelContext(try door())
            new.postCount = try store.fetchCount(FetchDescriptor<Post>())
            var first = FetchDescriptor<Post>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
            first.fetchLimit = 30
            new.posts = try store.fetch(first).map { post in
                .init(text: post.text, name: post.name, handle: post.handle, style: post.style.rawValue, hasPhoto: post.photo != nil, hasOriginal: post.original != nil, dark: post.dark, phrase: post.phrase, badge: post.badge?.rawValue, isInstagram: post.isInstagram)
            }
        } catch {
            print("[sandbox] the wall can't be read: \(error)")
        }
        new.shelf = Shelf.tweets().map { "\($0.handle): \($0.text)" }
        new.inbox = Inbox.arrivals().count

        let library = SandboxLibrary.read { $0 }
        new.photoCount = library.photos.count
        new.access = switch library.access {
        case .authorized: "all"
        case .limited: "some"
        case .denied, .restricted: "none"
        default: "not asked"
        }
        (new.deleted, new.downloaded, new.opened) = (library.deleted, library.downloaded, library.opened)
        report = new

        guard var saved else { return }
        let access = library.access == .notDetermined ? nil : library.access.rawValue
        guard saved.access != access || saved.deleted != library.deleted || !Set(library.downloaded).isSubset(of: saved.downloaded) else { return }
        (saved.access, saved.deleted) = (access, library.deleted)
        saved.downloaded = Array(Set(saved.downloaded + library.downloaded)).sorted()
        self.saved = saved
        saved.write()
    }

    // MARK: - The share menu's screen

    /// The real code of the share menu (`Extensions/Share`), in a window of its own.
    /// In real life iOS opens it over another app, so the app isn't there to
    /// take the screenshot: here it has already looked when this one opens.
    private static func openShareScreen(with id: String) {
        let data = capture(id).file(), type = id == "paisaje" ? UTType.jpeg : .png
        let provider = NSItemProvider()
        provider.registerDataRepresentation(forTypeIdentifier: type.identifier, visibility: .all) { done in
            done(data, nil)
            return nil
        }
        SandboxScreen.cover { close in UIHostingController(rootView: SharedScreenshot(provider: provider, done: close)) }
    }
}
#endif
