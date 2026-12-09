import OddlingsCore
import XCTest

/// V-1 Ganzer Bildschirm (D-470 bis D-473): Hauptmenü, Weltkarte und Regionskarte
/// reichen bis an jeden Rand, ohne Balken. Geprüft am Bildschirmfoto des Simulators;
/// die übrigen iPhone-Formate rechnen die App-Tests (`FullScreenTests`).
final class FullScreenE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testMenuWorldAndRegionFillTheWholeScreen() throws {
        let e2e = try E2EApp(avatar: .dwarves)
        let play = e2e.app.buttons["menu.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 15))
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        e2e.screenshot("vollbild-1-menue", in: self)
        e2e.assertNoBars("Hauptmenü")

        play.tap()
        XCTAssertTrue(e2e.worldView.waitForExistence(timeout: 5))
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        e2e.screenshot("vollbild-2-welt", in: self)
        e2e.assertNoBars("Weltkarte")
        // Kopfleiste ohne Titel (D-471): Zurück links, Sterne rechts, beide ganz im
        // Fenster und ohne Überlappung mit einem Regionsschild.
        let window = e2e.app.windows.firstMatch.frame
        let back = e2e.worldBack.frame, stars = e2e.app.descendants(matching: .any)["world.stars"].firstMatch.frame
        XCTAssertTrue(window.contains(back) && window.contains(stars), "\(back) \(stars) in \(window)")
        XCTAssertLessThan(back.maxX, stars.minX)
        XCTAssertGreaterThan(stars.minX, window.midX, "Sterne rechts")
        for id in ["r1", "r2", "r3", "r4", "r5"] {
            XCTAssertTrue(window.contains(e2e.region(id).frame.insetBy(dx: 4, dy: 4)), "Region \(id) ganz sichtbar")
        }

        e2e.region("r1").tap()
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 8))
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        e2e.screenshot("vollbild-3-region", in: self)
        e2e.assertNoBars("Regionskarte")
        let panel = e2e.app.descendants(matching: .any)["map.panel"].firstMatch.frame
        XCTAssertEqual(panel.maxX, window.maxX, accuracy: 1, "die Tafel reicht bis an den rechten Rand")
        XCTAssertEqual(panel.height, window.height, accuracy: 1, "und über die ganze Höhe")
        XCTAssertTrue(window.contains(e2e.mapStart.frame), "Startknopf im Fenster, die Tafel wächst nicht mit dem Kartenbild")
        XCTAssertTrue(e2e.isFree(e2e.node("m1")), "der gewählte Knoten liegt beim Öffnen frei")
    }

    /// Die Karte lässt sich ziehen (D-472), und ein Knoten unter der Tafel ist so
    /// erreichbar wie für einen Spieler.
    @MainActor
    func testRegionMapDragsToReachTheBoss() throws {
        let e2e = try E2EApp(avatar: .elves)
        e2e.openRegionOne()
        let boss = e2e.node("m7")
        let before = e2e.node("m1").frame
        e2e.drag(toReveal: boss)
        XCTAssertLessThan(e2e.node("m1").frame.minX, before.minX - 20, "die Karte ist mitgewandert")
        e2e.tapNode("m7")
        XCTAssertEqual(e2e.app.staticTexts["map.panel.title"].label, "Der Moorkönig")
        e2e.screenshot("vollbild-4-boss", in: self)
    }
}
