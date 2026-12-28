import AppIntents
import SwiftUI
import WidgetKit

@main struct Widgets: WidgetBundle {
    var body: some Widget {
        TweetWidget()
        CleanControl()
    }
}

/// A saved tweet on the Home Screen, a different one every half hour. Tapping it
/// opens it in the app. On the Lock Screen it looked too plain: not for now.
struct TweetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "agu.postprint.post", provider: Turns()) { TurnView(turn: $0) }
            .configurationDisplayName("Your wall")
            .description("One of your posts, a different one every half hour.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
            .contentMarginsDisabled()
    }
}

struct Turn: TimelineEntry {
    enum Shown { case tweet(Shelf.Tweet), noneSaved, noneFits }
    let date: Date
    let shown: Shown
}

struct Turns: TimelineProvider {
    /// Seconds.
    private static let length = 1800.0
    /// Half a day at once: iOS only lets a widget ask for more a few dozen times a day.
    private static let ahead = 24

    static func space(_ size: CGSize) -> WidgetTweet.Space {
        WidgetTweet.Space(size: CGSize(width: size.width - 32, height: size.height - 32))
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
        let now = Int(Date.now.timeIntervalSinceReferenceDate / Self.length)
        let turns = (0..<Self.ahead).map { i in
            Turn(date: Date(timeIntervalSinceReferenceDate: Double(now + i) * Self.length), shown: .tweet(tweets[(now + i) % tweets.count]))
        }
        completion(Timeline(entries: turns, policy: .atEnd))
    }

    private func fitting(_ context: Context) -> [Shelf.Tweet] {
        let space = Self.space(context.displaySize), look = SavedLook().wrappedValue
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
    @SavedLook private var look

    private var dark: Bool {
        guard case .tweet(let tweet) = turn.shown else { return scheme == .dark }
        return tweet.dark ?? (scheme == .dark)
    }

    var body: some View {
        GeometryReader { area in
            let space = Turns.space(area.size)
            Group {
                switch turn.shown {
                case .tweet(let tweet):
                    WidgetTweet(tweet: tweet, space: space, dark: dark, look: look).widgetURL(Shelf.link(to: tweet.date))
                case .noneSaved: message("The posts you save will show up here.")
                case .noneFits: message("None of your posts fits whole in this size.")
                }
            }
            .frame(width: area.size.width, height: area.size.height)
        }
        .containerBackground(dark ? Color.black : .white, for: .widget)
    }

    private func message(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.callout.weight(.medium))
            .foregroundStyle(dark ? Color.white : .black)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(16)
    }
}

/// The button for Control Center and the Lock Screen.
struct CleanControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "agu.postprint.clean") {
            ControlWidgetButton(action: CleanLastScreenshot()) {
                Label("Clean the last screenshot", systemImage: "quote.opening")
            }
        }
        .displayName("Clean the last screenshot")
        .description("Turns the post in your last screenshot into a clean image.")
    }
}
