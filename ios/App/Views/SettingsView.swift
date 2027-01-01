import SwiftUI

/// The font, the size of the text and the color of hashtags and mentions, seen on a real
/// sentence.
struct SettingsView: View {
    let findTweets: () -> Void

    @AppStorage(Ink.key, store: .group) private var hex = ""
    @AppStorage(FontChoice.key, store: .group) private var font = FontChoice.original
    @AppStorage(TextSize.key, store: .group) private var size = TextSize.medium
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric private var nameSize: CGFloat = 19

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                ZStack(alignment: .topLeading) {
                    // It leaves room for the large one, so nothing moves when it changes.
                    sentence(.large).hidden()
                    sentence(size)
                }
                fonts
                sizes
                colors
                Button(action: findTweets) {
                    Text("Find posts in my screenshots").fontWeight(.semibold).frame(minHeight: 44).contentShape(.rect)
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 28)
        }
        .buttonStyle(.plain)
        .presentationDetents([.height(772), .large])
    }

    /// As big as in a short post in Classic, on an iPhone 400 points wide.
    private func sentence(_ size: TextSize) -> some View {
        Text(Ink.paint(String(localized: "Missing the train and not minding. #friday with @example"), Ink(hex), dark: scheme == .dark))
            .font(Font(font.or(.sanFrancisco).font(PostStyle.classic.maxSize * size.scale * 4, .regular)))
            .fixedSize(horizontal: false, vertical: true)
    }

    private var fonts: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Font").foregroundStyle(Color.quiet)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: textSize.isAccessibilitySize ? 1 : 2), spacing: 0) {
                ForEach(FontChoice.allCases) { choice in
                    Button { font = choice } label: {
                        Text(verbatim: choice.title)
                            .font(Font(choice.or(.sanFrancisco).font(nameSize, font == choice ? .bold : .regular)))
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .accessibilityAddTraits(font == choice ? .isSelected : [])
                }
            }
            Text("Mono keeps its own font.").font(.footnote).foregroundStyle(Color.quiet)
        }
    }

    private var sizes: some View {
        let row = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: 20))
        return VStack(alignment: .leading, spacing: 4) {
            Text("Text size").foregroundStyle(Color.quiet)
            row {
                ForEach(TextSize.allCases) { choice in
                    Button { size = choice } label: {
                        Text(choice.title)
                            .fontWeight(size == choice ? .semibold : .regular)
                            .foregroundStyle(size == choice ? Color.primary : .quiet)
                            .frame(minHeight: 44)
                            .contentShape(.rect)
                    }
                    .accessibilityAddTraits(size == choice ? .isSelected : [])
                }
            }
        }
    }

    private var colors: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Color of hashtags and mentions").foregroundStyle(Color.quiet)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                ForEach(Ink.palette, id: \.hex) { ink in swatch(ink.hex, ink.name) }
            }
            ColorPicker("Your own color", selection: Binding(
                get: { Ink(hex)?.color(dark: scheme == .dark) ?? .primary },
                set: { hex = $0.hexString }
            ), supportsOpacity: false)
            Button { hex = "" } label: {
                Text("No color").fontWeight(hex.isEmpty ? .bold : .regular).frame(minHeight: 44).contentShape(.rect)
            }
            .accessibilityAddTraits(hex.isEmpty ? .isSelected : [])
        }
    }

    private func swatch(_ value: String, _ name: LocalizedStringKey) -> some View {
        Button { hex = value } label: {
            Circle()
                .fill(Ink(value)?.color(dark: scheme == .dark) ?? .clear)
                .frame(width: 34, height: 34)
                .overlay { Circle().stroke(.primary, lineWidth: hex == value ? 2 : 0).padding(-4) }
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
        }
        .accessibilityLabel(Text(name))
        .accessibilityAddTraits(hex == value ? .isSelected : [])
    }
}
