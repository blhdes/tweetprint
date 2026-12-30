import Foundation
import SwiftData

extension Inbox.Item {
    init(_ capture: Capture) {
        let reading = capture.reading
        self.init(text: reading.text, name: reading.name, handle: reading.handle, badge: reading.badge, avatar: reading.avatar?.encoded(as: .png), photo: reading.photo?.encoded(as: .jpeg), original: capture.original, date: .now, isInstagram: reading.isInstagram, opening: reading.opening)
    }
}

extension Post {
    convenience init(_ item: Inbox.Item) {
        self.init(Reading(text: item.text, name: item.name, handle: item.handle, badge: item.badge, isInstagram: item.isInstagram ?? false, opening: item.opening ?? ""), date: item.date, original: item.original)
        avatar = item.avatar
        photo = item.photo
    }
}

extension Post {
    convenience init(_ capture: Capture) {
        self.init(capture.reading, screenshot: capture.screenshot, original: capture.original)
    }
}

extension ModelContext {
    /// Saves a post, unless it's already there: then that one, with what was
    /// fixed or chosen in it, comes first. If only half of it was there, it's completed.
    /// When this returns, it's on the disk.
    func keep(_ post: Post) throws -> Post {
        let known = known(post), half = known == nil ? otherHalf(of: post) : nil
        half?.complete(with: post)
        let kept = known ?? half ?? post
        if kept === post {
            insert(post)
        } else {
            kept.createdAt = max(kept.createdAt, post.createdAt)
            kept.original = kept.original ?? post.original
            kept.photo = kept.photo ?? post.photo
            kept.takeBadge(from: post)
        }
        try save()
        return kept
    }

    /// The last one that was added, if there are more.
    private func otherHalf(of post: Post) -> Post? {
        guard post.isInstagram else { return nil }
        do {
            return try fetch(FetchDescriptor<Post>(predicate: #Predicate { $0.isInstagram }, sortBy: [SortDescriptor(\.createdAt, order: .reverse)])).first(where: post.isOtherHalf)
        } catch {
            print("ModelContext: looking for the other half of a post failed, saving it on its own: \(error)")
            return nil
        }
    }

    private func known(_ post: Post) -> Post? {
        let (readAs, text, handle) = (post.readAs, post.text, post.handle)
        do {
            return try fetch(FetchDescriptor<Post>(predicate: #Predicate { $0.readAs == readAs || ($0.text == text && $0.handle == handle) }))
                .first { $0.hasSamePhoto(as: post) }
        } catch {
            print("ModelContext: looking for a repeated post failed, saving it anyway: \(error)")
            return nil
        }
    }
}
