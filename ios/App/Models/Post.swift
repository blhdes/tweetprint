import CoreGraphics
import Foundation
import SwiftData
import UniformTypeIdentifiers

/// A saved post. It lives only on this iPhone.
@Model final class Post {
    var text: String
    var name: String
    var handle: String
    @Attribute(.externalStorage) var avatar: Data?
    @Attribute(.externalStorage) var photo: Data?
    var createdAt: Date
    /// The screenshot it came from, when the app found it by itself.
    var screenshot: String?
    /// The screenshot itself, small, to make the video even if it's deleted from Photos.
    @Attribute(.externalStorage) var original: Data?
    /// The only part of a long post that's shown, if the person chose one. The
    /// rest is still in `text`.
    var phrase: String?
    private var styleName: String
    /// Nil follows the iPhone's light or dark mode.
    var dark: Bool?
    private var badgeName: String?
    /// Whose badge it is, as it was read. With another name or user it isn't shown:
    /// it can't end up on somebody who doesn't have it.
    private var badgeOwner: String?
    /// The author and the words as they were read, before fixing anything, to
    /// know the post if it's captured again.
    private(set) var readAs: String = ""

    init(_ reading: Reading, date: Date = .now, screenshot: String? = nil, original: Data? = nil) {
        text = reading.text
        name = reading.name
        handle = reading.handle
        avatar = reading.avatar?.encoded(as: .png)
        photo = reading.photo?.encoded(as: .jpeg)
        createdAt = date
        self.screenshot = screenshot
        self.original = original
        styleName = PostStyle.classic.rawValue
        readAs = Self.key(handle: reading.handle, text: reading.text)
        if let badge = reading.badge { (badgeName, badgeOwner) = (badge.rawValue, author) }
    }

    private var author: String { name + "\n" + handle }
    /// Nil too if the name or the user aren't the ones in the screenshot.
    var badge: Badge? { badgeOwner == author ? badgeName.flatMap(Badge.init) : nil }

    /// Saved before badges were read, and captured again.
    func takeBadge(from other: Post) {
        guard badgeName == nil, other.badgeOwner == author else { return }
        (badgeName, badgeOwner) = (other.badgeName, other.badgeOwner)
    }

    static func key(handle: String, text: String) -> String { handle.lowercased() + "\n" + text }

    /// Two posts can say the same, or nothing, with different photos.
    func hasSamePhoto(as other: Post) -> Bool {
        guard let photo, let theirs = other.photo else { return !text.isEmpty || (photo == nil && other.photo == nil) }
        if photo == theirs { return true }
        guard let mine = Pictures.image(photo), let picture = Pictures.image(theirs) else { return false }
        return mine.looksLike(picture)
    }

    var style: PostStyle {
        get { PostStyle(rawValue: styleName) ?? .classic }
        set { styleName = newValue.rawValue }
    }

    /// On the disk, right away. By itself iOS waits about 15 seconds, and what was
    /// just written would be lost if the app closed before then.
    func save() {
        do { try modelContext?.save() } catch { print("Post: saving a change failed: \(error)") }
    }

    /// The words of the image, the wall, the widget and what's shared.
    var visibleText: String { phrase ?? text }

    var content: PostContent {
        PostContent(text: visibleText, name: name, handle: handle, badge: badge, avatar: Pictures.image(avatar), photo: Pictures.image(photo))
    }
}

/// Decoded pictures, so scrolling the wall doesn't open the same file twice.
enum Pictures {
    private static let cache = NSCache<NSData, CGImage>()

    static func image(_ data: Data?) -> CGImage? {
        guard let data else { return nil }
        if let known = cache.object(forKey: data as NSData) { return known }
        guard let image = CGImage.decode(data) else {
            print("Pictures: a saved picture of \(data.count) bytes can't be opened")
            return nil
        }
        cache.setObject(image, forKey: data as NSData)
        return image
    }
}
