//
//  S12_Actualizar.swift
//
//  A wall saved by Postprint 1.0, opened with this version: it's what updating
//  the app does with the posts that somebody already has.
//

import XCTest

final class S12_Actualizar: SandboxCase {
    func test1_theWallOf1_0() throws {
        covers("58")
        try open(startOver: "before", look: .light, orders: ["ACCESS": "none"])
        try waitForWall()
        rest(0.6)
        let world = try now().world
        check("58", "All its posts are there, in the same order", world.postCount == Pretend.wall.count && zip(world.posts, Pretend.wall).allSatisfy { $0.says($1) && $0.hasPhoto == $1.hasPhoto }, "\(world.postCount) of \(Pretend.wall.count)")
        check("58", "None passes for one of Instagram", world.posts.allSatisfy { !$0.isInstagram })
        check("58", "They can be seen", tile(Pretend.colors.text).exists && !sees(t("Your posts can't be opened")))
        snap("58", "wall")
        try openFromWall(Pretend.colors.text)
        rest(0.4)
        snap("58", "post")
        try backToWall()
        try openFromWall(Pretend.photo.text)
        let style = (shown()?.value as? String) ?? ""
        check("58", "One left in Poster is still in Poster", style.hasSuffix(t("Poster")), style)
        snap("58", "poster")
        try backToWall()
        // And from then on it's as any other wall.
        try add(Pretend.german)
        try backToWall()
        app.terminate()
        try open(startOver: nil, look: .light)
        try waitForWall()
        let after = try now().world
        check("58", "With one more, closed and opened: nothing is lost", after.postCount == Pretend.wall.count + 1, "\(after.postCount) of \(Pretend.wall.count + 1)")
    }
}
