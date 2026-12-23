import Foundation
import SwiftData

extension Inbox.Item {
    init(_ reading: Reading) {
        self.init(text: reading.text, name: reading.name, handle: reading.handle, avatar: reading.avatar?.encoded(as: .png), photo: reading.photo?.encoded(as: .jpeg), date: .now)
    }
}

extension Post {
    convenience init(_ item: Inbox.Item) {
        self.init(Reading(text: item.text, name: item.name, handle: item.handle), date: item.date)
        avatar = item.avatar
        photo = item.photo
    }
}

extension ModelContext {
    /// Saves a post, unless the same words by the same author are already
    /// there: then that one, with what was fixed or chosen in it, comes first.
    func keep(_ post: Post) -> Post {
        let (text, handle) = (post.text, post.handle)
        do {
            if let known = try fetch(FetchDescriptor<Post>(predicate: #Predicate { $0.text == text && $0.handle == handle })).first {
                known.createdAt = max(known.createdAt, post.createdAt)
                return known
            }
        } catch {
            print("ModelContext: looking for a repeated post failed, saving it anyway: \(error)")
        }
        insert(post)
        return post
    }
}
