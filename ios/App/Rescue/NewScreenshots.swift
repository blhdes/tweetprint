import Foundation
import Photos

/// The new screenshots with a post in them that isn't on the wall. They wait there to be
/// cleaned with a tap, one at a time and the last one first. It never asks for access: it
/// only looks if all the photos were already allowed, and never in iCloud.
@Observable final class NewScreenshots {
    /// Already read: the one on the wall, and the one after it, so that nobody waits for it.
    private var ready: [Capture] = []
    /// Nil if there's nothing to clean.
    var first: Capture? { ready.first }
    /// The last one in Photos. When it changes, it's time to look again.
    private(set) var newest: String?
    /// The one being read. It stays until the end: if the app has to look again meanwhile,
    /// it isn't read twice.
    private var work: (id: String, task: Task<Answer, Never>)?
    private var watch: Watch?

    /// Each time the app comes to the front, and each time the wall or Photos change.
    func look(saved posts: [Post]) async {
        guard Screenshots.canSeeAll else { return ready = [] }
        keepWatch()
        // The clean image is seen in its place for a moment, before the next one comes in.
        if let first, posts.first?.screenshot == first.screenshot {
            try? await Task.sleep(for: .seconds(0.7))
            if Task.isCancelled { return }
        }
        let all = Screenshots.all(after: Self.start(posts), upTo: 50)
        let (hidden, withoutTweet, saved) = (Set(Self.hidden), Screenshots.withoutTweet(), Set(posts.compactMap(\.screenshot)))
        var found: [Capture] = [], isSure = true
        for asset in all where found.count < 2 {
            let id = asset.localIdentifier
            if hidden.contains(id) || withoutTweet.contains(id) || saved.contains(id) { continue }
            let answer = await read(asset)
            // Something changed meanwhile, and it's being looked at again.
            if Task.isCancelled { return }
            switch answer {
            case .nothing: break
            case .failed: isSure = false
            // Added by hand before: nobody knew which screenshot it was.
            case .post(let capture) where Self.isSaved(capture, posts): Self.hide([id])
            case .post(let capture):
                found.append(capture)
                if found.count == 1, first?.id != capture.id { ready = [capture] + ready.filter { $0.id != capture.id } }
            }
        }
        (ready, work) = (found, nil)
        // All of them are done with: from now on, only the ones after these.
        if found.isEmpty, isSure, let last = all.first?.creationDate { Self.seen = last }
    }

    /// The person doesn't want this one. The next one takes its place.
    func hide() {
        guard let first else { return }
        if let id = first.screenshot { Self.hide([id]) }
        ready.removeFirst()
    }

    // MARK: Which ones are new

    private static let seenKey = "screenshotsSeen"
    private static var seen: Date? {
        get { UserDefaults.standard.object(forKey: seenKey) as? Date }
        set { UserDefaults.standard.set(newValue, forKey: seenKey) }
    }

    /// The first time, the last one and what was captured after the last post was added.
    /// The older ones are for the search in Settings.
    private static func start(_ posts: [Post]) -> Date {
        if let seen { return seen }
        let last = Screenshots.last()?.creationDate?.addingTimeInterval(-1) ?? .now
        let start = min(last, posts.first?.createdAt ?? .distantFuture)
        seen = start
        return start
    }

    // MARK: Photos

    /// iOS saves a screenshot when its thumbnail goes away, which can be after the person
    /// is back in the app. Without this, that one wasn't seen until the next time.
    private func keepWatch() {
        guard watch == nil else { return }
        newest = Screenshots.last()?.localIdentifier
        let watch = Watch { [weak self] in
            let last = Screenshots.last()?.localIdentifier
            Task { @MainActor [weak self] in if let self, self.newest != last { self.newest = last } }
        }
        PHPhotoLibrary.shared().register(watch)
        self.watch = watch
    }

    nonisolated private final class Watch: NSObject, PHPhotoLibraryChangeObserver {
        private let changed: @Sendable () -> Void
        init(changed: @escaping @Sendable () -> Void) { self.changed = changed }
        func photoLibraryDidChange(_ change: PHChange) { changed() }
    }

    // MARK: Reading

    private enum Answer { case post(Capture), nothing, failed }

    /// Only once, even if it's asked for again meanwhile.
    private func read(_ asset: PHAsset) async -> Answer {
        let id = asset.localIdentifier
        if let known = ready.first(where: { $0.screenshot == id }) { return .post(known) }
        if let work, work.id == id { return await work.task.value }
        let task = Task { await Self.read(asset) }
        work = (id, task)
        let answer = await task.value
        if case .failed = answer, work?.id == id { work = nil }
        return answer
    }

    private static func read(_ asset: PHAsset) async -> Answer {
        guard case .image(let image) = await Screenshots.open(asset, fromCloud: false) else { return .failed }
        do {
            let reading = try await ScreenshotReader.away { try ScreenshotReader.mayHoldPost(image) ? ScreenshotReader.read(image) : nil }
            guard let reading, reading.isPost else {
                Screenshots.remember(withoutTweet: Screenshots.withoutTweet().union([asset.localIdentifier]))
                return .nothing
            }
            return .post(Capture(image: image, reading: reading, screenshot: asset.localIdentifier))
        } catch {
            // Nobody asked for it, so nothing is said. It's tried again the next time.
            print("NewScreenshots: reading \(asset.localIdentifier) failed: \(error)")
            return .failed
        }
    }

    private static func isSaved(_ capture: Capture, _ posts: [Post]) -> Bool {
        let (text, handle) = (capture.reading.text, capture.reading.handle), key = Post.key(handle: handle, text: text)
        // Making a post of it takes a moment: only if there's one that says the same.
        let alike = posts.filter { $0.readAs == key || ($0.text == text && $0.handle == handle) }
        return !alike.isEmpty && alike.contains(where: Post(capture).isSame)
    }

    // MARK: The ones that don't come back

    private static let key = "hiddenScreenshots"
    private static var hidden: [String] { UserDefaults.standard.stringArray(forKey: key) ?? [] }

    /// Deleted from the wall, or left out by the person. Only the last ones matter.
    static func hide(_ ids: [String]) {
        guard !ids.isEmpty else { return }
        UserDefaults.standard.set(Array((ids + hidden.filter { !ids.contains($0) }).prefix(200)), forKey: key)
    }
}

extension Post {
    /// The same post, captured again or as it was before being corrected.
    func isSame(as other: Post) -> Bool {
        (readAs == other.readAs || (text == other.text && handle == other.handle)) && hasSamePhoto(as: other)
    }
}
