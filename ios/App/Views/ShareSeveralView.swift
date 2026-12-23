import SwiftUI

/// Several tweets at once: one image each to post together, or A4 pages to
/// print and cut out.
struct ShareSeveralView: View {
    let posts: [Post]

    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look
    @State private var picked: Bool?

    private var dark: Bool { picked ?? (scheme == .dark) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            LightOrDark(dark: dark) { picked = $0 }
            ShareLink(items: images) { SharePreview($0.name) } label: {
                FormatRow(ratio: PageFormat.portrait.ratio, title: "Carousel", detail: "\(posts.count) × 1080 × 1350")
            }
            let sheets = SharedSheets(canvases: posts.map { canvas($0, .print) }, name: "tweets")
            ShareLink(item: sheets, preview: SharePreview(sheets.name)) {
                FormatRow(ratio: PageFormat.print.ratio, title: "Together, for printing", detail: "A4")
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 28)
        .padding(.top, 24)
        .presentationDetents([.height(220)])
    }

    /// Numbered, so they keep their order wherever they are saved.
    private var images: [SharedImage] {
        posts.enumerated().map { i, post in SharedImage(canvas: canvas(post, .portrait), name: String(format: "%02d-", i + 1) + post.fileName) }
    }

    private func canvas(_ post: Post, _ format: PageFormat) -> PostCanvas {
        PostCanvas(content: post.content, style: post.style, format: format, dark: dark, look: look)
    }
}
