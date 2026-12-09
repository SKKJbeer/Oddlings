import OddlingsCore
import XCTest

/// Stollen in Mission 2-5b „Tiefenhalle“ (R2-D Teil 2, D-420 bis D-429). Die Figuren sind
/// SpriteKit und für XCUITest unsichtbar; `scene.art` zählt, wie viele Gegner bisher im Berg
/// verschwunden sind (`imbergbisher`, nur im Debug-Bau, `--e2e-fx`).
final class TunnelE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testWalkersDisappearIntoTheMountain() throws {
        let e2e = try E2EApp(["--play", "--e2e-knoten", "2-5b", "--e2e-zeitraffer", E2EApp.readableFastForward,
                              "--e2e-erste-welle", E2EApp.wavesOnHold, "--e2e-fx", "--e2e-ohne-hinweise"],
                             mission: "mission-2-5b")
        e2e.waitForBoard()
        XCTAssertEqual(e2e.config.map.tunnels?.count, 1, "2-5b hat einen Stollen")
        e2e.nextWave.tap()

        let art = e2e.app.staticTexts["scene.art"]
        XCTAssertTrue(art.waitForExistence(timeout: 10), "Bildzähler da")
        let end = Date().addingTimeInterval(120)
        var hidden = 0
        repeat {
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
            // Summe statt Momentaufnahme, wie bei den Fliegern (Lauf 47996207942).
            hidden = EffectsE2ETests.parse(art.label)["imbergbisher"] ?? 0
        } while hidden == 0 && Date() < end
        e2e.screenshot("r2-d-stollen", in: self)
        XCTAssertGreaterThan(hidden, 0, "Läufer verschwinden im Berg: \(art.label)")
    }
}
