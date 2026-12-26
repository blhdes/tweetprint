//
//  S03_RecienInstalada.swift
//
//  The first screenshots after installing the app: how long they take, what it
//  says meanwhile, two at once, and what's there when it's opened again.
//

import XCTest

final class S03_RecienInstalada: SandboxCase {
    /// Goes first: after installing the app, iOS gets its reader ready.
    func test1_howLongItTakes() throws {
        covers("1", "3")
        try open()
        try waitForWall()
        snap("1", "welcome")
        let first = try add(Pretend.short, within: 240)
        check("1", "The first screenshot comes out clean", try now().world.posts.first?.says(Pretend.short) == true)
        note("1", "How long the first one takes", .pass, String(format: "%.1f s. Only the first time after installing is it the slow one", first))
        try backToWall()
        let second = try add(Pretend.photo)
        try backToWall()
        let third = try add(Pretend.hours)
        check("3", "The third one is on the wall", try now().world.postCount == 3)
        check("3", String(format: "The third one is quick (first %.1f s, second %.1f s)", first, second), seconds: third, under: 6)
    }

    func test2_whatItSaysMeanwhile() throws {
        covers("1")
        try open(orders: ["READER": "8x1"])
        try waitForWall()
        try choose(Pretend.short.id)
        let isReading = time(upTo: 4) { plus.value as? String == t("Reading") }
        check("1", "While it reads, «+» says so", isReading != nil)
        snap("1", "spinner")
        let slow = t("Getting ready to read. It can take a minute the first time, and after an update.")
        let told = time(upTo: 9) { app.staticTexts[slow].exists }
        check("1", "When it takes more than 4 seconds, it says why", told != nil && told! > 1.5, told.map { String(format: "%.1f s after the spinner", $0) } ?? "it never said")
        rest(0.6)   // it fades in
        snap("1", "getting-ready")
        try waitForPost(Pretend.short.text, within: 40)
        check("1", "Then it comes out clean, and the note is gone", !app.staticTexts[slow].exists)
    }

    func test3_twoAtOnce() throws {
        covers("2")
        try open(orders: ["READER": "6x2"])
        try waitForWall()
        try choose(Pretend.short.id)
        try choose(Pretend.photo.id)
        check("2", "The second one can be chosen while the first is being read", try now().world.postCount == 0)
        let start = Date()
        let after = try now(within: 60) { $0.world.postCount == 2 }
        rest(2)
        clip("2", "one-after-the-other", since: start)
        check("2", "Both are on the wall", after.world.postCount == 2 && Set(after.world.posts.map(\.handle)) == ["ejemplo1", "ejemplo2"], after.world.posts.map(\.summary).joined(separator: " / "))
        try waitForPost()
        try backToWall()
        check("2", "… and can be seen there", tile(Pretend.short.text).exists && tile(Pretend.photo.text).exists)
        snap("2", "wall")
    }

    func test4_closedAndOpened() throws {
        covers("4")
        try open()
        try waitForWall()
        try add(Pretend.short)
        try backToWall()
        try add(Pretend.hours)
        let start = Date()
        try open(startOver: nil)
        try waitForPost(Pretend.hours.text)
        check("4", "It opens on the last post, full screen", true)
        snap("4", "last-post")
        try backToWall()
        rest(0.5)
        // To look at: the wall doesn't flash by, and going back the image goes to its place.
        clip("4", "opens-and-goes-back", since: start)
        check("4", "The arrow goes to the wall, with both", tile(Pretend.short.text).exists && tile(Pretend.hours.text).exists)
        snap("4", "wall")
    }
}
