import SwiftUI

/// "The image is the screen": the page and the screen share their color, so
/// the image has no edge. Used by the editor and by the cleaning animation,
/// which must land on the same spot.
struct FramelessPage<Content: View>: View {
    let dark: Bool
    /// Gets the width the image has to take.
    @ViewBuilder let content: (CGFloat) -> Content

    var body: some View {
        GeometryReader { area in
            content(area.size.width).frame(width: area.size.width, height: area.size.height)
        }
        .padding(.vertical, 44)
        .background(dark ? Color.black : .white)
    }
}

/// A post as its screen shows it, without the buttons.
struct PostPage: View {
    let post: Post

    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look

    var body: some View {
        let dark = post.dark ?? (scheme == .dark)
        FramelessPage(dark: dark) { width in
            PostImage(canvas: PostCanvas(content: post.content, style: post.style, dark: dark, look: look), width: width)
        }
        // As one thing when it goes: over the same image, it would turn grey halfway.
        .compositingGroup()
        .preferredColorScheme(post.dark.map { $0 ? .dark : .light })
        .accessibilityHidden(true)
    }
}

extension DynamicTypeSize {
    /// As big as the buttons over the images get. With more, the icons don't fit in
    /// their circles, and some buttons cover others.
    static let overImage = accessibility2
}
