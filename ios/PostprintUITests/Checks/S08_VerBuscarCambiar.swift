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
        try waitForPost(Pretend.colors.text)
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
        try waitForPost(Pretend.colors.text)
        check("26", "And closing the app too", style() == t("Mono"), style())
    }

    /// What's shared from another app opens over the post that was in front.
    func test9_overAnother() throws {
        covers("26")
        try open(startOver: "wall", away: "share:\(Pretend.timeline.id)")
        try waitForPost(Pretend.colors.text)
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
        try waitForPost(Pretend.colors.text)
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
        try waitForPost(Pretend.colors.text)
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
        try waitForPost(Pretend.colors.text)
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
        // The sheet starts just over «Light».
        let top = (app.buttons[t("Light")].firstMatch.frame.minY - 18) / screenSize.height
        try closeSheet("the menu to share", from: top) { !row(t("Portrait")).exists }
        try waitForPost()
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
        try waitForPost()
        try backToWall()
        let field = app.textFields.firstMatch
        check("29", "With 6 posts there's no search", !field.exists)
        try add(Pretend.timeline)
        try backToWall()
        check("29", "With 7 there is", field.waitForExistence(timeout: 4))
        snap("29", "with-seven")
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
        check("29", "Without the search they all come back", tile(Pretend.photo.text).exists)
    }

    func test5_fullWall() throws {
        covers("30")
        try open(startOver: "full")
        try waitForPost(within: 40)
        check("30", "There are 300 posts", try now(within: 15, until: { $0.world.postCount == 300 }).world.postCount == 300)
        try backToWall()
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
        try waitForPost(Pretend.colors.text)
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
        try waitForPost(Pretend.colors.text)
        try backToWall()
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
        try waitForPost(Pretend.colors.text)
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
