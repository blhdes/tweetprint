//
//  S08_VerBuscarCambiar.swift
//
//  The three styles, the font and the color, light and dark, the search of the
//  wall, a wall with 300 posts, and one phrase of a long post.
//

import XCTest

final class S08_VerBuscarCambiar: SandboxCase {
    /// The style of the image in front, as VoiceOver says it.
    private func style() -> String { (shown()?.value as? String)?.components(separatedBy: ", ").last ?? "nothing" }

    func test1_styles() throws {
        covers("26")
        try open(startOver: "wall")
        try openFromWall(Pretend.colors.text)
        var seen = [style()]
        snap("26", "classic")
        try swipeStyle()
        seen.append(style())
        snap("26", "poster")
        try swipeStyle()
        seen.append(style())
        snap("26", "mono")
        check("26", "Sideways: classic, poster and mono", seen == [t("Classic"), t("Poster"), t("Mono")], seen.joined(separator: " → "))
        check("26", "The one in front is saved", try now(within: 12, until: { $0.world.posts.first?.style == "mono" }).world.posts.first?.style == "mono")
        try backToWall()
        rest(0.6)
        snap("26", "wall")
        try tap(tile(Pretend.colors.text), "the post")
        try waitForPost(Pretend.colors.text)
        check("26", "Going in again, it's still there", style() == t("Mono"), style())
        try open(startOver: nil)
        try openFromWall(Pretend.colors.text)
        check("26", "And closing the app too", style() == t("Mono"), style())
    }

    /// The three dots over a post: they say which style it is, and take you to the others.
    func test11_dots() throws {
        covers("51")
        try open(startOver: "wall", look: .light)
        try openFromWall(Pretend.colors.text)
        func marked() -> [String] { ["classic", "poster", "mono"].filter { dot($0).exists && dot($0).isSelected } }
        check("51", "With three dots at the top, the first is marked", dot("mono").isHittable && marked() == ["classic"], marked().joined(separator: ", "))
        snap("51", "classic")
        try swipeStyle()
        check("51", "Sideways, the second one is", marked() == ["poster"], marked().joined(separator: ", "))
        snap("51", "poster")
        try tap(dot("mono"), "the third dot")
        rest(0.9)
        check("51", "Tapping the third one goes to Mono", style() == t("Mono") && marked() == ["mono"], "\(style()), \(marked().joined(separator: ", "))")
        snap("51", "mono")
        try tap(dot("classic"), "the first dot")
        rest(0.9)
        check("51", "And the first one, back to Classic, past the other", style() == t("Classic") && marked() == ["classic"], "\(style()), \(marked().joined(separator: ", "))")
        check("51", "It's saved", try now(within: 12, until: { $0.world.posts.first?.style == "classic" }).world.posts.first?.style == "classic")
    }

    /// What's shared from another app opens over the post that was in front.
    func test9_overAnother() throws {
        covers("26")
        try open(startOver: "wall", away: "share:\(Pretend.timeline.id)")
        try openFromWall(Pretend.colors.text)
        try swipeStyle()
        check("26", "The one in front is left in Poster", style() == t("Poster"), style())
        let start = Date()
        try leaveAndComeBack()
        try waitForPost(Pretend.timeline.text, within: 60)
        rest(0.6)
        clip("26", "over-another", since: start)
        snap("26", "over-another")
        check("26", "The one that comes in opens in its own style", style() == t("Classic"), style())
        try backToWall()
        snap("26", "both-on-the-wall")
        try tap(tile(Pretend.colors.text), "the one from before")
        try waitForPost(Pretend.colors.text)
        check("26", "… and the one from before keeps the one it had", style() == t("Poster"), style())
    }

    /// The same while the one in front is being corrected.
    func test10_overACorrection() throws {
        covers("7")
        try open(startOver: "wall", away: "share:\(Pretend.timeline.id)")
        try openFromWall(Pretend.colors.text)
        try tap(shown() ?? app, "the image")
        try need(app.keyboards.firstMatch, "the keyboard")
        app.typeText(" 2026")
        try leaveAndComeBack()
        try waitForPost(Pretend.timeline.text, within: 60)
        check("7", "Another one comes in while it's being corrected: it opens, with nothing over it", time(upTo: 5) { !app.keyboards.firstMatch.exists } != nil)
        snap("7", "over-a-correction")
        let texts = try now().world.posts.map(\.text)
        check("7", "… and what was typed isn't lost", texts.contains { $0.contains("2026") }, texts.prefix(3).joined(separator: " / "))
    }

