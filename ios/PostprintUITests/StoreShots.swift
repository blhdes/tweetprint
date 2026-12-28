//
//  StoreShots.swift
//
//  The App Store screenshots. It isn't in Checks/ because it answers no box of the
//  list: scripts/device-test/device-test.sh shots runs it, and leaves them in
//  store/screenshots/raw/<language>/<shot>.png.
//
//  What shows is the wall of someone who has used the app for months, invented, with
//  its words in each language: App/Sandbox/SandboxStore.swift. There are more than go
//  up: which ones, in what order and with what words is chosen later (store/RELEASE.md).
//

import XCTest

final class StoreShots: SandboxCase {
    // The App Store's own names, one test each: a language that fails doesn't take the rest with it.
    func test_en_US() throws { try shoot("en-US", language: "en") }
    func test_es_ES() throws { try shoot("es-ES", language: "es") }
    func test_de_DE() throws { try shoot("de-DE", language: "de") }
    func test_fr_FR() throws { try shoot("fr-FR", language: "fr") }
    func test_it() throws { try shoot("it", language: "it") }
    func test_pt_BR() throws { try shoot("pt-BR", language: "pt-BR") }
    func test_ja() throws { try shoot("ja", language: "ja") }
    func test_zh_Hans() throws { try shoot("zh-Hans", language: "zh-Hans") }

    /// The places on the wall of the ones that are opened (`SandboxStore.wall`).
    private enum Place { static let selfie = 0, focus = 1, cat = 3, friday = 4, worries = 5, long = 8, accordion = 13 }

    private func shoot(_ locale: String, language: String) throws {
        /// Opens the app, goes to the screen, and keeps it once everything has loaded.
        /// Each one starts over: what the last one touched doesn't matter.
        func shot(
            _ name: String, from recipe: String = "store", isDark: Bool = false, orders: [String: String] = [:],
            wait: TimeInterval = 1.5, _ goThere: () throws -> Void
        ) throws {
            try open(startOver: recipe, look: Look(name: locale, language: language, isDark: isDark), orders: orders.merging(["STORE": "1"]) { mine, _ in mine })
            try goThere()
            rest(wait)
            try keep(name)
        }
        func keep(_ name: String) throws {
            try stayInFront()
            snap("shot__\(locale)", name)
        }
        /// The words are the ones on the wall, so they aren't written here again.
        func openPost(_ place: Int) throws {
            let posts = try now(until: { $0.world.posts.count > place }).world.posts
            guard posts.count > place else { throw lost("The wall only has \(posts.count) posts") }
            let post = tile(posts[place].text)
            try waitForWall()
            if !post.isHittable { try reveal(post, "the post number \(place + 1)") }
            try openFromWall(posts[place].text)
        }

        try shot("wall", wait: 3) { try waitForWall() }
        let invented = try now().world.posts
        try shot("wall-dark", isDark: true, wait: 3) { try waitForWall() }
        try shot("wall-waiting", orders: ["ACCESS": "all", "LAST": "selfie"], wait: 2) {
            try waitForWall()
            try need(waiting, "the last screenshot, on the wall", within: 90)
        }

        try shot("post") { try openPost(Place.selfie) }
        try tap(app.buttons[t("Share")].firstMatch, "«Share»")
        try need(row(t("Portrait")), "the menu to share")
        rest(2)
        try keep("share")

        // Several at once: chosen on the wall, and what can be done with them.
        try shot("several") {
            try waitForWall()
            let posts = try now(until: { $0.world.posts.count > Place.long }).world.posts
            try openMenu(of: posts[Place.selfie].text)
            try tap(app.buttons[t("Select several")].firstMatch, "«Select several»")
            for place in [Place.focus, Place.cat, Place.friday] { try tap(tile(posts[place].text), "the post number \(place + 1)") }
            try need(app.buttons[t("Share %lld", 4)].firstMatch, "«Share 4»")
        }
        try tap(app.buttons[t("Share %lld", 4)].firstMatch, "«Share 4»")
        try need(row(t("Carousel")), "the menu to share several")
        rest(2)
        try keep("several-share")

        try shot("poster") { try openPost(Place.focus) }
        try shot("poster-light") { try openPost(Place.worries) }

        try shot("phrase", isDark: true) {
            try openPost(Place.long)
            let paragraphs = try now().world.posts[Place.long].text.components(separatedBy: "\n\n")
            guard paragraphs.count == 5 else { throw lost("The long post has \(paragraphs.count) paragraphs") }
            try choosePhrase()
            try tap(sentence(paragraphs[3]), "the sentence to keep")
        }
        try tap(app.buttons[t("Done")].firstMatch, "«Done»")
        try waitForPost()
        rest(2)
        try keep("phrase-done")

        try shot("look") {
            try waitForWall()
            try openSettings()
            try tap(app.buttons["New York"].firstMatch, "New York")
            try tap(app.buttons[t("Vermilion")].firstMatch, "the vermilion")
        }
        // The one with a hashtag, in that font and that color.
        try closeSettings()
        try openPost(Place.accordion)
        rest(2)
        try keep("look-post")

        // Read for real, one by one, as the first time someone opens the app.
        try shot("found", from: "storeFirst", orders: ["ACCESS": "all"], wait: 2) {
            try waitForWall(within: 90)
            try startSearch()
            try waitForSearchToEnd()
        }
        try compareReading(with: invented)

        for half in ["light", "dark"] {
            try shot(half == "dark" ? "split-dark" : "split", orders: ["SPLIT": half], wait: 2) {
                try need(app.descendants(matching: .any)["sandbox.split"].firstMatch, "the screenshot in two halves")
            }
        }

        try shot("widget", orders: ["HOME": "1"], wait: 2) {
            try need(app.staticTexts["Postprint"].firstMatch, "the Home Screen with the widgets")
        }
    }

    /// The posts it found were read by the app itself, and the picture only shows six. It
    /// saves them, and what doesn't match what was drawn is said at the end (`shots.py`).
    private func compareReading(with invented: [World.Row]) throws {
        guard let save = (1...invented.count).reversed().lazy.map({ self.app.buttons[self.t("Save %lld", $0)].firstMatch }).first(where: \.exists) else { throw lost("There's no button to save") }
        try tap(save, "the button to save")
        let read = try now(until: { !$0.world.posts.isEmpty }).world.posts
        func plain(_ text: String) -> String { String(text.filter { $0.isLetter || $0.isNumber }) }
        var different: [String] = []
        for post in invented {
            // Two can be of the same account: the one that starts alike.
            let same = read.filter { $0.handle == post.handle || $0.name == post.name }
            guard let found = same.first(where: { plain($0.text) == plain(post.text) }) ?? same.first(where: { plain($0.text).prefix(5) == plain(post.text).prefix(5) }) else {
                different.append("falta @\(post.handle): \(post.text.prefix(50))")
                continue
            }
            if plain(found.text) != plain(post.text) { different.append("@\(post.handle), otro texto: \(found.text)") }
            if found.name != post.name || found.handle != post.handle || found.badge != post.badge { different.append("@\(post.handle): \(found.name) @\(found.handle) \(found.badge ?? "")") }
            if found.hasPhoto != post.hasPhoto { different.append("@\(post.handle): foto \(found.hasPhoto)") }
        }
        let note = XCTAttachment(string: "\(read.count) de \(invented.count) posts leídos" + different.map { "\n      · \($0)" }.joined())
        note.name = "read__\(name.components(separatedBy: "test_").last?.prefix(while: { $0 != "]" }) ?? "")"
        note.lifetime = .keepAlways
        add(note)
    }
}
