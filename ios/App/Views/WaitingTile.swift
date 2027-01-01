import SwiftUI

/// A new screenshot, in the first place of the wall. A tap cleans it right there, and
/// the clean image stays where it was.
struct WaitingTile: View {
    let capture: Capture
    let width: CGFloat
    /// With only one column: clean, it's like the posts under it.
    var isFeed = false
    let start: () -> Void
    /// The clean image is on screen: now it can be saved. False if it couldn't be.
    let save: () -> Bool

    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look
    @State private var tapped = false
    @State private var wiped = false
    @State private var clean = false

    private var height: CGFloat { isFeed ? Self.feedHeight(width) : width * PageFormat.portrait.ratio }
    static func feedHeight(_ width: CGFloat) -> CGFloat { (width * PageFormat.portrait.ratio).rounded(.up) }

    var body: some View {
        Button { tapped = true } label: {
            ZStack(alignment: .top) {
                WaitingPicture(capture: capture, width: width, height: height, wiped: wiped, tapped: tapped)
                result.opacity(clean ? 1 : 0)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Clean the last screenshot")
        .accessibilityValue(Text(verbatim: capture.reading.text))
        .accessibilityAction { tapped = true }
        // A second tap changes nothing.
        .allowsHitTesting(!tapped)
        .task(id: tapped) {
            guard tapped else { return }
            start()
            withAnimation(.easeInOut(duration: SampleCleaning.pace)) { wiped = true }
            try? await Task.sleep(for: .seconds(SampleCleaning.pace + 0.15))
            withAnimation(.easeInOut(duration: SampleCleaning.pace)) { clean = true }
            try? await Task.sleep(for: .seconds(SampleCleaning.pace + 0.05))
            if !save() { (tapped, wiped, clean) = (false, false, false) }
        }
    }

    @ViewBuilder private var result: some View {
        let content = PostContent(capture.reading), dark = scheme == .dark
        if isFeed {
            FeedCanvas(content: content, style: .classic, dark: dark, look: look).scaled(to: width)
                .frame(height: height, alignment: .top)
                .background(Color.paper(dark: dark))
        } else {
            PostCanvas(content: content, style: .classic, dark: dark, look: look).scaled(to: width)
        }
    }

    /// The screenshot is much taller than its place: what stays goes in the middle.
    static func place(of capture: Capture, width: CGFloat, height: CGFloat) -> CGFloat {
        let scale = width / CGFloat(capture.image.width), whole = CGFloat(capture.image.height) * scale
        guard whole > height, let first = capture.reading.kept.first else { return (height - whole) / 2 }
        let kept = capture.reading.kept.dropFirst().reduce(first) { $0.union($1) }
        // From the top if the post doesn't fit: that's where its author is.
        let top = kept.height * scale > height - 24 ? 12 - kept.minY * scale : height / 2 - kept.midY * scale
        return min(0, max(height - whole, top))
    }
}

/// The screenshot in its place, with the button over it.
struct WaitingPicture: View {
    let capture: Capture
    let width: CGFloat, height: CGFloat
    var wiped = false, tapped = false

    /// The button is seen over the screenshot, whatever mode the iPhone is in.
    private var isDark: Bool { (capture.reading.background.components?.prefix(3).reduce(0, +) ?? 3) < 1.5 }

    var body: some View {
        WipedScreenshot(capture: capture, wiped: wiped)
            // As wide as its place, however tall it comes out.
            .frame(width: width, height: width * CGFloat(capture.image.height) / CGFloat(capture.image.width))
            .offset(y: WaitingTile.place(of: capture, width: width, height: height))
            .frame(width: width, height: height, alignment: .top)
            .background(Color(cgColor: capture.reading.background))
            .clipped()
            .overlay(alignment: .bottom) {
                Text("Clean")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isDark ? .black : .white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(isDark ? .white : .black, in: .capsule)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .padding(.bottom, 12)
                    .opacity(tapped ? 0 : 1)
                    .animation(.easeOut(duration: 0.2), value: tapped)
            }
    }
}
