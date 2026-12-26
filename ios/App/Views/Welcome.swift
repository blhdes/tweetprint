import SwiftUI

/// The first time there is nothing saved: the instructions, already turned
/// into an image, so the app shows what it does by doing it.
struct Welcome: View {
    /// The first screenshot is on its way, and why it's slow is told where the
    /// button is.
    let reading: Bool
    let findTweets: () -> Void

    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look

    static func content(avatar: CGImage?) -> PostContent {
        PostContent(
            text: String(localized: "Take a screenshot of a post you like.\n\nAdd it with + and it will look like this."),
            name: String(localized: "An example"), handle: String(localized: "example"), avatar: avatar)
    }

    var body: some View {
        let dark = scheme == .dark
        FramelessPage(dark: dark) { width in
            PostImage(canvas: PostCanvas(
                content: Self.content(avatar: UIImage(named: dark ? "WelcomeDark" : "WelcomeLight")?.cgImage),
                style: .classic, dark: dark, look: look), width: width)
        }
        .overlay(alignment: .bottom) {
            if !reading {
                Button(action: findTweets) {
                    Text("Find posts in my screenshots").fontWeight(.semibold).multilineTextAlignment(.center).frame(minHeight: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .dynamicTypeSize(...DynamicTypeSize.overImage)
                .padding(.horizontal, 24)
                .padding(.bottom, 84)
            }
        }
    }
}
