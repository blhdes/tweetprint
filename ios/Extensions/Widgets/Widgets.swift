import AppIntents
import SwiftUI
import WidgetKit

@main struct Widgets: WidgetBundle {
    var body: some Widget {
        TweetWidget()
        CleanControl()
    }
}

/// A saved tweet on the Home Screen or the Lock Screen, a different one every
/// few hours. Tapping it opens it in the app.
struct TweetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "agu.tweetprint.tweet", provider: Turns()) { TurnView(turn: $0) }
            .configurationDisplayName("Your wall")
            .description("One of your tweets, a different one every few hours.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
            .contentMarginsDisabled()
    }
}

struct Turn: TimelineEntry {
    enum Shown { case tweet(Shelf.Tweet), noneSaved, noneFits }
    let date: Date
    let shown: Shown
}

struct Turns: TimelineProvider {
    private static let hours = 4.0

    static func space(_ size: CGSize, _ family: WidgetFamily) -> WidgetTweet.Space {
        let isLockScreen = family == .accessoryRectangular
        // On the Lock Screen, just enough to not cut the accent of a capital.
        let side: CGFloat = isLockScreen ? 0 : 16, top: CGFloat = isLockScreen ? 3 : 16
        return WidgetTweet.Space(size: CGSize(width: size.width - 2 * side, height: size.height - 2 * top), isLockScreen: isLockScreen)
    }

    func placeholder(in context: Context) -> Turn { Turn(date: .now, shown: .tweet(Self.example)) }

    func getSnapshot(in context: Context, completion: @escaping (Turn) -> Void) {
        let tweets = fitting(context)
        completion(Turn(date: .now, shown: .tweet(tweets.first ?? Self.example)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Turn>) -> Void) {
        let tweets = fitting(context)
        guard !tweets.isEmpty else {
            // The app says when there is something new.
            let shown: Turn.Shown = Shelf.tweets().isEmpty ? .noneSaved : .noneFits
            return completion(Timeline(entries: [Turn(date: .now, shown: shown)], policy: .never))
        }
        // Counting the turns since a fixed day keeps them in order between updates.
        let length = Self.hours * 3600, now = Int(Date.now.timeIntervalSinceReferenceDate / length)
        let turns = (0..<6).map { i in
            Turn(date: Date(timeIntervalSinceReferenceDate: Double(now + i) * length), shown: .tweet(tweets[(now + i) % tweets.count]))
        }
        completion(Timeline(entries: turns, policy: .atEnd))
    }

    private func fitting(_ context: Context) -> [Shelf.Tweet] {
        let space = Self.space(context.displaySize, context.family), look = SavedLook().wrappedValue
        return Shelf.tweets().filter { WidgetTweet.fits($0, in: space, look: look) }
    }

    /// For the gallery, when nothing is saved yet.
    private static var example: Shelf.Tweet {
        Shelf.Tweet(text: String(localized: "Missing the train and not minding."), name: String(localized: "An example"), handle: String(localized: "example"), style: PostStyle.classic.rawValue, date: .distantPast)
    }
}

struct TurnView: View {
    let turn: Turn
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetFamily) private var family
    @SavedLook private var look

    private var dark: Bool {
        guard case .tweet(let tweet) = turn.shown else { return scheme == .dark }
        return tweet.dark ?? (scheme == .dark)
    }

    var body: some View {
        GeometryReader { area in
            let space = Turns.space(area.size, family)
            Group {
                switch turn.shown {
                case .tweet(let tweet):
                    WidgetTweet(tweet: tweet, space: space, dark: dark, look: look).widgetURL(Shelf.link(to: tweet.date))
                case .noneSaved: message("The tweets you save will show up here.")
                case .noneFits: message("None of your tweets fits whole in this size.")
                }
            }
            .frame(width: area.size.width, height: area.size.height)
        }
        .containerBackground(dark ? Color.black : .white, for: .widget)
    }

    private func message(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(family == .accessoryRectangular ? .caption : .callout.weight(.medium))
            .foregroundStyle(dark ? Color.white : .black)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(family == .accessoryRectangular ? 0 : 16)
    }
}

/// The button for Control Center and the Lock Screen.
struct CleanControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "agu.tweetprint.clean") {
            ControlWidgetButton(action: CleanLastScreenshot()) {
                Label("Clean the last screenshot", systemImage: "quote.opening")
            }
        }
        .displayName("Clean the last screenshot")
        .description("Turns the tweet in your last screenshot into a clean image.")
    }
}
