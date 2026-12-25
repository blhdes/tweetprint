//
//  S10_Widget.swift
//
//  What the app leaves for the widget, and deleting a post. The widget in its
//  place is tried by hand.
//

import XCTest

final class S10_Widget: SandboxCase {
    func test1_whatItGetsAndDeleting() throws {
        covers("36", "38")
        try open(startOver: "wall")
        try waitForPost()
        try backToWall()
        try leaveAndComeBack()
        let shelf = try now(until: { !$0.world.shelf.isEmpty }).world.shelf
        let withWords = Pretend.wall.filter { !$0.hasPhoto }
        check("36", "The widget gets the posts without a photo, and no other", shelf.count == withWords.count && !shelf.contains { $0.contains("Las seis y media") || $0.hasPrefix("ejemplo4") }, "\(shelf.count) of \(Pretend.wall.count)")

        try openMenu(of: Pretend.colors.text)
        try tap(app.buttons[t("Delete")].firstMatch, "«Borrar»")
        let after = try now(until: { $0.world.postCount == Pretend.wall.count - 1 }).world
        rest(1)
        check("38", "It goes from the wall", after.postCount == Pretend.wall.count - 1 && !tile(Pretend.colors.text).exists, "\(after.postCount) left")
        check("38", "And from what the widget can show", try now(until: { $0.world.shelf.count == withWords.count - 1 }).world.shelf.allSatisfy { !$0.contains("#SantCugat") })
        snap("38", "deleted")
        try open(startOver: nil)
        try waitForPost()
        check("38", "Closed and opened, it doesn't come back", try now().world.postCount == Pretend.wall.count - 1)
    }
}
