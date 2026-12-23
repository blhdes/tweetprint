import AppIntents

struct Shortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CleanLastScreenshot(),
            phrases: ["Clean the last screenshot with \(.applicationName)", "Clean my screenshot with \(.applicationName)"],
            shortTitle: "Clean the last screenshot", systemImageName: "quote.opening")
    }
}
