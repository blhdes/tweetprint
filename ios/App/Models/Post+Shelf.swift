import CoreGraphics
import Foundation

extension Shelf {
    /// The newest hundred. The ones with a photo stay out: in a widget it
    /// wouldn't fit, and tweets are never shown cut.
    static func fill(with posts: [Post]) {
        put(posts.lazy.filter { $0.photo == nil && !$0.text.isEmpty }.prefix(100).map { post in
            Tweet(text: post.visibleText, name: post.name, handle: post.handle, badge: post.badge, avatar: Pictures.image(post.avatar)?.small?.encoded(as: .png), style: post.style.rawValue, dark: post.dark, date: post.createdAt, isInstagram: post.isInstagram ? true : nil)
        })
    }
}

private extension CGImage {
    /// The size of a profile picture in a widget.
    var small: CGImage? {
        let side = 96
        let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.interpolationQuality = .high
        context?.draw(self, in: CGRect(x: 0, y: 0, width: side, height: side))
        return context?.makeImage()
    }
}
