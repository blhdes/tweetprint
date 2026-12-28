#if APP_SANDBOX
import Foundation
import Synchronization
import UIKit
import UniformTypeIdentifiers
import Vision

// The rest of what Postprint asks iOS for, with Apple's names (see
// `SandboxPhotos.swift` for why it works).

// MARK: - The folder it shares with the widget and the share menu

// The real one belongs to the real app, and the test app has no key to it. This
// one is inside its own data. `@nonobjc`, so it isn't taken for a second
// version of Apple's.
extension FileManager {
    @nonobjc nonisolated func containerURL(forSecurityApplicationGroupIdentifier group: String) -> URL? {
        .applicationSupportDirectory.appending(path: "shared")
    }
}

// MARK: - The clipboard

/// Nothing gets out: it only says what would be in it.
@MainActor final class UIPasteboard {
    static let general = UIPasteboard()
    private init() {}

    func setData(_ data: Data, forPasteboardType type: String) {
        let size = UIImage(data: data).map { "\(Int($0.size.width * $0.scale)) × \(Int($0.size.height * $0.scale))" } ?? "?"
        SandboxWorld.note { $0.copied = "\(type) · \(size)" }
    }
}

// MARK: - The iPhone

/// What the app asks of the iPhone itself: keeping the screen on while it
/// searches, and opening Settings, that here is only written down.
@MainActor final class UIApplication {
    static let shared = UIApplication()
    var connectedScenes: Set<UIScene> { UIKit.UIApplication.shared.connectedScenes }
    private init() {}

    var isIdleTimerDisabled: Bool {
        get { UIKit.UIApplication.shared.isIdleTimerDisabled }
        set {
            UIKit.UIApplication.shared.isIdleTimerDisabled = newValue
            SandboxWorld.note {
                $0.staysAwake = newValue
                if newValue { $0.timesAwake += 1 }
            }
        }
    }

    /// Empty, so nothing opens. The app only asks for it when the button is tapped.
    static var openSettingsURLString: String {
        SandboxWorld.note { $0.settingsAsked += 1 }
        return ""
    }

    static let didEnterBackgroundNotification = UIKit.UIApplication.didEnterBackgroundNotification
    static let willEnterForegroundNotification = UIKit.UIApplication.willEnterForegroundNotification
}

// MARK: - Apple's text reader

/// The reading is Apple's, the real one. The robot can ask for it to take
/// longer, as it does the first time after installing the app.
nonisolated final class VNImageRequestHandler {
    private struct Wait { var seconds = 0.0, times = 0 }
    private static let wait = Mutex(Wait())

    /// The next `times` pictures take `seconds` more each.
    static func slowDown(by seconds: Double, times: Int) { wait.withLock { $0 = Wait(seconds: seconds, times: times) } }

    private let real: Vision.VNImageRequestHandler
    /// Not the little drawings with which the app gets the reader ready.
    private let isScreenshot: Bool, size: String
    private static let readings = Mutex(0)

    init(cgImage: CGImage) {
        real = Vision.VNImageRequestHandler(cgImage: cgImage)
        isScreenshot = cgImage.width > 1000
        size = "\(cgImage.width) × \(cgImage.height)"
    }

    func perform(_ requests: [VNRequest]) throws {
        let seconds = !isScreenshot ? 0 : Self.wait.withLock { wait in
            guard wait.times > 0 else { return 0 }
            wait.times -= 1
            return wait.seconds
        }
        if seconds > 0 { Thread.sleep(forTimeInterval: seconds) }
        #if targetEnvironment(macCatalyst)
        // The Mac checks: when the Mac's memory is full, its neural chip never
        // answers. On the iPhone nothing changes.
        for request in requests {
            for (stage, devices) in try request.supportedComputeStageDevices {
                if let slow = devices.first(where: { if case .cpu = $0 { true } else { false } }) { request.setComputeDevice(slow, for: stage) }
            }
        }
        #endif
        // One that takes long, or never ends, is only seen here.
        let number = Self.readings.withLock { $0 += 1; return $0 }, start = Date()
        print("[sandbox] reading \(number), \(size): starts")
        defer { print("[sandbox] reading \(number) took \(String(format: "%.2f", Date().timeIntervalSince(start))) s, \(requests.first?.results?.count ?? -1) lines") }
        try real.perform(requests)
    }
}
#endif
