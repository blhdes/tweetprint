import SwiftUI
import UIKit

extension View {
    /// Light or dark only for this screen, with the iPhone's clock over it. Nil follows
    /// the iPhone. `preferredColorScheme` changed the whole app while the post was open,
    /// and going back the wall could be seen turning from one to the other.
    /// For whole screens and sheets: from inside one, it changes all of it.
    func ownLook(dark: Bool?) -> some View {
        background { OwnLook(style: dark.map { $0 ? .dark : .light } ?? .unspecified).accessibilityHidden(true) }
    }
}

private struct OwnLook: UIViewControllerRepresentable {
    let style: UIUserInterfaceStyle

    func makeUIViewController(context: Context) -> Inside { Inside() }
    func updateUIViewController(_ inside: Inside, context: Context) { inside.style = style }

    /// SwiftUI has nothing for one screen. This one is inside it, and tells it.
    final class Inside: UIViewController {
        var style = UIUserInterfaceStyle.unspecified { didSet { tell() } }

        override func viewDidLoad() {
            super.viewDidLoad()
            view.isUserInteractionEnabled = false
        }

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            tell()
        }

        /// A sheet is only one by now.
        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            tell()
        }

        private func tell() {
            guard let parent else { return }
            if parent.overrideUserInterfaceStyle != style {
                parent.overrideUserInterfaceStyle = style
                parent.setNeedsStatusBarAppearanceUpdate()
            }
            // The glass of a sheet is around its screen, not in it: over a dark post it stayed
            // light, and nothing could be read on it.
            guard parent.presentingViewController != nil, let sheet = parent.presentationController else { return }
            if style == .unspecified { sheet.traitOverrides.remove(UITraitUserInterfaceStyle.self) } else { sheet.traitOverrides.userInterfaceStyle = style }
        }
    }
}
