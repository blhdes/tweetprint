import CoreGraphics
import Foundation
import WidgetKit

/// The tweets that the widget can show, in the folder it shares with the app.
/// The widget can't open the wall itself: it gets very little memory.
nonisolated enum Shelf {
    struct Tweet: Codable, Equatable {
        var text, name, handle: String
        var badge: Badge?
        var avatar: Data?
        var style: String
        /// Nil follows the iPhone's light or dark mode.
        var dark: Bool?
        var date: Date
        /// Nil in what was there from before the app knew Instagram.
        var isInstagram: Bool?
    }

    private static var file: URL? {
        SharedFolder.url?.appending(path: "shelf")
    }

    static func tweets() -> [Tweet] {
        guard let file, FileManager.default.fileExists(atPath: file.path) else { return [] }
        do {
            return try PropertyListDecoder().decode([Tweet].self, from: Data(contentsOf: file))
        } catch {
            print("Shelf: the tweets for the widget can't be read: \(error)")
            return []
        }
    }

    static func put(_ tweets: [Tweet]) {
        guard let file else { return print("Shelf: the shared folder \(SharedFolder.id) isn't available") }
        // The font or the color may have changed even if the tweets didn't.
        defer { WidgetCenter.shared.reloadAllTimelines() }
        guard tweets != self.tweets() else { return }
        do {
            let encoder = PropertyListEncoder()
            encoder.outputFormat = .binary
            try encoder.encode(tweets).write(to: file, options: .atomic)
        } catch {
            print("Shelf: the tweets for the widget can't be saved: \(error)")
        }
    }

    /// A deleted post can't stay in the widget.
    static func remove(_ date: Date) { put(tweets().filter { $0.date != date }) }

    /// Opens the app on that tweet.
    static func link(to date: Date) -> URL {
        URL(string: "postprint://post/\(Int((date.timeIntervalSinceReferenceDate * 1000).rounded()))")!
    }
}
