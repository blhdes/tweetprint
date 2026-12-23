import CoreGraphics
import Foundation

/// What an image is made of: the words, the photo, who wrote it.
struct PostContent {
    var text = ""
    var name = ""
    var handle = ""
    var avatar: CGImage?
    var photo: CGImage?
}

extension PostContent {
    init(_ reading: Reading) {
        self.init(text: reading.text, name: reading.name, handle: reading.handle, avatar: reading.avatar, photo: reading.photo)
    }
}

/// The three approved styles. Sizes are in u = 1% of the page width, copied
/// from the templates of the console version (templates/*.typ).
enum PostStyle: String, CaseIterable, Identifiable {
    case classic, poster, mono
    var id: Self { self }

    var face: Typeface {
        switch self {
        case .classic: Typeface(leading: 0.5)
        case .poster: Typeface(fontName: "Inter-SemiBold", tracking: -0.025, leading: 0.4)
        case .mono: Typeface(fontName: "JetBrainsMono-Regular", leading: 0.62)
        }
    }
    var signatureFace: Typeface { self == .poster ? Typeface(fontName: "Inter-Medium") : face }
    var maxSize: CGFloat { switch self { case .classic: 6.4; case .poster: 12; case .mono: 6 } }
    var margin: CGFloat { self == .classic ? 10 : 9 }
    var signatureSize: CGFloat { self == .poster ? 2.8 : 2.6 }
    var photoGap: CGFloat { self == .classic ? 5 : 6 }
    var photoRadius: CGFloat { self == .classic ? 2 : 0 }
}

enum PageFormat: String, CaseIterable, Identifiable {
    case portrait, square, story, print
    var id: Self { self }

    /// Pixels, or points for the printed page (A4).
    var size: CGSize {
        switch self {
        case .portrait: CGSize(width: 1080, height: 1350)
        case .square: CGSize(width: 1080, height: 1080)
        case .story: CGSize(width: 1080, height: 1920)
        case .print: CGSize(width: 595.28, height: 841.89)
        }
    }
    var ratio: CGFloat { size.height / size.width }
}
