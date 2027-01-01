//
//  Steps.swift
//
//  The ways in and out of each screen of Postprint.
//

import XCTest

extension SandboxCase {
    // MARK: - The wall and a post

    /// The main button: «Añadir captura», or «Elegir una captura» the first time.
    var plus: XCUIElement { app.buttons.matching(NSPredicate(format: "label IN %@", [t("Add screenshot"), t("Pick a screenshot")])).firstMatch }
    /// The last screenshot, waiting on the wall.
    var waiting: XCUIElement { app.buttons[t("Clean the last screenshot")].firstMatch }
    var back: XCUIElement { app.buttons[t("Back")].firstMatch }

    func waitForWall(within seconds: TimeInterval = 15) throws { try need(plus, "the wall", within: seconds) }

    /// The app opens on the wall. From there, the post with these words.
    func openFromWall(_ text: String) throws {
        try waitForWall()
        try settled(plus, "the wall")
        try tap(tile(text), "«\(text.prefix(30))»")
        try waitForPost(text)
    }

    /// The posts of the wall that are on screen, in order, by their words.
    func onScreen() -> [String] { Array(tiles().prefix(8).map(\.words)) }

    /// Their words and their places, read in one go.
    func tiles() -> [(words: String, frame: CGRect)] {
        guard let wall = try? app.scrollViews.firstMatch.snapshot() else { return [] }
        func buttons(in element: any XCUIElementSnapshot) -> [(words: String, frame: CGRect)] { element.elementType == .button ? [(element.label, element.frame)] : element.children.flatMap(buttons) }
        return buttons(in: wall)
    }

    /// How many go side by side: 1, 2, 3 or 5. By how wide they are.
    func columns() -> Int { tiles().first.map { Int(screenSize.width / max(1, $0.frame.width)) } ?? 0 }

    /// A post full screen. With `text`, that one.
    func waitForPost(_ text: String? = nil, within seconds: TimeInterval = 15) throws {
        step = "waiting for a post to open"
        let screen = CGRect(origin: .zero, size: screenSize)
        // First that it's the right one, and that its button is in its place. Xcode takes
        // it for a failure to ask if a button can be tapped while its screen is leaving,
        // or for one of several while they change: the words are read in one go.
        guard time(upTo: seconds, until: {
            (text == nil || wordsInFront().map { wordsOnly($0) == wordsOnly(text!) } ?? false) && back.exists && screen.contains(back.frame) && back.isHittable
        }) != nil else {
            throw lost(text.map { "«\($0.prefix(40))» never opened" } ?? "No post opened")
        }
    }

    /// What the image in front says, read in one go.
    private func wordsInFront() -> String? {
        let middle = screenSize.width / 2
        return (try? screen())?.first { $0.type == .button && $0.frame.minX < middle && $0.frame.maxX > middle && $0.frame.height > 300 }?.label
    }

    /// The image in front, of the three styles side by side.
    func shown() -> XCUIElement? {
        let middle = screenSize.width / 2
        return app.scrollViews.buttons.allElementsBoundByIndex.first { $0.frame.minX < middle && $0.frame.maxX > middle && $0.frame.height > 300 }
    }

    func backToWall() throws {
        try tap(back, "the arrow back")
        try waitForWall()
        try settled(plus, "the wall")
    }

    /// A post on the wall, by its words. The ones with only a photo are called «Foto».
    func tile(_ text: String) -> XCUIElement {
        // As it's read, lines included: the first words are enough.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", String(text.prefix(18)))).firstMatch
    }

    // MARK: - One phrase of a long post

    /// From the wall, by the words that it shows now.
    func openLong(_ words: String) throws {
        let post = tile(words)
        if !post.isHittable { try reveal(post, "the long post") }
        try tap(post, "the long post")
        try waitForPost(words)
    }

    var phraseButton: XCUIElement { app.buttons[t("Phrase")].firstMatch }

    func choosePhrase() throws {
        try tap(phraseButton, "«Frase»")
        try need(app.staticTexts[t("Tap a sentence, or drag across the words.")].firstMatch, "all the words")
        rest(0.6)
    }

    /// The one with these words, among all that can be chosen.
    func sentence(_ words: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch }

