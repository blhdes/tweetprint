import PhotosUI
import SwiftUI

/// The first time there is nothing saved: what the app does, seen before it's read,
/// and the button to do it with a screenshot of one's own.
/// From the design workshop: home first=auto phrase=hello main=pick
struct Welcome: View {
    @Binding var picked: PhotosPickerItem?
    /// The first screenshot is on its way. The bar has its buttons then.
    let reading: Bool
    var underSettings = false
    let openSettings: () -> Void
    let findPosts: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 31

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Hi. Pick a screenshot of a post and see how it turns out.")
                .font(.system(size: size, weight: .semibold))
                .tracking(-0.02 * size)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.trailing, 48)
                .accessibilityAddTraits(.isHeader)
            // As big as fits: with large text, or on a small iPhone, less is left for it.
            GeometryReader { area in
                SampleCleaning(width: min(300, area.size.width, area.size.height / PageFormat.portrait.ratio))
                    .frame(width: area.size.width, height: area.size.height)
            }
            if !reading { buttons.away(while: underSettings) }
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, reading ? 84 : 8)
        .overlay(alignment: .topTrailing) {
            if !reading {
                Button(action: openSettings) {
                    Image(systemName: "gearshape").font(.title3.weight(.medium)).frame(width: 44, height: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Settings")
                .padding(.top, 16)
                .padding(.trailing, 14)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.overImage)
    }

    private var buttons: some View {
        VStack(spacing: 4) {
            PhotosPicker(selection: $picked, matching: .screenshots) {
                Text("Pick a screenshot").multilineTextAlignment(.center).frame(maxWidth: .infinity)
            }
            .buttonStyle(.solid)
            Button(action: findPosts) {
                Text("Find posts in my screenshots").fontWeight(.medium).multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 48).contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }
}

/// The main button of the front page, black over the images, or white in dark mode.
struct SolidButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .fontWeight(.semibold)
            .foregroundStyle(Color(.systemBackground))
            .padding(.horizontal, 20)
            .padding(.vertical, 6)
            .frame(minHeight: 50)
            .background(Color.primary, in: .capsule)
            .contentShape(.capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension ButtonStyle where Self == SolidButtonStyle {
    static var solid: SolidButtonStyle { SolidButtonStyle() }
}

extension View {
    /// Settings is made of glass, and a solid button under it showed through like a stain.
    func away(while covered: Bool) -> some View {
        opacity(covered ? 0 : 1).animation(.easeOut(duration: 0.2), value: covered)
    }

    /// Down and out of the screen, and back.
    func stepsAside(while going: Bool) -> some View {
        offset(y: going ? 90 : 0).opacity(going ? 0 : 1).animation(.easeOut(duration: 0.3), value: going)
    }
}
