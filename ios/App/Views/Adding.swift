import PhotosUI
import SwiftData
import SwiftUI

/// Everything that puts a tweet on the wall: "+", the share menu, and the
/// last screenshot. Each one gives back the tweet that has to open.
@Observable final class Adding {
    /// Already read. The first one is on screen, being cleaned, and the others
    /// wait for their turn.
    private(set) var captures: [Capture] = []
    /// How many are being read right now.
    private(set) var reading = 0
    var problem: LocalizedStringResource?
    private var collecting = false

    func read(_ item: PhotosPickerItem) async {
        reading += 1
        defer { reading -= 1 }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else { throw Capture.Problem.cantOpen }
            captures.append(try await Capture.read(data))
        } catch {
            fail(error)
        }
    }

    func save(_ capture: Capture, in store: ModelContext) -> Post? {
        do {
            return try store.keep(Post(capture))
        } catch {
            print("Adding: saving failed: \(error)")
            fail(Capture.Problem.cantSave)
            return nil
        }
    }

    /// The first one leaves the screen, and the next one comes in.
    func next(after capture: Capture) { captures.removeAll { $0.id == capture.id } }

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
        reading += 1
        defer { reading -= 1 }
        do {
            guard case .image(let image) = await Screenshots.open(last, fromCloud: true) else { throw Capture.Problem.cantOpen }
            captures.append(try await Capture.read(image, screenshot: last.localIdentifier))
        } catch {
            fail(error)
        }
        return nil
    }

    /// What came through the share menu. It was already seen clean there, so
    /// it opens without the animation. Each one leaves the inbox once it's saved.
    func collect(in store: ModelContext) async -> Post? {
        guard !collecting else { return nil }
        collecting = true
        defer { collecting = false }
        var newest: Post?
        for arrival in Inbox.arrivals() {
            do {
                switch arrival {
                case .ready(let item, let place):
                    newest = try store.keep(Post(item))
                    Inbox.remove(place)
                case .unread(let data, let place):
                    newest = try store.keep(Post(try await read(data, from: place)))
                    Inbox.remove(place)
                }
            } catch let error as Capture.Problem {
                fail(error)
            } catch {
                print("Adding: saving what was shared failed, it stays in the inbox: \(error)")
                fail(Capture.Problem.cantSave)
            }
        }
        return newest
    }

    /// If the app closes halfway, or Vision doesn't answer, the screenshot
    /// stays in the inbox for the next time. One with nothing to read, doesn't.
    private func read(_ data: Data, from place: URL) async throws(Capture.Problem) -> Capture {
        reading += 1
        defer { reading -= 1 }
        guard Inbox.canTry(place) else {
            Inbox.remove(place)
            throw .cantRead
        }
        do {
            return try await Capture.read(data)
        } catch {
            if error == .noAnswer { Inbox.forgive(place) } else { Inbox.remove(place) }
            throw error
        }
    }

    private func fail(_ error: any Error) {
        print("Adding: adding a screenshot failed: \(error)")
        problem = (error as? Capture.Problem ?? .cantRead).message
    }
}
