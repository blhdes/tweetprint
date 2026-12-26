#if APP_SANDBOX
import UIKit

/// The test app's own windows, on top of the app's: one line that only the robot
/// reads, and the questions iOS would ask before giving access or deleting.
@MainActor
enum SandboxScreen {
    private static var scene: UIWindowScene?
    private static var line: UIWindow?
    private static var question: UIWindow?
    private static var covering: UIWindow?
    private static var world = "null"
    /// Light or dark, as the robot asked for it. Nil: as the iPhone is.
    private static var wanted: UIUserInterfaceStyle?
    /// Waiting for the first window: asked before there was one.
    private static var waiting: [(UIWindowScene) -> Void] = []

    static func start(look: String?) {
        NotificationCenter.default.addObserver(forName: UIScene.didActivateNotification, object: nil, queue: .main) { note in
            let scene = note.object as? UIWindowScene
            MainActor.assumeIsolated { attach(to: scene, look: look) }
        }
    }

    private static func attach(to scene: UIWindowScene?, look: String?) {
        guard let scene, self.scene == nil else { return }
        self.scene = scene
        // Only this app: the iPhone's own light or dark mode stays as it is.
        if let look { turn(dark: look == "dark") }
        // One point in the corner, so it covers nothing and takes no taps.
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 1, height: 1)
        window.windowLevel = .alert + 1
        let controller = UIViewController()
        controller.view.backgroundColor = .clear
        controller.view.isAccessibilityElement = true
        controller.view.accessibilityTraits = .staticText
        controller.view.accessibilityIdentifier = "sandbox.state"
        window.rootViewController = controller
        window.isHidden = false
        line = window
        // How the app really looks, so the robot can tell that the order worked.
        controller.registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitPreferredContentSizeCategory.self]) { (_: UIViewController, _) in
            keepLook()
            write()
        }
        write()
        waiting.forEach { $0(scene) }
        waiting = []
    }

    /// Light or dark while the app is open, as if someone changed it in Settings.
    static func turn(dark: Bool) {
        wanted = dark ? .dark : .light
        scene?.traitOverrides.userInterfaceStyle = dark ? .dark : .light
    }

    /// A screen that can choose its own light or dark (`preferredColorScheme`) gives
    /// it back to the iPhone when it closes, and takes the robot's away with it.
    private static func keepLook() {
        guard let scene, let wanted else { return }
        let isSet = scene.traitOverrides.contains(UITraitUserInterfaceStyle.self)
        let now = isSet ? scene.traitOverrides.userInterfaceStyle : .unspecified
        guard now == .unspecified else { return }
        scene.traitOverrides.userInterfaceStyle = wanted
    }

    /// Another screen over the whole app, once the app has been on screen for a
    /// moment. It gets what closes it.
    static func cover(_ make: @escaping (_ close: @escaping () -> Void) -> UIViewController) {
        whenReady { scene in
            Task {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                let window = UIWindow(windowScene: scene)
                window.windowLevel = .normal + 1
                window.rootViewController = make {
                    covering?.isHidden = true
                    covering = nil
                    SandboxWorld.refresh()
                }
                window.isHidden = false
                covering = window
            }
        }
    }

    // MARK: - The line the robot reads

    /// The invented data as it is now. Call it after every change.
    static func show(_ report: some Encodable) {
        guard let text = json(report) else { return }
        world = text
        write()
    }

    private struct Looks: Encodable { let isDark: Bool, textSize: String }

    static func write() {
        guard let controller = line?.rootViewController else { return }
        let traits = controller.traitCollection
        let looks = Looks(isDark: traits.userInterfaceStyle == .dark, textSize: traits.preferredContentSizeCategory.rawValue)
        guard let senses = json(SandboxSenses.notes), let looks = json(looks) else { return }
        controller.view.accessibilityLabel = "{\"world\":\(world),\"senses\":\(senses),\"looks\":\(looks)}"
    }

    private static func json(_ thing: some Encodable) -> String? {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .sortedKeys
            return String(decoding: try encoder.encode(thing), as: UTF8.self)
        } catch {
            print("[sandbox] couldn't write the line for the robot: \(error)")
            return nil
        }
    }

    // MARK: - iOS's questions

    struct Option<Answer: Sendable> {
        /// As iOS words it, and what the robot calls it: «sandbox.delete.allow».
        let label: String, identifier: String
        var style = UIAlertAction.Style.default
        let answer: Answer
    }

    /// A stand-in for one of iOS's own questions. A cancel button goes last.
    static func ask<Answer: Sendable>(_ title: String, _ options: [Option<Answer>]) async -> Answer {
        await withCheckedContinuation { continuation in
            let alert = UIAlertController(title: title, message: "Datos inventados. Los tuyos no se tocan.", preferredStyle: .alert)
            for option in options {
                let action = UIAlertAction(title: option.label, style: option.style) { _ in
                    question?.isHidden = true
                    question = nil
                    continuation.resume(returning: option.answer)
                }
                action.accessibilityIdentifier = option.identifier
                alert.addAction(action)
            }
            whenReady { scene in
                let window = UIWindow(windowScene: scene)
                window.windowLevel = .alert + 2
                window.rootViewController = UIViewController()
                window.isHidden = false
                question = window
                window.rootViewController?.present(alert, animated: true)
            }
        }
    }

    private static func whenReady(_ body: @escaping (UIWindowScene) -> Void) {
        if let scene { body(scene) } else { waiting.append(body) }
    }
}
#endif
