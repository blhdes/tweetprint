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

    private var stopping = false
    private var known: Set<String> = []

    var chosen: [Found] { found.filter { !dropped.contains($0.id) } }

    func start(saved posts: [Post]) async {
        guard stage == .asking else { return }
        let access = await Screenshots.askAccess()
        guard access == .authorized || access == .limited else {
            stage = .denied
            return
        }
        limited = access == .limited
        known = Set(posts.map(Self.words))
        let skip = Screenshots.withoutTweet().union(posts.compactMap(\.screenshot))
        await look(at: Screenshots.all().filter { !skip.contains($0.localIdentifier) }, fromCloud: false)
    }

    func lookInCloud() async {
        let rest = inCloud
        inCloud = []
        await look(at: rest, fromCloud: true)
    }

    func stop() { stopping = true }

    func toggle(_ item: Found) {
        if dropped.remove(item.id) == nil { dropped.insert(item.id) }
    }

    func save(in store: ModelContext) {
        savedIDs = chosen.map(\.id)
        for item in chosen { store.insert(item.post) }
        stage = .saved
    }

    // MARK: Looking

    private enum Answer: Sendable { case tweet(Reading, Data?), nothing, inCloud, failed }

    private func look(at assets: [PHAsset], fromCloud: Bool) async {
        stage = .looking
        stopping = false
        (checked, total) = (0, assets.count)
        var nothing: Set<String> = []
        // A few at a time, and in order, so the wall grows from the bottom.
        let step = 4
        for start in stride(from: 0, to: assets.count, by: step) {
            if stopping || Task.isCancelled { break }
            let group = Array(assets[start..<min(start + step, assets.count)])
            let answers = await withTaskGroup(of: (Int, Answer).self) { tasks in
                for (i, asset) in group.enumerated() { tasks.addTask { (i, await Self.look(at: asset, fromCloud: fromCloud)) } }
                return await tasks.reduce(into: [Int: Answer]()) { $0[$1.0] = $1.1 }
            }
            for (i, asset) in group.enumerated() {
                switch answers[i] {
                case .tweet(let reading, let original): add(reading, original, from: asset)
                case .nothing: nothing.insert(asset.localIdentifier)
                case .inCloud: inCloud.append(asset)
                case .failed, nil: break
                }
            }
            checked += group.count
        }
        if !nothing.isEmpty { Screenshots.remember(withoutTweet: nothing.union(Screenshots.withoutTweet())) }
        stage = .choosing
    }

    @concurrent nonisolated private static func look(at asset: PHAsset, fromCloud: Bool) async -> Answer {
        switch await Screenshots.open(asset, fromCloud: fromCloud) {
        case .inCloud: return .inCloud
        case .failed: return .failed
        case .image(let image):
            do {
                guard try ScreenshotReader.mayHoldPost(image) else { return .nothing }
                let reading = try ScreenshotReader.read(image)
                return reading.isPost ? .tweet(reading, Capture.original(image)) : .nothing
            } catch {
                print("Rescue: reading \(asset.localIdentifier) failed: \(error)")
                return .failed
            }
        }
    }

    /// The same tweet is often captured twice: the newest one stays.
    private func add(_ reading: Reading, _ original: Data?, from asset: PHAsset) {
        let post = Post(reading, date: asset.creationDate ?? .now, screenshot: asset.localIdentifier, original: original)
        guard known.insert(Self.words(post)).inserted else { return }
        found.append(Found(id: asset.localIdentifier, post: post))
    }

    private static func words(_ post: Post) -> String { post.handle.lowercased() + "\n" + post.text }
}
