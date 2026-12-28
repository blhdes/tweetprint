import Foundation
import Photos
import SwiftData

/// Goes through the screenshots, newest first, and keeps the tweets it finds.
/// Nothing is saved until the person says so.
@Observable final class Rescue {
    enum Stage { case asking, denied, looking, choosing, saved }

    struct Found: Identifiable {
        /// The screenshot it came from.
        let id: String
        let post: Post
    }

    private(set) var stage = Stage.asking
    private(set) var found: [Found] = []
    /// The ones the person doesn't want.
    private(set) var dropped: Set<String> = []
    private(set) var checked = 0
    private(set) var total = 0
    /// Not on this iPhone: looked at only if the person asks.
    private(set) var inCloud: [PHAsset] = []
    /// The person gave access to some photos, not all.
    private(set) var limited = false
    private(set) var savedIDs: [String] = []
    /// Couldn't be read. The next search tries them again.
    private(set) var unread = 0
    /// Vision is stuck, and only opening the app again helps.
    private(set) var stuck = false

    /// Goes up when a search starts or stops: one that isn't the last has ended.
    private var search = 0
    private var known: [String: [Post]] = [:]
    private var withoutTweet: Set<String> = []

    var chosen: [Found] { found.filter { !dropped.contains($0.id) } }

    func start(saved posts: [Post]) async {
        guard stage == .asking else { return }
        let access = await Screenshots.askAccess()
        guard access == .authorized || access == .limited else {
            stage = .denied
            return
        }
        limited = access == .limited
        // As it was read, and as it is now if it was fixed by hand.
        for post in posts { for key in Set([post.readAs, Post.key(handle: post.handle, text: post.text)]) { known[key, default: []].append(post) } }
        withoutTweet = Screenshots.withoutTweet()
        let skip = withoutTweet.union(posts.compactMap(\.screenshot))
        await look(at: Screenshots.all().filter { !skip.contains($0.localIdentifier) }, fromCloud: false)
    }

    func lookInCloud() async {
        let rest = inCloud
        inCloud = []
        await look(at: rest, fromCloud: true)
    }

    /// Right away, with what was found so far.
    func stop() {
        guard stage == .looking else { return }
        search += 1
        Screenshots.remember(withoutTweet: withoutTweet)
        stage = .choosing
    }

    func toggle(_ item: Found) {
        if dropped.remove(item.id) == nil { dropped.insert(item.id) }
    }

    /// The screenshots can be deleted next, so the posts have to be on the disk.
    func save(in store: ModelContext) throws {
        for item in chosen { store.insert(item.post) }
        try store.save()
        savedIDs = chosen.map(\.id)
        // Tapped out here, it doesn't wait on the wall either.
        NewScreenshots.hide(found.map(\.id).filter(dropped.contains))
        stage = .saved
    }

    // MARK: Looking

    private enum Answer: Sendable { case tweet(Reading, Data?), nothing, inCloud, failed, noAnswer }

    private func look(at assets: [PHAsset], fromCloud: Bool) async {
        stage = .looking
        search += 1
        let mine = search
        (checked, total, unread, stuck) = (0, assets.count, 0, false)
        // A few at a time, and in order, so the wall grows from the bottom.
        let step = 4
        for start in stride(from: 0, to: assets.count, by: step) {
            if Task.isCancelled { break }
            let group = Array(assets[start..<min(start + step, assets.count)])
            let answers = await withTaskGroup(of: (Int, Answer).self) { tasks in
                for (i, asset) in group.enumerated() { tasks.addTask { (i, await Self.look(at: asset, fromCloud: fromCloud)) } }
                return await tasks.reduce(into: [Int: Answer]()) { $0[$1.0] = $1.1 }
            }
            // Stopped meanwhile: the next search looks at these again.
            guard mine == search else { return }
            for (i, asset) in group.enumerated() {
                switch answers[i] {
                case .tweet(let reading, let original): add(reading, original, from: asset)
                case .nothing: withoutTweet.insert(asset.localIdentifier)
                case .inCloud: inCloud.append(asset)
                case .noAnswer: (unread, stuck) = (unread + 1, true)
                case .failed, nil: unread += 1
                }
            }
            checked += group.count
            if stuck { break }
            // Now and then, so a search that iOS closes goes on from here.
            if checked % 100 < step { Screenshots.remember(withoutTweet: withoutTweet) }
        }
        stop()
    }

    @concurrent nonisolated private static func look(at asset: PHAsset, fromCloud: Bool) async -> Answer {
        switch await Screenshots.open(asset, fromCloud: fromCloud) {
        case .inCloud: return .inCloud
        case .failed: return .failed
        case .image(let image):
            do {
                return try await ScreenshotReader.away {
                    guard try ScreenshotReader.mayHoldPost(image) else { return .nothing }
                    let reading = try ScreenshotReader.read(image)
                    return reading.isPost ? .tweet(reading, Capture.original(image)) : .nothing
                }
            } catch is Patience.GaveUp {
                return .noAnswer
            } catch {
                print("Rescue: reading \(asset.localIdentifier) failed: \(error)")
                return .failed
            }
        }
    }

    /// The same tweet is often captured twice: the newest one stays.
    private func add(_ reading: Reading, _ original: Data?, from asset: PHAsset) {
        let post = Post(reading, date: asset.creationDate ?? .now, screenshot: asset.localIdentifier, original: original)
        guard !known[post.readAs, default: []].contains(where: post.hasSamePhoto) else { return }
        known[post.readAs, default: []].append(post)
        found.append(Found(id: asset.localIdentifier, post: post))
    }
}
