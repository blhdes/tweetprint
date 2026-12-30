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
    /// From Instagram: the photo leads, and the user goes without the "@".
    private(set) var isInstagram: Bool = false
    /// The start of the words, when Instagram cut them. With it, the screenshot that has
    /// all of them is known to be of this post.
    private(set) var opening: String?
    /// The author and the words as they were read, before fixing anything, to
    /// know the post if it's captured again.
    private(set) var readAs: String = ""

    init(_ reading: Reading, date: Date = .now, screenshot: String? = nil, original: Data? = nil) {
        text = reading.text
        name = reading.name
        handle = reading.handle
        isInstagram = reading.isInstagram
        opening = reading.opening.isEmpty ? nil : reading.opening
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

    /// One has the photo without words, and the other one its words.
    func isOtherHalf(of other: Post) -> Bool {
        guard isInstagram, other.isInstagram, InstagramPair.user(handle) == InstagramPair.user(other.handle) else { return false }
        let (picture, words) = text.isEmpty ? (self, other) : (other, self)
        guard picture.text.isEmpty, picture.photo != nil, !words.text.isEmpty else { return false }
        // If the photo is still on screen with the words opened, that's enough. With another
        // photo, it's a post on its own.
        return words.photo == nil ? InstagramPair.starts(words.text, with: picture.opening ?? "") : picture.hasSamePhoto(as: words)
    }

    /// Nothing in it that isn't in `other`.
    func isInside(_ other: Post) -> Bool { isSame(as: other) || (text.isEmpty && other.photo != nil && isOtherHalf(of: other)) }

    /// The same post, captured again or as it was before being corrected.
    func isSame(as other: Post) -> Bool {
        (readAs == other.readAs || (text == other.text && handle == other.handle)) && hasSamePhoto(as: other)
    }

    /// Takes what it lacks from its other half. What's there stays: it can be fixed by hand.
    func complete(with other: Post) {
        // A "_" is easily lost, and never invented.
        if readAs.hasPrefix(Self.key(handle: handle, text: "")), other.handle.count > handle.count { handle = other.handle }
        if text.isEmpty { (text, readAs, opening) = (other.text, other.readAs, nil) }
        avatar = avatar ?? other.avatar
        // The video starts from the screenshot with the photo.
        if photo == nil, other.photo != nil { (photo, original) = (other.photo, other.original ?? original) }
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
        PostContent(text: visibleText, name: name, handle: handle, badge: badge, avatar: Pictures.image(avatar), photo: Pictures.image(photo), isInstagram: isInstagram)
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
