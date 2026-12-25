#if APP_SANDBOX
import Accessibility
import UIKit

// What the app says with VoiceOver and when it makes the iPhone vibrate. It all
// still happens; the test app also writes it down, because the robot can't hear
// or feel, and a message is only on screen for a moment.
//
// These have the same names as Apple's. Swift picks a type of the app over an
// imported one, so the app's code uses them without changing a line. SwiftUI's
// `.sensoryFeedback` doesn't go through here: its vibrations aren't written down.

/// The last messages and vibrations, for the line the robot reads.
@MainActor
enum SandboxSenses {
    struct Notes: Encodable {
        /// The latest ones, oldest first, and how many there have been in all.
        var said: [String] = [], saidCount = 0
        var felt: [String] = [], feltCount = 0
    }

    private(set) static var notes = Notes()

    static func said(_ message: String) {
        notes.said = (notes.said + [message]).suffix(12)
        notes.saidCount += 1
        SandboxScreen.write()
    }

    static func felt(_ vibration: String) {
        notes.felt = (notes.felt + [vibration]).suffix(24)
        notes.feltCount += 1
        SandboxScreen.write()
    }
}

// MARK: - VoiceOver

@MainActor
enum AccessibilityNotification {
    @MainActor
    struct Announcement {
        private let text: AttributedString
        init(_ text: AttributedString) { self.text = text }
        init(_ text: String) { self.text = AttributedString(text) }
        init(_ text: LocalizedStringResource) { self.text = AttributedString(localized: text) }

        func post() {
            Accessibility.AccessibilityNotification.Announcement(text).post()
            SandboxSenses.said(String(text.characters))
        }
    }

    // The others just go on.
    typealias LayoutChanged = Accessibility.AccessibilityNotification.LayoutChanged
    typealias ScreenChanged = Accessibility.AccessibilityNotification.ScreenChanged
    typealias PageScrolled = Accessibility.AccessibilityNotification.PageScrolled
}

// MARK: - Vibrations

@MainActor
final class UIImpactFeedbackGenerator {
    typealias FeedbackStyle = UIKit.UIImpactFeedbackGenerator.FeedbackStyle
    private let real: UIKit.UIImpactFeedbackGenerator
    private let name: String

    init(style: FeedbackStyle) {
        real = UIKit.UIImpactFeedbackGenerator(style: style)
        switch style {
        case .light: name = "light"
        case .medium: name = "medium"
        case .heavy: name = "heavy"
        case .soft: name = "soft"
        case .rigid: name = "rigid"
        @unknown default: name = "other"
        }
    }

    func prepare() { real.prepare() }

    func impactOccurred(intensity: CGFloat = 1) {
        real.impactOccurred(intensity: intensity)
        SandboxSenses.felt(name)
    }
}

@MainActor
final class UISelectionFeedbackGenerator {
    private let real = UIKit.UISelectionFeedbackGenerator()
    init() {}

    func prepare() { real.prepare() }

    func selectionChanged() {
        real.selectionChanged()
        SandboxSenses.felt("tick")
    }
}

@MainActor
final class UINotificationFeedbackGenerator {
    typealias FeedbackType = UIKit.UINotificationFeedbackGenerator.FeedbackType
    private let real = UIKit.UINotificationFeedbackGenerator()
    init() {}

    func prepare() { real.prepare() }

    func notificationOccurred(_ type: FeedbackType) {
        real.notificationOccurred(type)
        SandboxSenses.felt(type == .success ? "success" : type == .warning ? "warning" : "error")
    }
}
#endif
