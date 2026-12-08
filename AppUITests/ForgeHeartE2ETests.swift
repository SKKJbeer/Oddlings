import OddlingsCore
import XCTest

/// Mission 2-6b „Schmiedeherz“ (R2-D Teil 4, D-435 bis D-439): ab Welle 4 laufen Hexen hinter
/// Schildträgern und verschwinden mit ihnen im Stollen. `scene.art` zählt die Gegner, die bisher
/// im Berg waren (`imbergbisher`, nur im Debug-Bau, `--e2e-fx`).
final class ForgeHeartE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testEscortedWitchesReachTheTunnel() throws {
        let e2e = try E2EApp(["--play", "--e2e-knoten", "2-6b", "--e2e-zeitraffer", E2EApp.readableFastForward,
                              "--e2e-erste-welle", E2EApp.wavesOnHold, "--e2e-ab-welle", "4", "--e2e-fx",
                              "--e2e-ohne-hinweise"],
                             mission: "mission-2-6b")
        e2e.waitForBoard()
        XCTAssertEqual(e2e.config.map.tunnels?.count, 1, "2-6b hat einen Stollen")
        let forecast = e2e.app.descendants(matching: .any)["hud.forecast"]
        let witch = expectation(for: NSPredicate(format: "label CONTAINS %@", "Moorhexe"), evaluatedWith: forecast)
        wait(for: [witch], timeout: 30)
        e2e.nextWave.tap()

        let art = e2e.app.staticTexts["scene.art"]
        XCTAssertTrue(art.waitForExistence(timeout: 10), "Bildzähler da")
        let end = Date().addingTimeInterval(120)
        var hidden = 0
        repeat {
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
            hidden = EffectsE2ETests.parse(art.label)["imbergbisher"] ?? 0
        } while hidden == 0 && Date() < end
        e2e.screenshot("r2-d-schmiedeherz", in: self)
        XCTAssertGreaterThan(hidden, 0, "Gegner verschwinden im Stollen: \(art.label)")
    }
}
