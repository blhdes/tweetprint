import Foundation
import SwiftData

extension Inbox.Item {
    init(_ capture: Capture) {
        let reading = capture.reading
        self.init(text: reading.text, name: reading.name, handle: reading.handle, badge: reading.badge, avatar: reading.avatar?.encoded(as: .png), photo: reading.photo?.encoded(as: .jpeg), original: capture.original, date: .now)
    }
}

extension Post {
    convenience init(_ item: Inbox.Item) {
        self.init(Reading(text: item.text, name: item.name, handle: item.handle, badge: item.badge), date: item.date, original: item.original)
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
    /// fixed or chosen in it, comes first. When this returns, it's on the disk.
    func keep(_ post: Post) throws -> Post {
        let kept = known(post) ?? post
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
