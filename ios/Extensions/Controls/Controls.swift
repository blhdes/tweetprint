import AppIntents
import SwiftUI
import WidgetKit

@main struct Controls: WidgetBundle {
    var body: some Widget { CleanControl() }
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