    func test2_fontAndColor() throws {
        covers("27")
        try open(startOver: "wall", look: .light)
        try openFromWall(Pretend.colors.text)
        // The pink of the palette, on white.
        let pink = [0xD4, 0x25, 0x60]
        let before = dots(of: pink)
        try backToWall()
        try openSettings()
        snap("27", "settings")
        try tap(app.buttons["New York"].firstMatch, "New York")
        try tap(app.buttons[t("Pink")].firstMatch, "pink")
        rest(0.5)
        check("27", "What's chosen is marked", app.buttons["New York"].firstMatch.isSelected && app.buttons[t("Pink")].firstMatch.isSelected)
        snap("27", "chosen")
        try closeSettings()
        try tap(tile(Pretend.colors.text), "the post")
        try waitForPost(Pretend.colors.text)
        rest(0.6)
        let after = dots(of: pink)
        check("27", "The hashtag and the mention take the color", after > before + 1_000, "\(before) dots before, \(after) after")
        snap("27", "classic-new-york")
        try swipeStyle()
        snap("27", "poster-new-york")
        try swipeStyle()
        snap("27", "mono-its-own")
        try backToWall()
        try openSettings()
        let none = app.buttons[t("No color")].firstMatch
        if !none.isHittable { try reveal(none, "«Sin color»") }
        try tap(none, "«Sin color»")
        try closeSettings()
        try tap(tile(Pretend.colors.text), "the post")
        try waitForPost(Pretend.colors.text)
        rest(0.6)
        let last = dots(of: pink)
        check("27", "«No color» leaves them like the rest", abs(last - before) < 200, "\(last) dots, \(before) at the start")
        snap("27", "no-color")
    }

    func test3_darkWhileOpen() throws {
        covers("28")
        try open(startOver: "wall", look: .light, away: "dark")
        try openFromWall(Pretend.colors.text)
        let corner = CGPoint(x: 8, y: screenSize.height * 0.3)
        let light = picture().color(at: corner)
        snap("28", "post-light")
        try leaveAndComeBack()
        try now(until: { $0.looks.isDark })
        rest(0.8)
        let dark = picture().color(at: corner)
        check("28", "The app changes with the iPhone", difference(light, dark) > 300, "\(light) → \(dark)")
        snap("28", "post-dark")
        try tap(app.buttons[t("Share")].firstMatch, "«Compartir»")
        try need(row(t("Portrait")), "the menu to share")
        rest(0.8)
        snap("28", "share-dark")
        try closeShare()
        // The first time only the post was measured, and the wall stayed light.
        try backToWall()
        rest(0.5)
        let wall = picture().color(at: corner)
        check("28", "The wall too", difference(light, wall) > 300, "\(wall), and the iPhone is dark: \(try now().looks.isDark)")
        snap("28", "wall-dark")
        try openSettings()
        // Over its first words, where there's only the sheet.
        let sheet = picture().color(at: CGPoint(x: screenSize.width * 0.3, y: screenSize.height * 0.18))
        check("28", "And Settings", difference(light, sheet) > 200, "\(sheet)")
        snap("28", "settings-dark")
    }

    func test4_searchTheWall() throws {
        covers("29")
        try open(startOver: "six")
        try waitForWall()
        let field = app.textFields.firstMatch, glass = app.buttons[t("Search")].firstMatch
        check("29", "With 6 posts there's no search", !glass.exists && !field.exists)
        try add(Pretend.timeline)
        try backToWall()
        check("29", "With 7 there is", glass.waitForExistence(timeout: 4))
        snap("29", "with-seven")
        try tap(glass, "the magnifying glass")
        try need(field, "the search")
        check("29", "A tap on it, and it's ready to write", app.keyboards.firstMatch.waitForExistence(timeout: 4))
        snap("29", "ready")
        try type("abuela decia", in: field, "the search")
        rest(0.8)
        check("29", "By a word without its accent", tile(Pretend.colors.text).exists && !tile(Pretend.photo.text).exists && !tile(Pretend.hours.text).exists)
        snap("29", "abuela-decia")
        try type("munoz", in: field, "the search")
        rest(0.8)
        check("29", "By its author", tile(Pretend.colors.text).exists && tile(Pretend.verified.text).exists && !tile(Pretend.photo.text).exists)
        snap("29", "munoz")
        try type("zzzz", in: field, "the search")
        check("29", "With nothing like it, it says so", sees(t("Nothing with “%@”", "zzzz"), within: 3))
        snap("29", "nothing")
        try tap(app.buttons[t("Stop searching")].firstMatch, "the cross of the search")
        rest(0.8)
        check("29", "Without the search they all come back, and the buttons too", tile(Pretend.photo.text).exists && glass.exists && plus.isHittable && !field.exists)
    }

