import SwiftUI

/// Several tweets at once: one image each to post together, or A4 pages to print and cut
/// out, in a grid or in strips.
struct ShareSeveralView: View {
    let posts: [Post]

    @Environment(\.colorScheme) private var scheme
    @SavedLook private var look
    @AppStorage(CutMark.key) private var cut = CutMark.none
    @State private var picked: Bool?

    private var dark: Bool { picked ?? (scheme == .dark) }

    var body: some View {
        ShareSheet(height: 318) {
            LightOrDark(dark: dark) { picked = $0 }
            ShareButton(items: images) {
                FormatRow(ratio: PageFormat.portrait.ratio, title: "Carousel", detail: "\(posts.count) × 1080 × 1350")
            }
            ShareButton(items: [SharedSheets(canvases: posts.map { canvas($0, .print) }, name: "posts")]) {
                FormatRow(ratio: PageFormat.print.ratio, title: "In a grid, for printing", detail: "A4", pieces: (2, 2))
            }
            ShareButton(items: [SharedStrips(strips: strips, cut: cut, name: "posts")]) {
                FormatRow(ratio: PageFormat.print.ratio, title: "In strips, for printing", detail: "A4", pieces: (1, 4))
            }
            CutMarks(cut: $cut)
        }
    }

    /// Numbered, so they keep their order wherever they are saved.
    private var images: [SharedImage] {
        posts.enumerated().map { i, post in SharedImage(canvas: canvas(post, .portrait), name: String(format: "%02d-", i + 1) + post.fileName) }
    }

    private var strips: [StripCanvas] { posts.map { StripCanvas(content: $0.content, style: $0.style, dark: dark, look: look) } }

    private func canvas(_ post: Post, _ format: PageFormat) -> PostCanvas {
        PostCanvas(content: post.content, style: post.style, format: format, dark: dark, look: look)
    }
}

/// Under the strips, what shows where to cut them. It stays for the next time.
private struct CutMarks: View {
    @Binding var cut: CutMark

    var body: some View {
        // One under another where they don't fit: with big text.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) { options(inOneLine: true) }
            VStack(alignment: .leading, spacing: 0) { options(inOneLine: false) }
        }
        .font(.subheadline)
        // In line with the names of the rows.
        .padding(.leading, 48)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Marks for cutting"))
    }

    /// Each one in one line only side by side. One under another they can take two, or with
    /// the largest text they made the whole menu wider than the screen.
    private func options(inOneLine: Bool) -> some View {
        ForEach(CutMark.allCases) { mark in
            Button { cut = mark } label: {
                Text(mark.title)
                    .fontWeight(cut == mark ? .semibold : .regular)
                    .foregroundStyle(cut == mark ? Color.primary : .quiet)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: inOneLine, vertical: true)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .accessibilityAddTraits(cut == mark ? .isSelected : [])
        }
    }
}
