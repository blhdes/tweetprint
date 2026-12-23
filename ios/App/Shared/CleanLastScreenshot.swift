import AppIntents

/// For the Action button, Control Center, Siri and Shortcuts: opens the app
/// with the last screenshot already turned into an image.
struct CleanLastScreenshot: AppIntent {
    static let title: LocalizedStringResource = "Clean the last screenshot"
    static let description = IntentDescription("Turns the tweet in your last screenshot into a clean image.")
    static let supportedModes: IntentModes = .foreground(.immediate)

    @MainActor func perform() async throws -> some IntentResult {
        Errand.shared.cleanLast = true
        return .result()
    }
}

/// What the app was asked to do from outside. The wall does it and clears it.
@Observable final class Errand {
    static let shared = Errand()
    var cleanLast = false
}