    /// The last screenshot waits in the first place, and it's cleaned there.
    func test12_theLastOneWaits() throws {
        covers("54")
        try open(startOver: "six", look: .light, orders: ["LAST": Pretend.timeline.id])
        try waitForWall()
        rest(3)
        check("54", "Without access to Photos, nothing waits, and it isn't asked for", try !waiting.exists && now().world.access == "not asked")

        // With nothing on the wall, only the last one counts as new.
        try open(look: .light, orders: ["ACCESS": "all", "LAST": Pretend.timeline.id])
        try waitForWall()
        try need(waiting, "the last screenshot, on the wall", within: 60)
        rest(0.8)
        check("54", "The last screenshot is in the first place", onScreen().first == t("Clean the last screenshot"), onScreen().prefix(2).joined(separator: " / "))
        check("54", "VoiceOver says what's in it", wordsOnly(waiting.value as? String ?? "") == wordsOnly(Pretend.timeline.text), waiting.value as? String ?? "")
        check("54", "Nothing is saved until it's tapped", try now().world.postCount == 0)
        snap("54", "waiting")
        let place = waiting.frame, start = Date()
        try tap(waiting, "the last screenshot")
        let after = try now(within: 8) { $0.world.postCount == 1 }.world
        check("54", "A tap cleans it and saves it", after.posts.first?.says(Pretend.timeline) == true && after.postCount == 1, after.posts.first?.summary ?? "")
        rest(1.5)
        clip("54", "cleaned-there", since: start)
        let clean = tile(Pretend.timeline.text)
        check("54", "It stays in its place, clean, and the wall doesn't go away", clean.exists && abs(clean.frame.minX - place.minX) < 1 && abs(clean.frame.minY - place.minY) < 1 && !waiting.exists && !back.exists)
        snap("54", "clean")
        try openMenu(of: Pretend.timeline.text)
        try tap(app.buttons[t("Delete")].firstMatch, "«Borrar»")
        try now(until: { $0.world.postCount == 0 })
        try open(startOver: nil)
        try waitForWall()
        rest(4)
        check("54", "Deleted, its screenshot doesn't come back", !waiting.exists)

        try open(look: .dark, orders: ["ACCESS": "all", "LAST": Pretend.timeline.id])
        try need(waiting, "the last screenshot, on the wall", within: 60)
        rest(0.8)
        snap("54", "waiting-dark")
        try stayInFront()
        waiting.press(forDuration: 1)
        try tap(app.buttons[t("Hide")].firstMatch, "«Ocultar»")
        check("54", "«Hide» takes it away", time(upTo: 4) { !waiting.exists } != nil)
        try open(startOver: nil)
        try waitForWall()
        rest(4)
        check("54", "… and it doesn't come back either", try !waiting.exists && now().world.postCount == 0)
    }

