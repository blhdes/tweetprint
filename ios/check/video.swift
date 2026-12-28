// Makes the cleaning video, the A4 sheets and the widgets on the Mac: `check/run.sh video out-folder`
import AppKit
import SwiftUI

@main struct Check {
    @MainActor static func main() async throws {
        let args = CommandLine.arguments
        for font in try FileManager.default.contentsOfDirectory(at: URL(fileURLWithPath: args[2]), includingPropertiesForKeys: nil) where font.pathExtension == "ttf" {
            CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
        }
        var contents: [PostContent] = []
        for (name, dark) in [("post", false), ("foto", true), ("larga", false), ("lista", false), ("blanca", false)] {
            guard let image = NSImage(contentsOfFile: "\(args[3])/\(name).png")?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { continue }
            let reading = try ScreenshotReader.read(image, cpuOnly: true)
            contents.append(PostContent(reading))
            let clean = try Exporter.image(PostCanvas(content: PostContent(reading), style: .classic, format: .story, dark: dark))
            let url = URL(fileURLWithPath: "\(args[1])/\(name).mp4")
            try? FileManager.default.removeItem(at: url)
            let time = try await ContinuousClock().measure { try await CleaningVideo(screenshot: image, reading: reading, clean: clean, text: reading.text).write(to: url) }
            print(name, time, "original", (image.encoded(as: .heic)?.count ?? 0) / 1024, "KB")
        }
        // Widget sizes of an iPhone 13 and what fits whole in each.
        for (name, w, h, lock) in [("pequeno", 158.0, 158.0, false), ("mediano", 338, 158, false), ("grande", 338, 354, false), ("bloqueo", 160, 72, true)] {
            for (i, content) in contents.enumerated() {
                let tweet = Shelf.Tweet(text: content.text, name: content.name, handle: content.handle, badge: Badge.allCases[i % 3], avatar: content.avatar?.encoded(as: .png), style: PostStyle.allCases[i % 3].rawValue, date: .now)
                let space = WidgetTweet.Space(size: CGSize(width: w - (lock ? 0 : 32), height: h - (lock ? 6 : 32)), isLockScreen: lock), look = Look(ink: Ink("#FF4500")), dark = i % 2 == 1
                let fits = WidgetTweet.fits(tweet, in: space, look: look)
                print("widget", name, i, fits ? "cabe" : "no cabe")
                guard fits else { continue }
                let renderer = ImageRenderer(content: WidgetTweet(tweet: tweet, space: space, dark: dark, look: look).frame(width: w, height: h).background(dark && !lock ? .black : .white).clipShape(.rect(cornerRadius: lock ? 0 : 22)))
                renderer.scale = 2
                try renderer.cgImage?.encoded(as: .png)?.write(to: URL(fileURLWithPath: "\(args[1])/widget-\(name)-\(i).png"))
            }
        }
        for count in [2, 5, 8, 11] {
            let many = (0..<count).map { PostCanvas(content: contents[$0 % contents.count], style: PostStyle.allCases[$0 / 5 % 3], format: .print, dark: false, look: Look(ink: Ink("#FF4500"))) }
            try Exporter.sheets(many, to: URL(fileURLWithPath: "\(args[1])/hoja-\(count).pdf"))
        }
    }
}
