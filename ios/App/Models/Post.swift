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
    private var styleName: String
    /// Nil follows the iPhone's light or dark mode.
    var dark: Bool?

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
    }

    var style: PostStyle {
        get { PostStyle(rawValue: styleName) ?? .classic }
        set { styleName = newValue.rawValue }
    }

    var content: PostContent {
        PostContent(text: text, name: name, handle: handle, avatar: Pictures.image(avatar), photo: Pictures.image(photo))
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
