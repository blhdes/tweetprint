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
