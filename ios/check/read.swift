// Runs the app's reader on image files, on the Mac: `check/run.sh read a.png …`
import AppKit

@main struct Check {
    static func main() throws {
        for path in CommandLine.arguments.dropFirst() {
            guard let image = NSImage(contentsOfFile: path)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { print("can't open", path); continue }
            let r = try ScreenshotReader.read(image, cpuOnly: true)
            let size = { (i: CGImage?) in i.map { "\($0.width)×\($0.height)" } ?? "no" }
            print("== \((path as NSString).lastPathComponent)\n   nombre [\(r.name)] @[\(r.handle)] perfil \(size(r.avatar)) foto \(size(r.photo))")
            print(r.text.components(separatedBy: "\n").map { "   | " + $0 }.joined(separator: "\n"))
            for (part, img) in [("avatar", r.avatar), ("photo", r.photo)] {
                guard let img, let dir = ProcessInfo.processInfo.environment["OUT"] else { continue }
                let name = ((path as NSString).lastPathComponent as NSString).deletingPathExtension
                try NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(dir)/\(name)-\(part).png"))
            }
        }
    }
}
