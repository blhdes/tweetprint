import UIKit

/// Writes down each time a screen is closed, and what asked for it: with «Gestures» in
/// the line it was a finger. Settings once closed halfway through a check, and it took 36
/// tries to find out that somebody had touched the iPhone.
enum SandboxDismissals {
    static func start() {
        guard let old = class_getInstanceMethod(UIViewController.self, #selector(UIViewController.dismiss(animated:completion:))),
              let new = class_getInstanceMethod(UIViewController.self, #selector(UIViewController.sandboxDismiss(animated:completion:))) else { return }
        method_exchangeImplementations(old, new)
    }
}

private extension UIViewController {
    @objc func sandboxDismiss(animated: Bool, completion: (() -> Void)?) {
        // Each line of the stack: its number, the program and the place.
        let programs = Thread.callStackSymbols.dropFirst(2).compactMap { $0.split(separator: " ").dropFirst().first.map(String.init) }
        let steps = programs.enumerated().filter { $0.offset == 0 || programs[$0.offset - 1] != $0.element }.map(\.element)
        print("[sandbox] closing \(presentedViewController == nil ? "nothing" : "a screen"), asked by \(steps.joined(separator: " < "))")
        sandboxDismiss(animated: animated, completion: completion)
    }
}
