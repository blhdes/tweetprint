import SwiftUI

/// One image, full screen. Swipe for another style, tap to fix the words.
struct EditorView: View {
    @Bindable var post: Post

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look
    @State private var shown: PostStyle?
    @State private var correcting = false
    @State private var sharing = false

    init(post: Post) {
        self.post = post
        _shown = State(initialValue: post.style)
    }

    private var dark: Bool { post.dark ?? (scheme == .dark) }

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
        .overlay(alignment: .bottomTrailing) {
            Button { sharing = true } label: {
                Text("Share").fontWeight(.semibold).frame(minHeight: 44).contentShape(.rect)
            }
            .padding(.trailing, 24)
        }
        .buttonStyle(.plain)
        .foregroundStyle(dark ? Color.white : .black)
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(post.dark.map { $0 ? .dark : .light })
        .onChange(of: shown) { _, style in if let style { post.style = style } }
        .fullScreenCover(isPresented: $correcting) { CorrectView(post: post) }
        .sheet(isPresented: $sharing) { ShareView(post: post, dark: dark) }
    }
}
