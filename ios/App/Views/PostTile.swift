import SwiftUI

/// One image of the wall. A tap opens it, or adds it to the ones being chosen.
struct PostTile: View {
    let post: Post
    let plan: WallPlan
    /// The ones to share together, or nil when not choosing.
    let chosen: [Post]?
    let tap: () -> Void
    let selectSeveral: () -> Void
    let delete: () -> Void

    var body: some View {
        Button(action: tap) { PostPicture(post: post, plan: plan, chosen: chosen).says(post.content) }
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

/// Only what's seen of it: while the wall is pinched there are up to a hundred at once, and
/// their buttons and menus took longer than their images.
struct PostPicture: View {
    let post: Post
    let plan: WallPlan
    let chosen: [Post]?

    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look

    var body: some View {
        let dark = post.dark ?? (scheme == .dark)
        Group {
            if plan.isFeed {
                FeedCanvas(content: post.content, style: post.style, dark: dark, look: look).scaled(to: plan.width)
            } else {
                PostCanvas(content: post.content, style: post.style, dark: dark, look: look).scaled(to: plan.width)
            }
        }
        .opacity(chosen.map { $0.contains(post) ? 1 : 0.25 } ?? 1)
    }
}