    /// Several new ones, that iOS saves once the app is back on screen: when their
    /// thumbnail goes away. They wait in the same place, one after another.
    func test14_severalWait() throws {
        covers("54")
        try open(look: .light, away: "captured:\(Pretend.long.id),\(Pretend.verified.id)", orders: ["ACCESS": "all", "LAST": Pretend.short.id])
        try waitForWall()
        try need(waiting, "the last screenshot, on the wall", within: 60)
        func isFirst(_ capture: Pretend.Capture) -> Bool { waiting.exists && wordsOnly(waiting.value as? String ?? "") == wordsOnly(capture.text) }
        check("54", "The last screenshot waits", isFirst(Pretend.short))
        let place = waiting.frame
        try leaveAndComeBack()
        let start = Date()
        let took = time(upTo: 40) { isFirst(Pretend.verified) }
        check("54", "Two that are saved with the app already open come in by themselves, the last one first", took != nil, took.map { String(format: "%.1f s", $0) } ?? "it never came in")
        clip("54", "coming-in", since: start)
        rest(0.6)
        snap("54", "the-new-one")
        for (i, (one, next)) in [(Pretend.verified, Pretend.long), (Pretend.long, Pretend.short)].enumerated() {
            let from = Date()
            try tap(waiting, "«\(one.id)»")
            check("54", "«\(one.id)» is cleaned, and then «\(next.id)» waits in its place", time(upTo: 30) { isFirst(next) } != nil)
            rest(0.6)
            clip("54", "one-after-another-\(i + 1)", since: from)
            let wall = onScreen()
            check("54", "… with the clean one after it", abs(waiting.frame.minX - place.minX) < 1 && abs(waiting.frame.minY - place.minY) < 1 && wall.count == i + 2 && wordsOnly(wall[1]) == wordsOnly(one.text), wall.map { String($0.prefix(20)) }.joined(separator: " / "))
            snap("54", "next-\(i + 1)")
        }
        try tap(waiting, "«\(Pretend.short.id)»")
        let after = try now(within: 8) { $0.world.postCount == 3 }.world
        rest(3)
        check("54", "After the last one, nothing else waits", !waiting.exists && after.postCount == 3 && onScreen().count == 3)
        snap("54", "all-clean")
    }

    /// Going in and out of a post with its own light or dark, only that post changes. The
    /// pieces of video say if the wall changed color on the way.
    func test15_ownLook() throws {
        covers("56")
        for (look, own, name, clock) in [(Look.light, "Dark", "dark-post", [255, 255, 255]), (.dark, "Light", "light-post", [0, 0, 0])] {
            try open(startOver: "wall", look: look)
            try waitForWall()
            try settled(plus, "the wall")
            let corner = CGPoint(x: 8, y: screenSize.height * 0.3), strip = CGRect(x: 0, y: 0, width: screenSize.width, height: 46)
            let wall = picture().color(at: corner)
            try openFromWall(Pretend.colors.text)
            let before = picture().color(at: corner)
            try tap(app.buttons[t("Share")].firstMatch, "«Compartir»")
            try need(row(t("Portrait")), "the menu to share")
            rest(0.6)
            var start = Date()
            try tap(app.buttons[t(own)].firstMatch, "«\(t(own))»")
            rest(0.8)
            clip("56", "\(name)-chosen", since: start)
            snap("56", "\(name)-menu")
            // Between two rows, where there's only the sheet.
            let sheet = picture().color(at: CGPoint(x: screenSize.width * 0.6, y: row(t("Portrait")).frame.maxY)), post = picture().color(at: corner)
            check("56", "The menu goes with the post", difference(sheet, post) < 260, "\(sheet) on \(post)")
            try closeShare()
            let after = picture().color(at: corner)
            check("56", "«\(t(own))»: the post changes", difference(before, after) > 300, "\(before) → \(after)")
            check("56", "… and the clock can be read on it", dots(of: clock, in: strip) > 300, "\(dots(of: clock, in: strip)) dots")
            snap("56", name)
            start = Date()
            try tap(back, "the arrow back")
            rest(1)
            clip("56", "\(name)-back", since: start)
            check("56", "Back on the wall, it's as it was", difference(wall, picture().color(at: corner)) < 12, "\(wall) → \(picture().color(at: corner))")
            snap("56", "\(name)-wall")
            try settled(plus, "the wall")
            start = Date()
            try tap(tile(Pretend.colors.text), "the post")
            try waitForPost(Pretend.colors.text)
            rest(0.5)
            try tap(back, "the arrow back")
            rest(1)
            clip("56", "\(name)-in-and-out", since: start)
            check("56", "Opening it again and going back, too", difference(wall, picture().color(at: corner)) < 12, "\(wall) → \(picture().color(at: corner))")
            // To write, it's as the iPhone: the keyboard is too.
            try settled(plus, "the wall")
            try openFromWall(Pretend.colors.text)
            try tap(shown() ?? back, "the image")
            try need(app.textViews.firstMatch, "the words, to correct them")
            rest(0.8)
            check("56", "Correcting its words, it's as the iPhone and its keyboard", difference(wall, picture().color(at: corner)) < 90, "\(picture().color(at: corner))")
            snap("56", "\(name)-correcting")
            try tap(app.buttons[t("Done")].firstMatch, "«Listo»")
            try waitForPost(Pretend.colors.text)
        }
    }

