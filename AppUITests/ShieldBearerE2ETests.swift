import OddlingsCore
import XCTest

/// Schildträger in Mission 2-4 „Runentor“ (R2-C, D-390 bis D-399). Der Abprall am Frontschild
/// ist SpriteKit und für XCUITest unsichtbar; `fx.stats` zählt die Funken (`deflects`, nur im
/// Debug-Bau, `--e2e-fx`).
final class ShieldBearerE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testWatchTowersAheadOfTheShieldBearerSeeSparks() throws {
        // Beginnt bei der ersten Welle mit Schildträgern, wie der Flieger-Test (D-378).
        let mission = try BalanceConfig.bundledMission(named: "mission-2-4")
        let firstWave = try XCTUnwrap(mission.waves.firstIndex { $0.groups.contains { $0.enemy == .shieldBearer } })
        let e2e = try E2EApp(["--play", "--e2e-knoten", "2-4", "--e2e-zeitraffer", E2EApp.readableFastForward,
                              "--e2e-erste-welle", E2EApp.wavesOnHold, "--e2e-fx", "--e2e-ohne-hinweise",
                              "--e2e-ab-welle", "\(firstWave + 1)"],
                             mission: "mission-2-4")
        e2e.waitForBoard()
        XCTAssertNotNil(e2e.config.enemies[.shieldBearer]?.shield, "Schildträger trägt einen Schild")
        // Türme am Eingang: Dort geht der Träger noch vorn und läuft auf sie zu (D-391).
        // Am Wegende haben ihn die schnelleren Plünderer längst überholt, und Ziel
        // „erster“ trifft dann sie (Kernsimulation: 0 Abpraller dort, 7 am Eingang).
        let start = try XCTUnwrap(e2e.map.path.points.first)
        let cells = e2e.map.buildableCells.sorted {
            hypot($0.center.x - start.x, $0.center.y - start.y) < hypot($1.center.x - start.x, $1.center.y - start.y)
        }.prefix(3)
        for cell in cells { e2e.build(.watch, at: cell) }
        e2e.nextWave.tap()

        let stats = e2e.app.staticTexts["fx.stats"]
        XCTAssertTrue(stats.waitForExistence(timeout: 10), "Effektzähler da")
        let deadline = Date().addingTimeInterval(180)
        var deflects = 0
        repeat {
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
            deflects = EffectsE2ETests.parse(stats.label)["deflects"] ?? 0
        } while deflects == 0 && Date() < deadline
        e2e.screenshot("r2-c-schildtraeger", in: self)
        XCTAssertGreaterThan(deflects, 0, "Treffer prallen am Schild ab: \(stats.label)")
    }
}
