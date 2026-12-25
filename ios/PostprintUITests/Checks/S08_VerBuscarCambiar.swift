//
//  S08_VerBuscarCambiar.swift
//
//  The three styles, the font and the color, light and dark, the search of the
//  wall, and a wall with 300 posts.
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
        try backToWall()
        rest(0.5)
        snap("28", "wall-dark")
        try openSettings()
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
}