    // MARK: - Adding

    /// Chooses an invented screenshot with the main button.
    func choose(_ id: String) throws {
        try tap(plus, "the button to add")
        let row = app.buttons["sandbox.pick.\(id)"].firstMatch
        try need(app.buttons["sandbox.pick.\(Pretend.short.id)"].firstMatch, "the invented screenshots")
        if !row.exists || !row.isHittable { try reveal(row, "«\(id)»") }
        try tap(row, "«\(id)»")
    }

    /// Chooses one and waits for it to be clean on screen. Gives back the seconds it took.
    @discardableResult
    func add(_ capture: Pretend.Capture, within seconds: TimeInterval = 90) throws -> TimeInterval {
        let before = try now().world
        try choose(capture.id)
        let start = Date()
        step = "waiting for «\(capture.id)» to be read"
        let after = try now(within: seconds) { state in
            state.world.posts.first.map { $0.handle == capture.handle } == true && (state.world.postCount > before.postCount || state.world.opened[capture.id] != before.opened[capture.id])
                && back.exists && back.isHittable
        }
        let took = Date().timeIntervalSince(start)
        guard after.world.postCount > 0, back.exists else { throw lost("«\(capture.id)» never got to the wall") }
        // The animation goes away once the post is under it.
        try waitForPost(within: 5)
        return took
    }

    // MARK: - Searching among the screenshots

    /// Settings → «Find posts in my screenshots», from the wall.
    func startSearch() throws {
        try openSettings()
        // Without posts, the wall has the same button behind.
        let buttons = app.buttons.matching(NSPredicate(format: "label == %@", t("Find posts in my screenshots")))
        for _ in 0..<10 {
            step = "looking for the button of the search"
            if let button = buttons.allElementsBoundByIndex.last(where: \.isHittable) { return button.tap() }
            // With large text it's further down.
            try drag(from: CGPoint(x: 0.5, y: 0.75), to: CGPoint(x: 0.5, y: 0.4), hold: 0.2)
        }
        throw lost("The button of the search can't be tapped")
    }

