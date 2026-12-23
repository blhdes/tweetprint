import PhotosUI
import SwiftData
import SwiftUI

/// Everything that puts a tweet on the wall: "+", the share menu, and the
/// last screenshot. Each one gives back the tweet that has to open.
@Observable final class Adding {
    /// On screen, being cleaned.
    var capture: Capture?
    var problem: LocalizedStringResource?
    private var collecting = false

    func read(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else { throw Capture.Problem.cantOpen }
            capture = try await Capture.read(data)
        } catch {
            fail(error)
        }
    }

    /// Asked from the Action button, Control Center or Siri. Gives back the
    /// tweet only if it was already on the wall.
    func cleanLast(saved posts: [Post]) async -> Post? {
        let access = await Screenshots.askAccess()
        guard access == .authorized || access == .limited else {
            problem = "To clean the last screenshot, give the app access to Photos in the iPhone's Settings."
            return nil
        }
        guard let last = Screenshots.last() else {
            problem = "There are no screenshots yet."
            return nil
        }
        if let known = posts.first(where: { $0.screenshot == last.localIdentifier }) { return known }
        do {
            guard case .image(let image) = await Screenshots.open(last, fromCloud: true) else { throw Capture.Problem.cantOpen }
            capture = try await Capture.read(image, screenshot: last.localIdentifier)
        } catch {
            fail(error)
        }
        return nil
    }

    /// What came through the share menu. It was already seen clean there, so
    /// it opens without the animation.
    func collect(in store: ModelContext) async -> Post? {
        guard !collecting else { return nil }
        collecting = true
        defer { collecting = false }
        var newest: Post?
        for arrival in Inbox.arrivals() {
            switch arrival {
            case .ready(let item, let place):
                newest = store.keep(Post(item))
                Inbox.remove(place)
            case .unread(let data, let place):
                // Out of the way first: a picture that fails must not come back.
                Inbox.remove(place)
                do {
                    newest = store.keep(Post(try await Capture.read(data)))
                } catch {
                    fail(error)
                }
            }
        }
        return newest
    }

    private func fail(_ error: any Error) {
        print("Adding: adding a screenshot failed: \(error)")
        problem = (error as? Capture.Problem ?? .cantRead).message
    }
}
