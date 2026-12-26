import SwiftUI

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
