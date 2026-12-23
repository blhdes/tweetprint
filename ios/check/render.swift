// Draws the app's images on the Mac: `check/run.sh render out-folder`
import AppKit
import SwiftUI
import UniformTypeIdentifiers

@main struct Check {
    @MainActor static func main() throws {
        let args = CommandLine.arguments
        for font in try FileManager.default.contentsOfDirectory(at: URL(fileURLWithPath: args[2]), includingPropertiesForKeys: nil) where font.pathExtension == "ttf" {
            CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
        }
        func reading(_ name: String) throws -> Reading {
            guard let image = NSImage(contentsOfFile: "\(args[3])/\(name).png")?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return Reading() }
            return try ScreenshotReader.read(image, cpuOnly: true)
        }
        let (post, foto) = (try reading("post"), try reading("foto"))
        let long = "Tres cosas que aprendí ordenando la mesa:\n\n1. El cajón de los cables no se ordena, se acepta.\n2. Todo bolígrafo perdido vuelve en primavera.\n3. Lo que guardas «por si acaso» nunca es el caso.\n\nMi abuela lo decía mejor, pero ella no tenía cables. Tenía botones, y los tenía en una lata de galletas que nunca tuvo galletas."
        let cases: [(String, PostContent)] = [
            ("corto", PostContent(text: "Perder el tren y que no importe.", name: "Nombre de ejemplo", handle: "ejemplo1", avatar: post.avatar)),
            ("foto", PostContent(text: "Las seis y media, desde la cocina 🌅", name: "Otra persona", handle: "ejemplo2", avatar: foto.avatar, photo: foto.photo)),
            ("largo", PostContent(text: long, name: "Un nombre larguísimo que no cabe de ninguna manera en la línea", handle: "ejemplo1", avatar: post.avatar)),
        ]
        // The cleaning animation, halfway: only what stays should be visible.
        for name in ["post", "foto", "lista"] {
            guard let image = NSImage(contentsOfFile: "\(args[3])/\(name).png")?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { continue }
            let capture = Capture(image: image, reading: try ScreenshotReader.read(image, cpuOnly: true))
            let renderer = ImageRenderer(content: WipedScreenshot(capture: capture, wiped: true).frame(width: 402))
            try renderer.cgImage?.encoded(as: .png)?.write(to: URL(fileURLWithPath: "\(args[1])/limpia-\(name).png"))
        }
        let clock = ContinuousClock()
        for (name, content) in cases {
            for style in PostStyle.allCases {
                for format in PageFormat.allCases {
                    let time = try clock.measure {
                        try Exporter.export(PostCanvas(content: content, style: style, format: format, dark: format == .square), to: URL(fileURLWithPath: "\(args[1])/\(name)-\(style)-\(format).\(format == .print ? "pdf" : "png")"))
                    }
                    if format == .portrait { print(name, style, time) }
                }
            }
        }
    }
}