    /// «12 de 22»: how many it has looked at. Nil when it isn't looking.
    func counter() -> (checked: Int, total: Int)? {
        let ending = t("%lld of %lld. Nothing leaves this iPhone.").components(separatedBy: ". ").last ?? ""
        let line = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@ AND label MATCHES %@", ending, "^[0-9.]+ .*")).firstMatch
        guard line.exists else { return nil }
        let numbers = line.label.replacing(".", with: "").matches(of: #/\d+/#).compactMap { Int($0.output) }
        return numbers.count == 2 ? (numbers[0], numbers[1]) : nil
    }

    var stopButton: XCUIElement { app.buttons[t("Stop")].firstMatch }

    func waitForSearchToEnd(within seconds: TimeInterval = 180) throws {
        step = "waiting for the search to end"
        guard time(upTo: 10, until: { stopButton.exists || sees(t("Tap the ones you don't want.")) || sees(t("No new posts in your screenshots")) }) != nil else { throw lost("The search never started") }
        guard time(upTo: seconds, until: { !stopButton.exists }) != nil else { throw lost("The search didn't end in \(Int(seconds)) seconds") }
    }

    /// How many the button «Save» says.
    func toSave() -> Int? {
        let start = t("Save %lld").replacingOccurrences(of: "%lld", with: "")
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
        return button.exists ? Int(button.label.dropFirst(start.count).filter(\.isNumber)) : nil
    }

    // MARK: - Settings and sharing

    func openSettings() throws {
        try tap(app.buttons[t("Settings")].firstMatch, "Settings")
        try need(app.staticTexts[t("Font")].firstMatch, "the app's Settings")
        rest(0.6)
    }

    /// Closes a sheet of the app by pulling it down. Each one has its own height, and
    /// one that was scrolled goes up first, so it's tried from several places.
    func closeSheet(_ what: String, from top: CGFloat? = nil, until isClosed: () -> Bool) throws {
        for start in [top, 0.12, 0.17, 0.25, 0.12, 0.4].compactMap(\.self) where !isClosed() {
            step = "closing \(what)"
            try drag(from: CGPoint(x: 0.5, y: min(max(start, 0.08), 0.85)), to: CGPoint(x: 0.5, y: 0.97), speed: 1_500, hold: 0)
            rest(0.9)
        }
        guard isClosed() else { throw lost("\(what) doesn't close") }
    }

    func closeSettings() throws {
        try closeSheet("Settings") { !app.staticTexts[t("Font")].exists }
        try waitForWall()
        try settled(plus, "the wall")
    }

    /// One of the three small images of the menu to share, and one of the dots over a post.
    func small(_ style: String) -> XCUIElement { app.buttons["share.style.\(style)"].firstMatch }
    func dot(_ style: String) -> XCUIElement { app.buttons["post.style.\(style)"].firstMatch }

    /// The menu to share starts just over the three small images.
    func closeShare() throws {
        let top = (small("classic").frame.minY - 14) / screenSize.height
        try closeSheet("the menu to share", from: top) { !row(t("Portrait")).exists }
        try waitForPost()
    }

    /// A row of the menu to share: its name goes before its size.
    func row(_ name: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch }

    /// Taps a row and gives back what the invented menu says of its file.
    func file(of name: String, _ id: String, as picture: String? = nil, within seconds: TimeInterval = 30) throws -> String {
        let row = row(name)
        if !row.isHittable { try reveal(row, "«\(name)»") }
        try tap(row, "«\(name)»")
        let title = try need(app.staticTexts["sandbox.share.title"].firstMatch, "the file of «\(name)»", within: seconds)
        rest(0.8)
        snap(id, "file-\(picture ?? name)")
        let said = title.label
        try tap(app.buttons["sandbox.share.close"].firstMatch, "closing the invented menu")
        _ = time(upTo: 5) { !title.exists }
        rest(0.6)
        return said
    }

    /// Goes to the next or the previous style.
    func swipeStyle(forward: Bool = true) throws {
        let (from, to) = forward ? (0.85, 0.15) : (0.15, 0.85)
        try drag(from: CGPoint(x: from, y: 0.5), to: CGPoint(x: to, y: 0.5), speed: 1_200, hold: 0)
        rest(0.9)
    }

    /// Opens what iOS shows with a long press on a post of the wall.
    func openMenu(of text: String) throws {
        let post = tile(text)
        try need(post, "«\(text.prefix(30))» on the wall")
        step = "pressing «\(text.prefix(30))»"
        try stayInFront()
        post.press(forDuration: 1)
        try need(app.buttons[t("Select several")].firstMatch, "the menu of a post")
        rest(0.4)
    }

    // MARK: - Colors

    /// The letters of a light screenshot, and the same ones while it's being read: dimmed.
    private var letters: [Int] { [15, 20, 25] }
    private var dimmed: [Int] { [171, 173, 174] }

    /// A screenshot that's being read covers all the screen, but for the buttons at the foot.
    func isWaiting() -> Bool {
        let upper = CGRect(x: 0, y: 60, width: screenSize.width, height: screenSize.height * 0.45)
        return dots(of: dimmed, in: upper) > 1_500 && dots(of: letters, in: upper) < 50
    }

    /// How much of the iPhone's own clock and battery can be seen, in light mode.
    func clock() -> Int { dots(of: [0, 0, 0], in: CGRect(x: 0, y: 0, width: screenSize.width, height: 46)) }

    /// How many dots of the screen, or of a part of it, are of this color, more or less.
    func dots(of color: [Int], in place: CGRect? = nil) -> Int {
        let picture = XCUIScreen.main.screenshot().image
        let part = place.map { CGRect(x: $0.minX * picture.scale, y: $0.minY * picture.scale, width: $0.width * picture.scale, height: $0.height * picture.scale) }
        guard let whole = picture.cgImage, let image = part.map(whole.cropping(to:)) ?? whole else { return 0 }
        let width = image.width, height = image.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let context = CGContext(data: &bytes, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        var found = 0
        for start in stride(from: 0, to: bytes.count, by: 4) {
            let (r, g, b) = (Int(bytes[start]) - color[0], Int(bytes[start + 1]) - color[1], Int(bytes[start + 2]) - color[2])
            if r * r + g * g + b * b < 900 { found += 1 }
        }
        return found
    }
}
