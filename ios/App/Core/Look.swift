import SwiftUI

#if canImport(UIKit)
import UIKit
private typealias SystemFont = UIFont
#else
import AppKit
private typealias SystemFont = NSFont
#endif

/// The fonts to choose from in Settings. The Mono style always keeps its own.
nonisolated enum FontChoice: String, CaseIterable, Identifiable {
    static let key = "fontChoice"

    /// Each style as it was designed: San Francisco in Classic, Inter in Poster.
    case original
    case sanFrancisco, inter, newYork, rounded
    var id: Self { self }

    var title: String {
        switch self {
        case .original: String(localized: "Original")
        case .sanFrancisco: "San Francisco"
        case .inter: "Inter"
        case .newYork: "New York"
        case .rounded: "SF Rounded"
        }
    }

    /// The font to write with, in a style whose own font is `own`.
    func or(_ own: FontChoice) -> FontChoice { self == .original ? own : self }

    func font(_ size: CGFloat, _ weight: Typeface.Weight) -> CTFont {
        if self == .inter { return CTFontCreateWithName("Inter-\(weight.rawValue)" as CFString, size, nil) }
        let base = SystemFont.systemFont(ofSize: size, weight: weight.system)
        guard self == .newYork || self == .rounded,
              let design = base.fontDescriptor.withDesign(self == .newYork ? .serif : .rounded)
        else { return base as CTFont }
        #if canImport(UIKit)
        return UIFont(descriptor: design, size: size) as CTFont
        #else
        return (NSFont(descriptor: design, size: size) ?? base) as CTFont
        #endif
    }
}

nonisolated private extension Typeface.Weight {
    var system: SystemFont.Weight {
        switch self { case .regular: .regular; case .medium: .medium; case .semibold: .semibold; case .bold: .bold }
    }
}

/// How big the words of an image may get. Long posts are smaller already, and stay as they
/// are. From the design workshop: text size=0.8 small=0.65 large=1 reach=cap place=settings
/// control=steps
nonisolated enum TextSize: String, CaseIterable, Identifiable {
    case small, medium, large
    static let key = "textSize"
    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large"
        }
    }

    /// Of the biggest letter of each style.
    var scale: CGFloat { switch self { case .small: 0.65; case .medium: 0.8; case .large: 1 } }
}

/// What the person chose in Settings, for every image in the app.
nonisolated struct Look: Equatable {
    var ink: Ink?
    var font = FontChoice.original
    var size = TextSize.medium
}

/// Reads the choice and redraws the view when it changes.
@propertyWrapper struct SavedLook: DynamicProperty {
    @AppStorage(Ink.key, store: .group) private var hex = ""
    @AppStorage(FontChoice.key, store: .group) private var font = FontChoice.original
    @AppStorage(TextSize.key, store: .group) private var size = TextSize.medium

    var wrappedValue: Look { Look(ink: Ink(hex), font: font, size: size) }
}
