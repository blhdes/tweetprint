import PhotosUI
import SwiftData
import SwiftUI

/// Everything that puts a tweet on the wall: "+", the share menu, and the
/// last screenshot. Each one gives back the tweet that has to open.
@Observable final class Adding {
    /// Already read. The first one is on screen, being cleaned, and the others
    /// wait for their turn.
    private(set) var captures: [Capture] = []
    /// The ones being read right now, in the order they came.
    private(set) var unread: [Unread] = []
    var problem: LocalizedStringResource?
    private var collecting = false
    private var cleaningLast = false

    /// Something is on its way to the wall.
    var isBusy: Bool { cleaningLast || !unread.isEmpty || !captures.isEmpty }

    /// The one on screen until it's read, instead of the wall.
    var waiting: Unread? { unread.first { !$0.isAside } }

    /// Back to the wall. They're still being read, and will open when they're done.
    func putAside() {
        for i in unread.indices { unread[i].isAside = true }
    }

    func read(_ item: PhotosPickerItem) async {
        do {
            captures.append(try await read { try await item.loadTransferable(type: Data.self).flatMap(CGImage.decode) })
        } catch {
            fail(error)
        }
    }

    /// It's on screen as soon as it's open, and until it's read.
    private func read(screenshot: String? = nil, isAside: Bool = false, _ open: () async throws -> CGImage?) async throws -> Capture {
        let one = Unread(isAside: isAside)
        unread.append(one)
        defer { unread.removeAll { $0.id == one.id } }
        guard let image = try await open() else { throw Capture.Problem.cantOpen }
        let picture = await Unread.Picture(image)
        if let place = unread.firstIndex(where: { $0.id == one.id }) { unread[place].picture = picture }
        var capture = try await Capture.read(image, screenshot: screenshot)
        capture.isNew = !captures.isEmpty || waiting?.id != one.id
        return capture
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
        cleaningLast = true
        defer { cleaningLast = false }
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
            captures.append(try await read(screenshot: last.localIdentifier) {
                if case .image(let image) = await Screenshots.open(last, fromCloud: true) { image } else { nil }
            })
        } catch {
            fail(error)
        }
        return nil
    }

    /// What came through the share menu. The ones that were already seen clean there
    /// just go on the wall, in the first place. One that has to be read is on screen
    /// meanwhile, but not over an open post, and it's given back to be opened.
    /// Each one leaves the inbox once it's saved.
    func collect(in store: ModelContext, onWall: Bool = true) async -> Post? {
        guard !collecting else { return nil }
        collecting = true
        defer { collecting = false }
        var newest: Post?
        for arrival in Inbox.arrivals() {
            do {
                switch arrival {
                case .ready(let item, let place):
                    _ = try store.keep(Post(item))
                    Inbox.remove(place)
                case .unread(let data, let place):
                    newest = try store.keep(Post(try await read(data, from: place, isAside: !onWall)))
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
    private func read(_ data: Data, from place: URL, isAside: Bool) async throws -> Capture {
        guard Inbox.canTry(place) else {
            Inbox.remove(place)
            throw Capture.Problem.cantRead
        }
        do {
            return try await read(isAside: isAside) { CGImage.decode(data) }
        } catch {
            if case Capture.Problem.noAnswer = error { Inbox.forgive(place) } else { Inbox.remove(place) }
            throw error
        }
    }

    private func fail(_ error: any Error) {
        print("Adding: adding a screenshot failed: \(error)")
        problem = (error as? Capture.Problem ?? .cantRead).message
    }
}
