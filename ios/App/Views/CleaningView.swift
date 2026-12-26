import SwiftUI

/// The screenshot as it was, no longer dimmed; then everything but the words, the
/// author and the photo fades away, and the clean image takes its place.
struct CleaningView: View {
    let capture: Capture
    let done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look
    @State private var covers = false
    @State private var bright = false
    @State private var wiped = false
    @State private var clean = false

    var body: some View {
        ZStack {
            Color(cgColor: capture.reading.background).opacity(capture.isNew && !covers ? 0 : 1).ignoresSafeArea()
            WipedScreenshot(capture: capture, wiped: wiped)
                // It goes away with its cover, as one thing. Each on its own, what was
                // wiped showed through again for a moment.
                .compositingGroup()
                .opacity(clean ? 0 : bright ? 1 : capture.isNew ? 0 : UnreadView.dim)
                // Without this it's placed inside the safe area and then grows: on
                // an iPhone it came out 19 points to the right, and cut off there.
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
            FramelessPage(dark: scheme == .dark) { width in
                PostImage(canvas: PostCanvas(content: PostContent(capture.reading), style: .classic, dark: scheme == .dark, look: look), width: width)
            }
            .opacity(clean ? 1 : 0)
        }
        // As one thing too when it goes: over the same image, it turned grey halfway.
        .compositingGroup()
        // The screenshot has its own clock. The iPhone's comes back with the clean image.
        .statusBarHidden(!clean)
        .task {
            // The iPhone's clock takes a moment to go. Over a post, both could be seen.
            if capture.isNew {
                withAnimation(.easeOut(duration: 0.2)) { covers = true }
                try? await Task.sleep(for: .seconds(0.25))
            }
            // Long enough to recognize the screenshot before it changes.
            if !reduceMotion {
                withAnimation(.easeOut(duration: 0.3)) { bright = true }
                try? await Task.sleep(for: .seconds(0.45))
                withAnimation(.easeInOut(duration: 0.55)) { wiped = true }
                try? await Task.sleep(for: .seconds(0.85))
            }
            withAnimation(.easeInOut(duration: 0.55)) { clean = true }
            try? await Task.sleep(for: .seconds(0.6))
            done()
        }
    }
}
