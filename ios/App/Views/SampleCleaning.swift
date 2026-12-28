import SwiftUI

/// An invented screenshot that loses everything but the words and the author, as
/// everyone's own will. By itself once, and again with a tap.
struct SampleCleaning: View {
    let width: CGFloat

    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look
    @State private var wiped = false
    @State private var turn = 0

    static func content(avatar: CGImage?) -> PostContent {
        PostContent(
            text: String(localized: "Bread is better on Tuesdays, and nobody in town can tell you why."),
            name: String(localized: "An example"), handle: String(localized: "example"), avatar: avatar)
    }

    var body: some View {
        let canvas = PostCanvas(content: Self.content(avatar: UIImage(named: "Example")?.cgImage), style: .classic, dark: scheme == .dark, look: look)
        Button { turn += 1 } label: {
            PostImage(canvas: canvas, width: width)
                .overlay(alignment: .topLeading) {
                    SampleClutter(canvas: canvas)
                        .scaleEffect(width / PostCanvas.width, anchor: .topLeading)
                        .opacity(wiped ? 0 : 1)
                }
                .frame(width: width, height: width * PageFormat.portrait.ratio, alignment: .topLeading)
                .clipShape(.rect(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .task(id: turn) {
            if wiped { withAnimation(.easeOut(duration: 0.2)) { wiped = false } }
            // Long enough to see that it's a screenshot.
            do { try await Task.sleep(for: .seconds(1.1)) } catch { return }   // it's gone, or it starts again
            withAnimation(.easeInOut(duration: Self.pace)) { wiped = true }
        }
    }

    /// From the design workshop: pace=0.55, the same as with a real one.
    static let pace = 0.55
}

/// What an app puts around a post, in the measures of the image it goes over.
private struct SampleClutter: View {
    let canvas: PostCanvas

    private let u = PostCanvas.width / 100
    private var side: CGFloat { 10 * u }
    private var height: CGFloat { PostCanvas.width * PageFormat.portrait.ratio }
    private var top: CGFloat { (height - canvas.blockHeight) / 2 }
    private var ink: Color { canvas.dark ? .white : .black }
    private var paper: Color { canvas.dark ? .black : .white }
    private var gray: Color { Color(white: 0.5) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HStack {
                Text(verbatim: "9:41")
                Spacer()
                Image(systemName: "battery.75percent")
            }
            .font(.system(size: 3.3 * u, weight: .semibold))
            .padding(.horizontal, 7 * u)
            .offset(y: 4 * u)

            Text("Post").font(.system(size: 4.4 * u, weight: .bold)).offset(x: side, y: 12.5 * u)

            Text("Follow")
                .font(.system(size: 3.1 * u, weight: .bold))
                .foregroundStyle(paper)
                .padding(.horizontal, 3.6 * u)
                .frame(height: 7.4 * u)
                .background(ink, in: .capsule)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, side)
                // The author's picture is 9 u tall.
                .offset(y: top + 0.8 * u)

            VStack(alignment: .leading, spacing: 5 * u) {
                Text(Date.now, format: .dateTime.hour().minute().day().month().year())
                    .font(.system(size: 3.1 * u)).foregroundStyle(gray)
                HStack {
                    ForEach(0..<4, id: \.self) { place in
                        if place > 0 { Spacer() }
                        Capsule().frame(width: 12 * u, height: 3.6 * u)
                    }
                }
                .foregroundStyle(gray.opacity(0.35))
                HStack(alignment: .top, spacing: 3 * u) {
                    Circle().frame(width: 9 * u, height: 9 * u)
                    VStack(alignment: .leading, spacing: 2.4 * u) {
                        Capsule().frame(width: 26 * u, height: 2.8 * u)
                        Capsule().frame(height: 2.8 * u)
                        Capsule().frame(width: 48 * u, height: 2.8 * u)
                    }
                }
                .foregroundStyle(gray.opacity(0.28))
            }
            .padding(.horizontal, side)
            .offset(y: top + canvas.blockHeight + 6 * u)
        }
        .foregroundStyle(ink)
        .frame(width: PostCanvas.width, height: height, alignment: .topLeading)
        // Drawn, like the image: its letters don't grow with the ones of the iPhone.
        .dynamicTypeSize(.large)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}