    /// The size is for all the images. The more black dots, the bigger the letters.
    func test16_textSize() throws {
        covers("70")
        try open(startOver: "wall", look: .light)
        func isMarked(_ size: String) -> Bool { app.buttons[t(size)].firstMatch.isSelected }
        func letters(_ size: String) throws -> (short: Int, long: Int) {
            try openFromWall(Pretend.colors.text)
            rest(0.6)
            let short = dots(of: [0, 0, 0])
            snap("70", "short-\(size)")
            check("70", "\(size): a short post doesn't offer «Frase»", !phraseButton.exists)
            try backToWall()
            try openLong(Pretend.long.text)
            rest(0.6)
            let long = dots(of: [0, 0, 0])
            snap("70", "long-\(size)")
            check("70", "\(size): a long one does", phraseButton.exists)
            try backToWall()
            return (short, long)
        }
        func choose(_ size: String) throws {
            try openSettings()
            try tap(app.buttons[t(size)].firstMatch, "«\(t(size))»")
            rest(0.5)
            check("70", "«\(size)» is marked, and only that one", ["Small", "Medium", "Large"].filter(isMarked) == [size])
            snap("70", "settings-\(size)")
            try closeSettings()
        }
        try openSettings()
        check("70", "To begin with, it's the medium one", ["Small", "Medium", "Large"].filter(isMarked) == ["Medium"])
        try closeSettings()
        let medium = try letters("Medium")
        try choose("Large")
        let large = try letters("Large")
        try choose("Small")
        let small = try letters("Small")
        snap("70", "wall-Small")
        check("70", "A short post gets bigger and smaller", small.short < medium.short && medium.short < large.short, "\(small.short), \(medium.short) and \(large.short) dots")
        check("70", "A long one stays as it was with the large one", abs(medium.long - large.long) < 300, "\(medium.long) and \(large.long) dots")
        try open(startOver: nil, look: .light)
        try waitForWall()
        try openSettings()
        check("70", "Closed and opened, it's still the last one", isMarked("Small"))
    }

    /// Two fingers over the wall: more columns, fewer, or only one, as a feed.
    func test17_pinch() throws {
        covers("71")
        /// As much as an image grows or shrinks between both.
        func pinch(to wanted: Int) throws {
            step = "pinching the wall, from \(columns()) to \(wanted) columns"
            try stayInFront()
            let widths: [Int: CGFloat] = [1: 390, 2: 173.5, 3: 114.4, 5: 68.1], scale = widths[wanted]! / (widths[columns()] ?? 173.5)
            // On one image, the nearest to the middle: on the whole wall, one of the fingers
            // lands on the button to add, and the wall gets only the other one.
            guard scale != 1, let image = tiles().enumerated().min(by: { abs($0.element.frame.midY - screenSize.height * 0.45) < abs($1.element.frame.midY - screenSize.height * 0.45) }) else { return }
            app.scrollViews.firstMatch.buttons.element(boundBy: image.offset).pinch(withScale: scale, velocity: scale > 1 ? 1.5 : -1.5)
            rest(1)
        }
        try open(startOver: "full", look: .light)
        try waitForWall()
        check("71", "The wall starts with two columns", columns() == 2, "\(columns())")
        for _ in 0..<2 { try drag(from: CGPoint(x: 0.5, y: 0.75), to: CGPoint(x: 0.5, y: 0.25)) }
        for wanted in [3, 5, 3, 2, 1] {
            let before = Set(tiles().map(\.words))
            try pinch(to: wanted)
            let now = tiles()
            check("71", "It goes to \(wanted)", columns() == wanted, "\(columns())")
            check("71", "… at the same part of the wall", now.contains { before.contains($0.words) }, now.first?.words ?? "nothing")
            snap("71", "columns-\(wanted)")
        }
        let feed = tiles().map(\.frame)
        check("71", "As a feed, from edge to edge", feed.allSatisfy { abs($0.minX) < 1 && abs($0.width - screenSize.width) < 1 }, "\(feed.first ?? .zero)")
        check("71", "… and one right after another", feed.count > 1 && zip(feed, feed.dropFirst()).allSatisfy { abs($0.maxY - $1.minY) < 1 }, "\(feed.map(\.minY))")

        try drag(from: CGPoint(x: 0.5, y: 0.75), to: CGPoint(x: 0.5, y: 0.35))
        check("71", "Going down, the buttons step aside", time(upTo: 3, until: { !plus.exists || !plus.isHittable }) != nil)
        snap("71", "feed-down")
        try drag(from: CGPoint(x: 0.5, y: 0.4), to: CGPoint(x: 0.5, y: 0.6))
        check("71", "… and going up they come back", time(upTo: 3, until: { plus.exists && plus.isHittable }) != nil)
        guard let post = tiles().first(where: { $0.frame.minY > 90 && $0.frame.minY < screenSize.height * 0.6 }) else { throw lost("No whole post in the feed") }
        try openFromWall(post.words)
        try backToWall()
        check("71", "Back from a post, it's still a feed", columns() == 1, "\(columns())")
        try open(startOver: nil, look: .light)
        try waitForWall()
        check("71", "Closed and opened, too", columns() == 1, "\(columns())")
        try pinch(to: 2)
        check("71", "… and it goes back to two", columns() == 2, "\(columns())")

        // With photos and the three styles.
        for look in [Look.light, .dark] {
            try open(startOver: "wall", look: look)
            try waitForWall()
            try pinch(to: 1)
            check("71", "The feed, in \(look)", columns() == 1, "\(columns())")
            snap("71", "feed-\(look)")
        }
    }

