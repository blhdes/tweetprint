import SwiftUI

/// One image of the wall. A tap opens it, or adds it to the ones being chosen.
struct PostTile: View {
    let post: Post
    let width: CGFloat
    /// The ones to share together, or nil when not choosing.
    let chosen: [Post]?
    let tap: () -> Void
    let selectSeveral: () -> Void
    let delete: () -> Void

    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look

    var body: some View {
        Button(action: tap) {
            PostImage(canvas: PostCanvas(content: post.content, style: post.style, dark: post.dark ?? (scheme == .dark), look: look), width: width)
                .opacity(chosen.map { $0.contains(post) ? 1 : 0.25 } ?? 1)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(chosen?.contains(post) == true ? .isSelected : [])
        .contextMenu {
            if chosen == nil {
                Button("Select several", systemImage: "square.grid.2x2", action: selectSeveral)
                Button("Delete", systemImage: "trash", role: .destructive, action: delete)
            }
        }
    }
}
