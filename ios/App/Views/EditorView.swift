import SwiftUI

/// One image, full screen. Swipe for another style, tap to fix the words. In a
/// long post, also what to keep of it.
struct EditorView: View {
    /// Under this, a post is long: its letters are smaller than 20 points on an
    /// iPhone 390 wide. In u. From the design workshop: enter=word below=20
    private static let small: CGFloat = 20 / 3.9

    @Bindable var post: Post

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look
    @State private var shown: PostStyle?
    @State private var correcting = false
    @State private var sharing = false
    @State private var choosing = false
    @State private var width: CGFloat = 0

    init(post: Post) {
        self.post = post
        _shown = State(initialValue: post.style)
    }

    private var dark: Bool { post.dark ?? (scheme == .dark) }

    /// Always by the first style, so it doesn't come and go when swiping.
    private var isLong: Bool {
        let content = post.content
        // With the large text: a short post isn't long because a smaller one was chosen.
        let large = Look(font: look.font, size: .large)
        // Under a photo from Instagram all the letters are smaller.
        let small = Self.small * (content.isInstagram && content.photo != nil ? PhotoFirst.letters : 1)
        return PostCanvas(content: content, style: .classic, dark: dark, look: large).letterSize.map { $0 < small } ?? false
    }

    var body: some View {
        FramelessPage(dark: dark) { width in
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(PostStyle.allCases) { style in
                        PostImage(canvas: PostCanvas(content: post.content, style: style, dark: dark, look: look), width: width, saysStyle: true)
                            .contentShape(.rect)
                            .onTapGesture { correcting = true }
                            .accessibilityAddTraits(.isButton)
                            .accessibilityHint("Edits the text")
                            // Not the height too: it depends on the scroll view, and the
                            // scroll view on it. On an iPhone they never agreed, and the
                            // app froze as soon as a post opened.
                            .containerRelativeFrame(.horizontal)
                            .frame(maxHeight: .infinity)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            // It opens where it was left. Only with the position it always opened in Classic.
            .defaultScrollAnchor(post.style.place, for: .initialOffset)
            .scrollPosition(id: $shown)
            .scrollIndicators(.hidden)
        }
        .overlay(alignment: .topLeading) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.title3.weight(.medium)).frame(width: 44, height: 44).contentShape(.rect)
            }
            .accessibilityLabel("Back")
            .padding(.leading, 12)
        }
        .overlay(alignment: .top) { StyleDots(shown: $shown) }
        .overlay(alignment: .bottomTrailing) {
            Button { sharing = true } label: {
                Text("Share").fontWeight(.semibold).frame(minHeight: 44).contentShape(.rect)
            }
            .padding(.trailing, 24)
        }
        .overlay(alignment: .bottomLeading) {
            if post.phrase != nil || isLong {
                Button(action: choosePhrase) { Text("Phrase").frame(minHeight: 44).contentShape(.rect) }
                    .accessibilityHint("Keeps only a part of the text")
                    .padding(.leading, 24)
            } else if post.isInstagram, post.text.isEmpty {
                CaptionButton(post: post).padding(.leading, 24)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.overImage)
        .buttonStyle(.plain)
        .foregroundStyle(dark ? Color.white : .black)
        .toolbar(.hidden, for: .navigationBar)
        .ownLook(dark: post.dark)
        .onChange(of: shown) { _, style in if let style { post.style = style } }
        // Chosen in the share menu: the image behind it changes too.
        .onChange(of: post.style) { _, style in if shown != style { withAnimation { shown = style } } }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .fullScreenCover(isPresented: $correcting) { CorrectView(post: post) }
        .fullScreenCover(isPresented: $choosing) { PhraseView(post: post, dark: dark) }
        // The width by name, so SwiftUI knows the menu needs it. Without it, it could open
        // with the first one, 0, and come out too short.
        .sheet(isPresented: $sharing) { [width] in ShareView(post: post, dark: dark, width: width).ownLook(dark: post.dark) }
    }

    /// It comes up by itself, over the image, instead of sliding in.
    private func choosePhrase() {
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { choosing = true }
    }
}

private extension PostStyle {
    /// Of the three side by side: 0 is the first one, and 1 the last.
    var place: UnitPoint { UnitPoint(x: Double(Self.allCases.firstIndex(of: self) ?? 0) / Double(Self.allCases.count - 1), y: 0) }
}
