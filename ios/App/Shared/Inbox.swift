import Foundation

/// The folder that the app shares with its extensions.
nonisolated enum SharedFolder {
    static let id = "group.agu.postprint"
    static var url: URL? { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id) }
}

extension UserDefaults {
    /// Font and color, the same in the app and in the share menu.
    nonisolated static let group = UserDefaults(suiteName: SharedFolder.id) ?? .standard
}

/// What comes in through the share menu waits here until the app opens.
///
/// The screenshot is written first. If iOS closes the share menu before it is
/// read (it allows little memory there), nothing is lost: the app reads it.
nonisolated enum Inbox {
    /// Already read, ready to go on the wall.
    struct Item: Codable {
        var text, name, handle: String
        var badge: Badge?
        var avatar, photo, original: Data?
        var date: Date
        /// Nil in what was waiting from before the app knew Instagram.
        var isInstagram: Bool?
        var opening: String?
    }

    enum Arrival {
        case ready(Item, URL)
        case unread(Data, URL)
    }

    static func add(_ screenshot: Data) throws -> URL {
        guard let group = SharedFolder.url else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "The shared folder \(SharedFolder.id) isn't available"])
        }
        let place = group.appending(path: "inbox/\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
        try screenshot.write(to: place.appending(path: "screenshot"), options: .atomic)
        return place
    }

    static func finish(_ place: URL, as item: Item) throws {
        // The app was opened meanwhile, and it already took the screenshot.
        guard FileManager.default.fileExists(atPath: place.path) else { return }
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        try encoder.encode(item).write(to: place.appending(path: "item"), options: .atomic)
        try FileManager.default.removeItem(at: place.appending(path: "screenshot"))
    }

    private static func tries(_ place: URL) -> URL { place.appending(path: "tries") }

    /// False the fourth time: a picture that closes the app can't do it forever.
    static func canTry(_ place: URL) -> Bool {
        let file = tries(place)
        do {
            // One byte for each time.
            let tries = FileManager.default.fileExists(atPath: file.path) ? try Data(contentsOf: file).count : 0
            try Data(count: tries + 1).write(to: file, options: .atomic)
            return tries < 3
        } catch {
            print("Inbox: the tries of \(place.lastPathComponent) can't be counted: \(error)")
            return true
        }
    }

    /// The app didn't close: this time doesn't count.
    static func forgive(_ place: URL) { remove(tries(place)) }

    static func remove(_ place: URL) {
        do {
            try FileManager.default.removeItem(at: place)
        } catch {
            print("Inbox: \(place.lastPathComponent) can't be removed: \(error)")
        }
    }

    static func arrivals() -> [Arrival] {
        guard let group = SharedFolder.url else {
            print("Inbox: the shared folder \(SharedFolder.id) isn't available")
            return []
        }
        let inbox = group.appending(path: "inbox")
        guard FileManager.default.fileExists(atPath: inbox.path) else { return [] }
        do {
            return try FileManager.default.contentsOfDirectory(at: inbox, includingPropertiesForKeys: nil).compactMap(arrival)
        } catch {
            print("Inbox: what came through the share menu can't be listed: \(error)")
            return []
        }
    }

    /// One by one: if one can't be read, the others still come in.
    private static func arrival(at place: URL) -> Arrival? {
        let item = place.appending(path: "item"), screenshot = place.appending(path: "screenshot")
        do {
            if FileManager.default.fileExists(atPath: item.path) {
                return .ready(try PropertyListDecoder().decode(Item.self, from: Data(contentsOf: item)), place)
            }
            return FileManager.default.fileExists(atPath: screenshot.path) ? .unread(try Data(contentsOf: screenshot), place) : nil
        } catch {
            print("Inbox: \(place.lastPathComponent) can't be read: \(error)")
            return nil
        }
    }
}
