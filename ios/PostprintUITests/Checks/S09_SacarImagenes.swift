//
//  S09_SacarImagenes.swift
//
//  What comes out of «Share»: the three sizes, the page to print, the video,
//  dark, and several posts at once. The menu is invented: it shows the file and
//  sends nothing.
//

import XCTest

final class S09_SacarImagenes: SandboxCase {
    private func openShare() throws {
        try tap(app.buttons[t("Share")].firstMatch, "«Compartir»")
        try need(row(t("Portrait")), "the menu to share")
        rest(0.8)
    }

    func test1_sizes() throws {
        covers("31", "32")
        try open(startOver: "wall", look: .light)
        try openFromWall(Pretend.colors.text)
        try openShare()
        snap("31", "menu")
        for (name, size) in [(t("Portrait"), "1080 × 1350"), (t("Square"), "1080 × 1080"), (t("Story"), "1080 × 1920")] {
            let file = try file(of: name, "31")
            check("31", "\(name): \(size)", file.contains(".png · \(size)"), file)
        }
        let page = try file(of: t("For printing"), "32")
        check("32", "The page to print is one A4", page.contains(".pdf · 1 pages · 595 × 842 pt"), page)
    }

    /// The three styles, with the post in them, over the sizes.
    func test5_styles() throws {
        covers("52")
        try open(startOver: "wall", look: .light)
        try openFromWall(Pretend.colors.text)
        try openShare()
        check("52", "The three styles are there, and Classic is marked", ["classic", "poster", "mono"].allSatisfy { small($0).isHittable } && small("classic").isSelected && !small("poster").isSelected)
        check("52", "They're over the sizes, which can still be reached", small("mono").frame.maxY <= app.buttons[t("Light")].firstMatch.frame.minY + 1 && row(t("For printing")).isHittable)
        snap("52", "menu")
        try tap(small("poster"), "Poster")
        rest(0.9)
        check("52", "Poster is marked, and only Poster", small("poster").isSelected && !small("classic").isSelected && !small("mono").isSelected)
        snap("52", "poster")
        _ = try file(of: t("Portrait"), "52")
        note("52", "The image that comes out is the Poster", .review, "Look at the picture of the file")
        try closeShare()
        rest(0.4)
        let front = (shown()?.value as? String) ?? ""
        check("52", "The post behind it changed too", front.hasSuffix(t("Poster")), front)
        check("52", "And it's saved", try now(within: 12, until: { $0.world.posts.first?.style == "poster" }).world.posts.first?.style == "poster")
        // From one end to the other, past the one in the middle.
        try swipeStyle(forward: false)
        try openShare()
        try tap(small("mono"), "Mono")
        rest(1)
        try closeShare()
        rest(0.4)
        let last = (shown()?.value as? String) ?? ""
        check("52", "From Classic to Mono in one go", last.hasSuffix(t("Mono")), last)
        snap("52", "after")
    }

    func test2_video() throws {
        covers("33")
        try open(look: .light)
        try waitForWall()
        try add(Pretend.photo)
        try openShare()
        let film = try file(of: t("Video, from the screenshot to the image"), "33", within: 120)
        let seconds = film.firstMatch(of: #/([0-9]+[.,][0-9]) s/#).flatMap { Double($0.1.replacing(",", with: ".")) } ?? 0
        check("33", "The video takes from 5 to 11 seconds", (5...11).contains(seconds) && film.contains("1080 × 1920"), film)
        note("33", "It ends with the whole post", .review, "The picture is its last frame")
    }

    func test3_dark() throws {
        covers("34")
        try open(startOver: "wall", look: .light)
        try openFromWall(Pretend.colors.text)
        try openShare()
        let before = try file(of: t("Portrait"), "34")
        try tap(app.buttons[t("Dark")].firstMatch, "«Oscuro»")
        rest(0.8)
        check("34", "«Dark» is marked", app.buttons[t("Dark")].firstMatch.isSelected)
        let after = try file(of: t("Portrait"), "34")
        check("34", "Then the image comes out dark", before.contains("claro") && after.contains("oscuro"), "\(before) / \(after)")
        check("34", "The post stays dark", try now(within: 12, until: { $0.world.posts.first?.dark == true }).world.posts.first?.dark == true)
    }

    func test4_several() throws {
        covers("35")
        try open(startOver: "wall", look: .light)
        try waitForWall()
        try openMenu(of: Pretend.short.text)
        snap("35", "menu")
        try tap(app.buttons[t("Select several")].firstMatch, "«Seleccionar varios»")
        rest(0.8)
        // Not in the order of the wall.
        for capture in [Pretend.hours, Pretend.colors] { try tap(tile(capture.text), "«\(capture.id)»") }
        rest(0.4)
        snap("35", "three-chosen")
        try tap(t("Share %lld", 3))
        try need(row(t("Carousel")), "the menu for several")
        rest(0.8)
        snap("35", "menu-of-several")
        // By their names: the line breaks between them get here as spaces.
        let images = try file(of: t("Carousel"), "35", within: 60).matches(of: #/\d\d-\S+ · \d+ × \d+/#).map { String($0.output) }
        let isInOrder = images.count == 3 && images[0].hasPrefix("01-ejemplo1-perder") && images[1].hasPrefix("02-ejemplo2-mañana") && images[2].hasPrefix("03-ejemplo3-mi-abuela")
        check("35", "The carousel is three images, in the order they were tapped", isInOrder && images.allSatisfy { $0.hasSuffix("1080 × 1350") }, images.joined(separator: " / "))
        let sheet = try file(of: t("In a grid, for printing"), "35")
        check("35", "In a grid, one A4", sheet.contains("1 pages · 595 × 842 pt"), sheet)
    }

    /// One under another, as wide as the page, and with a mark to cut only if it's asked for.
    func test6_strips() throws {
        covers("69")
        try open(startOver: "photos", look: .light)
        try waitForWall()
        try chooseThree()
        let marks = ["No marks", "Dotted line", "Edge marks"].map { t($0) }
        func marked() -> [String] { marks.filter { app.buttons[$0].firstMatch.isSelected } }
        check("69", "The three marks can be tapped, and there's none to begin with", marks.allSatisfy { app.buttons[$0].firstMatch.isHittable } && marked() == [marks[0]], marked().joined(separator: ", "))
        snap("69", "menu")
        for mark in marks {
            try tap(app.buttons[mark].firstMatch, "«\(mark)»")
            rest(0.5)
            check("69", "«\(mark)» is marked, and only that one", marked() == [mark], marked().joined(separator: ", "))
            let sheet = try file(of: t("In strips, for printing"), "69", as: "strips-\(mark)")
            check("69", "\(mark): one A4", sheet.contains("1 pages · 595 × 842 pt"), sheet)
        }
        note("69", "Each one as wide as the page, whole, and the marks between them", .review, "Look at the pictures of the files")
        app.terminate()
        try open(startOver: nil, look: .light)
        try waitForWall()
        try chooseThree()
        check("69", "Closed and opened, the mark is still the last one", marked() == [marks[2]], marked().joined(separator: ", "))
    }

    /// One of X with a photo and two of Instagram, one with words and one without.
    private func chooseThree() throws {
        try openMenu(of: Pretend.photo.text)
        try tap(app.buttons[t("Select several")].firstMatch, "«Seleccionar varios»")
        rest(0.8)
        for capture in [Pretend.igNightWords, Pretend.igShort] { try tap(tile(capture.text), "«\(capture.id)»") }
        rest(0.4)
        try tap(t("Share %lld", 3))
        try need(row(t("In strips, for printing")), "the menu for several")
        rest(0.8)
    }
}