    /// After a post and its menu. The log says who closes each screen.
    func test13_settingsStays() throws {
        covers("27")
        try open(startOver: "wall", look: .inLanguage("de"))
        var gone: [String] = []
        for turn in 1...3 {
            try openFromWall(Pretend.colors.text)
            try tap(app.buttons[t("Share")].firstMatch, "«Compartir»")
            try need(row(t("Portrait")), "the menu to share")
            rest(0.6)
            try closeShare()
            try backToWall()
            try tap(app.buttons[t("Settings")].firstMatch, "Settings")
            rest(1.5)
            if app.staticTexts[t("Font")].firstMatch.exists { try closeSettings() } else { gone.append("\(turn)") }
        }
        check("27", "Settings stays until it's closed", gone.isEmpty, gone.isEmpty ? "3 times" : "not the times " + gone.joined(separator: ", "))
    }

    func test5_fullWall() throws {
        covers("30")
        try open(startOver: "full")
        try waitForWall(within: 40)
        check("30", "There are 300 posts", try now(within: 15, until: { $0.world.postCount == 300 }).world.postCount == 300)
        try settled(plus, "the wall", within: 20)
        let start = Date()
        for _ in 0..<8 { app.swipeUp(velocity: .fast) }
        let down = app.scrollViews.buttons.firstMatch.label
        for _ in 0..<8 { app.swipeDown(velocity: .fast) }
        clip("30", "fast", since: start)
        try stayInFront()
        rest(1)
        check("30", "Up and down quickly, and it's still there", plus.isHittable && app.scrollViews.buttons.firstMatch.label != down, "\(Int(Date().timeIntervalSince(start))) s for 16 swipes")
        snap("30", "wall")
    }

    /// The long post, as it is on the disk: the last one of the wall. What's chosen
    /// is there at once: by itself iOS takes 15 seconds, and the app may close before.
    private func long(until isReady: (World.Row) -> Bool = { _ in true }) throws -> World.Row {
        guard let row = try now(within: 4, until: { $0.world.posts.last.map(isReady) ?? false }).world.posts.last else { throw lost("The wall is empty") }
        return row
    }

    /// The texts and the buttons, as VoiceOver goes through them: never into what's
    /// inside of one. Without the line for the robot.
    private func inOrder() throws -> [String] {
        func all(_ part: any XCUIElementSnapshot) -> [String] {
            if part.identifier == "sandbox.state" { return [] }
            return part.elementType == .button || part.elementType == .staticText ? [part.label] : part.children.flatMap(all)
        }
        return all(try app.snapshot())
    }

