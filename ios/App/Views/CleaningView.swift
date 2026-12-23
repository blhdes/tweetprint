import SwiftUI

struct Capture {
    let image: CGImage
    let reading: Reading
}

/// The screenshot as it was; then everything but the words, the author and
/// the photo fades away, and the clean image takes its place.
struct CleaningView: View {
    let capture: Capture
    let done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look
    @State private var wiped = false
    @State private var clean = false

    var body: some View {
        ZStack {
            Color(cgColor: capture.reading.background).ignoresSafeArea()
            WipedScreenshot(capture: capture, wiped: wiped).ignoresSafeArea().opacity(clean ? 0 : 1)
            FramelessPage(dark: scheme == .dark) { width in
                PostImage(canvas: PostCanvas(content: PostContent(capture.reading), style: .classic, dark: scheme == .dark, look: look), width: width)
            }
            .opacity(clean ? 1 : 0)
        }
        .task {
            // Long enough to recognize the screenshot before it changes.
            if !reduceMotion {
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

/// The screenshot with a cover over everything that has to go.
struct WipedScreenshot: View {
    let capture: Capture
    let wiped: Bool

    var body: some View {
        Image(decorative: capture.image, scale: 1)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .overlay {
                Canvas { context, size in
                    let scale = size.width / CGFloat(capture.image.width)
                    // Holes that overlap must stay holes, so cut them one by one.
                    context.drawLayer { layer in
                        layer.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(cgColor: capture.reading.background)))
                        layer.blendMode = .destinationOut
                        for box in capture.reading.kept {
                            let hole = box.insetBy(dx: -6, dy: -6)
                            layer.fill(Path(CGRect(x: hole.minX * scale, y: hole.minY * scale, width: hole.width * scale, height: hole.height * scale)), with: .color(.black))
                        }
                    }
                }
                .opacity(wiped ? 1 : 0)
            }
    }
}
