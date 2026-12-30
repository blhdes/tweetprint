import CoreGraphics
import Foundation

/// What an image is made of: the words, the photo, who wrote it.
struct PostContent {
    var text = ""
    var name = ""
    var handle = ""
    var badge: Badge?
    var avatar: CGImage?
    var photo: CGImage?
    /// From Instagram: see `PhotoFirst`.
    var isInstagram = false

    /// The user as it's written where the post comes from.
    var user: String { Self.user(handle, isInstagram: isInstagram) }
    static func user(_ handle: String, isInstagram: Bool) -> String { isInstagram ? handle : "@" + handle }
}

extension PostContent {
    init(_ reading: Reading) {
        self.init(text: reading.text, name: reading.name, handle: reading.handle, badge: reading.badge, avatar: reading.avatar, photo: reading.photo, isInstagram: reading.isInstagram)
    }
}

/// The three approved styles. Sizes are in u = 1% of the page width, copied
/// from the templates of the console version (templates/*.typ).
enum PostStyle: String, CaseIterable, Identifiable {
    case classic, poster, mono
    var id: Self { self }

    func face(_ font: FontChoice) -> Typeface {
        switch self {
        case .classic: Typeface(choice: font.or(.sanFrancisco), leading: 0.5)
        case .poster: Typeface(choice: font.or(.inter), weight: .semibold, tracking: -0.025, leading: 0.4)
        case .mono: Typeface(leading: 0.62)
        }
    }
    func signatureFace(_ font: FontChoice) -> Typeface {
        self == .poster ? Typeface(choice: font.or(.inter), weight: .medium) : face(font)
    }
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
