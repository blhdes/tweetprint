import SwiftUI

/// The screenshot that's being read, dimmed, right where it will be cleaned. A
/// circle going round would say less.
struct UnreadView: View {
    /// As the words that aren't chosen in `PhraseView`.
    static let dim = 0.35

    let unread: Unread

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            // Until it's here, what's behind gets dimmed.
            (scheme == .dark ? Color.black : .white).opacity(1 - Self.dim)
            if let picture = unread.picture {
                ZStack {
                    Color(cgColor: picture.background)
                    Image(decorative: picture.image, scale: 1).resizable().aspectRatio(contentMode: .fit).opacity(Self.dim)
                }
                .transition(.opacity)
            }
        }
        .ignoresSafeArea()
        .animation(.easeOut(duration: 0.2), value: unread.picture == nil)
        // It has its own clock at the top.
        .statusBarHidden(unread.picture != nil)
        .accessibilityHidden(true)
    }
}
