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
            ("tinta", PostContent(text: "Vuelve el mercado de #SantCugat este sábado. Lo cuenta @ejemplo2 en nasa.gov, no en C# ni en a@b.com.\n\n#domingo #libros", name: "Otra persona", handle: "ejemplo2", avatar: foto.avatar)),
            ("azul", PostContent(text: "Volver andando a casa y llegar antes.", name: "Ángela Muñoz", handle: "ejemplo3", badge: .blue, avatar: post.avatar)),
            ("dorada", PostContent(text: "El pan está mejor los martes.", name: "Otra persona", handle: "ejemplo2", badge: .business, avatar: foto.avatar)),
            ("gris", PostContent(text: "De noche el barrio se oye mejor.", name: "Nombre de ejemplo", handle: "ejemplo1", badge: .government, avatar: post.avatar)),
            ("insta", PostContent(text: "Salí a por pan y volví dos horas después, sin pan y con esta foto. Ha sido el mejor rato de la semana.", handle: "ejemplo.uno", avatar: foto.avatar, photo: foto.photo, isInstagram: true)),
            ("insta-largo", PostContent(text: long + "\n\n" + long, handle: "ejemplo.uno", avatar: foto.avatar, photo: foto.photo, isInstagram: true)),
            ("insta-foto", PostContent(handle: "ejemplo.uno", avatar: foto.avatar, photo: foto.photo, isInstagram: true)),
            ("largo", PostContent(text: long, name: "Un nombre larguísimo que no cabe de ninguna manera en la línea", handle: "ejemplo1", avatar: post.avatar)),
        ]
        // The cleaning animation, halfway: only what stays should be visible.
        for name in ["post", "foto", "lista"] {
            guard let image = NSImage(contentsOfFile: "\(args[3])/\(name).png")?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { continue }
            let capture = Capture(image: image, reading: try ScreenshotReader.read(image, cpuOnly: true))
            let renderer = ImageRenderer(content: WipedScreenshot(capture: capture, wiped: true).frame(width: 402))
            try renderer.cgImage?.encoded(as: .png)?.write(to: URL(fileURLWithPath: "\(args[1])/limpia-\(name).png"))
        }
        for font in FontChoice.allCases {
            for style in [PostStyle.classic, .poster] {
                try Exporter.export(PostCanvas(content: cases[2].1, style: style, dark: false, look: Look(ink: Ink("#FF4500"), font: font)), to: URL(fileURLWithPath: "\(args[1])/fuente-\(style)-\(font).png"))
            }
        }
        for size in TextSize.allCases {
            for (name, content) in cases where ["corto", "insta", "largo"].contains(name) {
                for style in PostStyle.allCases {
                    try Exporter.export(PostCanvas(content: content, style: style, dark: false, look: Look(size: size)), to: URL(fileURLWithPath: "\(args[1])/letra-\(name)-\(style)-\(size).png"))
                }
            }
        }
        // Alphabets that Inter and JetBrains Mono don't have, and long German words.
        let abroad = [
            ("ja", "火曜日のパンはいつもよりおいしいのに、その理由を知っている人は村に一人もいません。\n\n明日、@ejemplo2 に聞いてみます。#金曜日"),
            ("zh", "星期二的面包总是比平时更好吃，可是村子里没有一个人能告诉你这是为什么。"),
            ("ko", "화요일의 빵은 언제나 더 맛있는데 마을 사람 아무도 그 이유를 말해 주지 못합니다."),
            ("de", "Die Straßenbahnhaltestellenbeleuchtung ist kaputt. Niemand vermisst sie. #Feierabend"),
        ]
        for (name, text) in abroad {
            for style in PostStyle.allCases {
                try Exporter.export(PostCanvas(content: PostContent(text: text, name: "Nombre de ejemplo", handle: "ejemplo1", avatar: post.avatar), style: style, dark: style == .poster, look: Look(ink: Ink("#00B4FF"))), to: URL(fileURLWithPath: "\(args[1])/idioma-\(name)-\(style).png"))
            }
        }
        let clock = ContinuousClock()
        for (name, content) in cases {
            for style in PostStyle.allCases {
                for format in PageFormat.allCases {
                    let time = try clock.measure {
                        try Exporter.export(PostCanvas(content: content, style: style, format: format, dark: format == .square, look: Look(ink: name == "tinta" ? Ink("#00B4FF") : nil)), to: URL(fileURLWithPath: "\(args[1])/\(name)-\(style)-\(format).\(format == .print ? "pdf" : "png")"))
                    }
                    if format == .portrait { print(name, style, time) }
                }
            }
        }
        // The page in strips: all of them, in the three styles and with the three marks.
        let endless = PostContent(text: Array(repeating: long, count: 9).joined(separator: "\n\n"), name: "Nombre de ejemplo", handle: "ejemplo1", avatar: post.avatar)
        let several = cases.map(\.1) + abroad.map { PostContent(text: $0.1, name: "Nombre de ejemplo", handle: "ejemplo1", avatar: post.avatar) } + [endless]
        for (style, cut) in zip(PostStyle.allCases, CutMark.allCases) + [(.classic, .edges), (.classic, .dots)] {
            let strips = several.map { StripCanvas(content: $0, style: style, dark: cut == .dots, look: Look(ink: Ink("#00B4FF"))) }
            let sheets = Exporter.sheets(of: strips.map(\.height))
            print("strips", style, cut, "pages:", sheets)
            // In their order, none left out, and each page with no more than fits.
            let isRight = sheets.flatMap(Array.init) == Array(strips.indices) && sheets.allSatisfy { strips[$0].map(\.height).reduce(0, +) <= PageFormat.print.size.height + 0.5 }
            if !isRight { print("strips", style, "ARE WRONG", strips.map(\.height)); exit(1) }
            try Exporter.strips(strips, cut: cut, to: URL(fileURLWithPath: "\(args[1])/tiras-\(style)-\(cut).pdf"))
        }
    }
}
