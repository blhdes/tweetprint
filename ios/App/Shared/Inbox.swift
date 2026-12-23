import Foundation

/// The folder that the app shares with its extensions.
nonisolated enum SharedFolder {
    static let id = "group.agu.tweetprint"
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
        var avatar, photo, original: Data?
        var date: Date
    }

    enum Arrival {
        case ready(Item, URL)
        case unread(Data, URL)
    }

    static func add(_ screenshot: Data) throws -> URL {
        guard let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SharedFolder.id) else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "The shared folder \(SharedFolder.id) isn't available"])
        }
        let place = group.appending(path: "inbox/\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
        try screenshot.write(to: place.appending(path: "screenshot"), options: .atomic)
        return place
    }

    static func finish(_ place: URL, as item: Item) throws {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        try encoder.encode(item).write(to: place.appending(path: "item"), options: .atomic)
        try FileManager.default.removeItem(at: place.appending(path: "screenshot"))
    }

    static func remove(_ place: URL) {
        do {
            try FileManager.default.removeItem(at: place)
        } catch {
            print("Inbox: \(place.lastPathComponent) can't be removed: \(error)")
        }
    }

    static func arrivals() -> [Arrival] {
        guard let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SharedFolder.id) else {
            print("Inbox: the shared folder \(SharedFolder.id) isn't available")
            return []
        }
        let inbox = group.appending(path: "inbox")
        guard FileManager.default.fileExists(atPath: inbox.path) else { return [] }
        do {
            return try FileManager.default.contentsOfDirectory(at: inbox, includingPropertiesForKeys: nil).compactMap { place in
                let item = place.appending(path: "item"), screenshot = place.appending(path: "screenshot")
                if FileManager.default.fileExists(atPath: item.path) {
                    return .ready(try PropertyListDecoder().decode(Item.self, from: Data(contentsOf: item)), place)
                }
                return FileManager.default.fileExists(atPath: screenshot.path) ? .unread(try Data(contentsOf: screenshot), place) : nil
            }
        } catch {
            print("Inbox: what came through the share menu can't be read: \(error)")
            return []
        }
    }
}
