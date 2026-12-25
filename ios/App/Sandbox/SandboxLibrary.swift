#if APP_SANDBOX
import Foundation
import Photos   // Only for Apple's plain lists of values. They touch nothing.
import Synchronization

/// The invented Photos: what's in it, who may see it and what has been done to
/// it. The types with Apple's names (`SandboxPhotos.swift`) read and change this.
nonisolated enum SandboxLibrary {
    struct Photo: Sendable {
        let id: String
        let capture: SandboxCapture
        let date: Date
        var isScreenshot = true
        /// Only in iCloud: it isn't on the iPhone until it's downloaded.
        var isInCloud = false
    }

    struct State: Sendable {
        /// Newest first.
        var photos: [Photo] = []
        var access = PHAuthorizationStatus.notDetermined
        var deleted: [String] = [], downloaded: [String] = []
        /// How many times a picture has been opened, by its name.
        var opened: [String: Int] = [:]
    }

    private static let state = Mutex(State())

    static func read<Answer: Sendable>(_ body: (State) -> Answer) -> Answer { state.withLock { body($0) } }

    static func change(_ body: @Sendable (inout State) -> Void) {
        state.withLock { body(&$0) }
        Task { @MainActor in SandboxWorld.refresh() }
    }

    /// What the app may see: with access to some photos, only the oldest five.
    static var visible: [Photo] {
        read { state in
            switch state.access {
            case .authorized: state.photos
            case .limited: Array(state.photos.filter { $0.isScreenshot && !$0.isInCloud }.suffix(5))
            default: []
            }
        }
    }

    /// The bytes of a picture, or nil if it's only in iCloud and nobody asked to download it.
    static func open(_ id: String, fromCloud: Bool) -> (data: Data?, isInCloud: Bool) {
        guard let photo = read({ $0.photos.first { $0.id == id } }) else { return (nil, false) }
        if photo.isInCloud, !fromCloud { return (nil, true) }
        change { state in
            state.opened[id, default: 0] += 1
            if photo.isInCloud, !state.downloaded.contains(id) { state.downloaded.append(id) }
        }
        return (photo.capture.file(), photo.isInCloud)
    }
}
#endif
