import SwiftUI

/// The three styles, small, with the post itself in them. In the share menu, where
/// people look for them. From the design workshop: styles post=dots sheet=styles
struct StylePicker: View {
    /// The margin of the sheet on each side, and the space between two of them.
    private static let margin: CGFloat = 28, gap: CGFloat = 12
    private static let name: CGFloat = 20, under: CGFloat = 6

    @Bindable var post: Post
    let dark: Bool

    @SavedLook private var look
    @Environment(\.dynamicTypeSize) private var textSize

    /// In a screen this wide, with ordinary text.
    static func height(_ width: CGFloat) -> CGFloat {
        guard width > 0 else { return 0 }
        return (image(width - 2 * margin) * PageFormat.portrait.ratio + 2 * under + name).rounded(.up)
    }

    private static func image(_ width: CGFloat) -> CGFloat { max(0, width - 2 * gap) / 3 }

    var body: some View {
        // One under another, the largest text has room for the names.
        let isLarge = textSize.isAccessibilitySize
        let all = isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: Self.gap)) : AnyLayout(HStackLayout(spacing: Self.gap))
        let one = isLarge ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: Self.under))
        all {
            ForEach(PostStyle.allCases) { style in
                let chosen = post.style == style
                Button { post.style = style } label: {
                    one {
                        SmallPost(canvas: PostCanvas(content: post.content, style: style, dark: dark, look: look))
                            .frame(maxWidth: isLarge ? 72 : .infinity)
                            .opacity(chosen ? 1 : 0.45)
                        Text(verbatim: style.name)
                            .font(.subheadline.weight(chosen ? .semibold : .regular))
                            .foregroundStyle(chosen ? Color.primary : .quiet)
                            .frame(minHeight: Self.name)
                    }
                    .contentShape(.rect)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: style.name))
                .accessibilityAddTraits(chosen ? [.isButton, .isSelected] : .isButton)
                .accessibilityIdentifier("share.style.\(style.rawValue)")
            }
        }
        .padding(.bottom, Self.under)
    }
}

/// The image as wide as there is room for.
private struct SmallPost: View {
    let canvas: PostCanvas

    var body: some View {
        Color.clear
            .aspectRatio(1 / canvas.format.ratio, contentMode: .fit)
            .overlay { GeometryReader { box in PostImage(canvas: canvas, width: box.size.width) } }
            .clipShape(.rect(cornerRadius: 8, style: .continuous))
    }
}

/// Over an open post: there is more to the sides.
struct StyleDots: View {
    @Binding var shown: PostStyle?

    var body: some View {
        HStack(spacing: 0) {
            ForEach(PostStyle.allCases) { style in
                Button { withAnimation { shown = style } } label: {
                    Circle().frame(width: 6, height: 6).opacity(shown == style ? 1 : 0.25).frame(width: 18, height: 44).contentShape(.rect)
                }
                .accessibilityLabel(Text(verbatim: style.name))
                .accessibilityAddTraits(shown == style ? .isSelected : [])
                .accessibilityIdentifier("post.style.\(style.rawValue)")
            }
        }
    }
}
