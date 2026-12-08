import OddlingsCore
import XCTest

/// Lawine in Mission 2-5a „Gletscherweg“ (R2-D, D-410 bis D-419). Der Zettel warnt vor der
/// Welle mit der Lawine (Satz von `hud.forecast`); das Schneebrett ist SpriteKit und für
/// XCUITest unsichtbar, `fx.stats` zählt sein Abgehen (`avalanches`, nur im Debug-Bau, `--e2e-fx`).
final class AvalancheE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testForecastWarnsAndTheAvalancheFalls() throws {
        let mission = try BalanceConfig.bundledMission(named: "mission-2-5a")
        let wave = try XCTUnwrap(mission.map.avalanche?.wave)
        // Eine Welle vor der Lawine, damit der Zettel sie ankündigt (D-414).
        let e2e = try E2EApp(["--play", "--e2e-knoten", "2-5a", "--e2e-zeitraffer", E2EApp.readableFastForward,
                              "--e2e-erste-welle", E2EApp.wavesOnHold, "--e2e-fx", "--e2e-ohne-hinweise",
                              "--e2e-ab-welle", "\(wave - 1)"],
                             mission: "mission-2-5a")
        e2e.waitForBoard()
        e2e.nextWave.tap()
        // Der Zettel ist ein Element mit einem Satz für VoiceOver; die Warnung steht darin.
        let forecast = e2e.app.descendants(matching: .any)["hud.forecast"]
        let warned = expectation(for: NSPredicate(format: "label CONTAINS %@", "Lawine"), evaluatedWith: forecast)
        wait(for: [warned], timeout: 45)
        e2e.screenshot("r2-d-lawine-warnung", in: self)
        // Kein zweiter Tipp: Im Zeitraffer läuft der Countdown oft ab, bevor der Knopf getroffen
        // wird, und die Lawinenwelle beginnt ohnehin von selbst (Lauf 48101204768).

        let stats = e2e.app.staticTexts["fx.stats"]
        XCTAssertTrue(stats.waitForExistence(timeout: 10), "Effektzähler da")
        let deadline = Date().addingTimeInterval(60)
        var fallen = 0
        repeat {
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
            fallen = EffectsE2ETests.parse(stats.label)["avalanches"] ?? 0
        } while fallen == 0 && Date() < deadline
        e2e.screenshot("r2-d-lawine", in: self)
        XCTAssertEqual(fallen, 1, "die Lawine geht einmal ab: \(stats.label)")
    }
}