    func test6_aSentence() throws {
        covers("45")
        try open(startOver: "wall", look: .light)
        try openFromWall(Pretend.colors.text)
        check("45", "A short post doesn't offer it", !phraseButton.exists)
        try backToWall()
        try openLong(Pretend.long.text)
        check("45", "A long one does", phraseButton.exists)
        snap("45", "whole")
        try choosePhrase()
        snap("45", "choosing")
        let said = Array(try inOrder().drop { $0 != t("Tap a sentence, or drag across the words.") }.dropFirst())
        check("45", "VoiceOver goes through the sentences in order, and then the buttons", said.count == 9 && said.first?.hasPrefix("Tres cosas") == true && said[6].hasPrefix("Guardad") && said.suffix(2) == [t("Whole post"), t("Done")], said.joined(separator: " / "))
        let words = "Todo bolígrafo perdido vuelve en primavera."
        try tap(sentence(words), "a sentence")
        rest(0.5)
        check("45", "The one tapped is marked, and only that one", sentence(words).isSelected && !sentence("Guardad los botones").isSelected)
        snap("45", "sentence")
        let start = Date()
        try tap(app.buttons[t("Done")].firstMatch, "«Listo»")
        try waitForPost(words)
        rest(0.4)
        clip("45", "done", since: start)
        snap("45", "classic")
        let saved = try long { $0.phrase != nil }
        check("45", "Only the sentence is left, and the post is still whole underneath", saved.phrase == words && saved.says(Pretend.long), saved.phrase ?? "none")
        try swipeStyle()
        snap("45", "poster")
        try swipeStyle()
        snap("45", "mono")
        try backToWall()
        check("45", "The wall has it too", tile(words).exists && !tile(Pretend.long.text).exists)
        snap("45", "wall")
        try openLong(words)
        try choosePhrase()
        check("45", "Going in again, it's still marked", sentence(words).isSelected)
        try tap(app.buttons[t("Whole post")].firstMatch, "«Post entero»")
        try waitForPost(Pretend.long.text)
        check("45", "And the whole post comes back", try long { $0.phrase == nil }.phrase == nil)
    }

    func test7_someWords() throws {
        covers("46")
        try open(startOver: "wall", look: .dark)
        try waitForWall()
        try openLong(Pretend.long.text)
        try choosePhrase()
        // From the middle of a line to the middle of the one two below.
        let line = sentence("Mi abuela lo decía mejor").frame
        let start = Date()
        try drag(from: CGPoint(x: 0.4, y: (line.minY + 8) / screenSize.height), to: CGPoint(x: 0.6, y: (line.minY + 60) / screenSize.height), speed: 250, hold: 0.4)
        clip("46", "finger", since: start)
        rest(0.4)
        snap("46", "words")
        try tap(app.buttons[t("Done")].firstMatch, "«Listo»")
        let phrase = try long { $0.phrase != nil }.phrase ?? ""
        try waitForPost(phrase)
        rest(0.4)
        let whole = wordsOnly(Pretend.long.text).joined(separator: " "), kept = wordsOnly(phrase).joined(separator: " ")
        check("46", "A finger along the words keeps those, whole", kept.contains(" ") && " \(whole) ".contains(" \(kept)"), kept)
        snap("46", "dark")
        // Correcting it from the image: the phrase goes with it.
        try tap(shown() ?? app, "the image")
        let editor = app.textViews.firstMatch
        try need(editor, "the whole text to correct")
        check("46", "What's corrected is the whole post", wordsOnly(editor.value as? String ?? "") == wordsOnly(Pretend.long.text))
        snap("46", "correcting")
        try tap(app.buttons[t("Done")].firstMatch, "«Listo»")
        try waitForPost(phrase)
        check("46", "And the phrase is still there", try long().phrase == phrase)
    }

    func test8_pictureInPoster() throws {
        covers("47")
        try open(startOver: "wall", look: .light)
        try openFromWall(Pretend.colors.text)
        // Ángela's violet, on the edge of the circle: its middle is another color.
        let violet = [0x59, 0x33, 0x80]
        func atTheFoot() throws -> [Int] {
            let page = try XCTUnwrap(shown()).frame
            return picture().color(at: CGPoint(x: page.minX + page.width * 0.101, y: page.maxY - page.width * 0.125))
        }
        try swipeStyle()
        let poster = try atTheFoot()
        check("47", "In Poster, the picture is at the foot", difference(poster, violet) < 60, "\(poster)")
        snap("47", "poster")
        try swipeStyle()
        let mono = dots(of: violet)
        check("47", "In Mono there's none", mono < 100, "\(mono) dots")
        snap("47", "mono")
        try swipeStyle(forward: false)
        try backToWall()
        rest(0.6)
        snap("47", "wall")
    }
}
