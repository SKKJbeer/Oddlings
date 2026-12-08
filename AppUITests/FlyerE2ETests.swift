import OddlingsCore
import XCTest

/// Schattenflieger in Mission 2-2 „Krähenschlucht“ (R2-B Teil 2, D-375 bis D-379). Figur und
/// Schatten sind SpriteKit und für XCUITest unsichtbar; `scene.art` zählt die Flieger über dem
/// Boden, `fx.stats` die Treffer in der Luft (nur im Debug-Bau, `--e2e-fx`).
final class FlyerE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Abstand einer Zelle zur Fluglinie.
    private func distance(_ point: Point, to line: [Point]) -> Double {
        zip(line, line.dropFirst()).map { a, b in
            let dx = b.x - a.x, dy = b.y - a.y
            let t = max(0, min(1, ((point.x - a.x) * dx + (point.y - a.y) * dy) / (dx * dx + dy * dy)))
            return hypot(point.x - (a.x + t * dx), point.y - (a.y + t * dy))
        }.min() ?? .infinity
    }

    @MainActor
    func testShadowFlyersCrossTheGorgeAndWatchTowersHitThem() throws {
        // Beginnt bei der ersten Welle mit Fliegern (D-378). Erst Wellen 1 und 2 zu spielen
        // dauerte auf einem langsamen Simulator länger als 180 s (Lauf 47933443685).
        let mission = try BalanceConfig.bundledMission(named: "mission-2-2")
        let firstFlyerWave = try XCTUnwrap(mission.waves.firstIndex { $0.groups.contains { $0.path == 1 } })
        let e2e = try E2EApp(["--play", "--e2e-knoten", "2-2", "--e2e-zeitraffer", E2EApp.readableFastForward,
                              "--e2e-erste-welle", E2EApp.wavesOnHold, "--e2e-fx", "--e2e-ohne-hinweise",
                              "--e2e-ab-welle", "\(firstFlyerWave + 1)"],
                             mission: "mission-2-2")
        e2e.waitForBoard()
        let air = try XCTUnwrap(e2e.config.map.airPaths?.first, "2-2 hat eine Fluglinie")
        XCTAssertEqual(e2e.config.towers[.watch]?.hitsAir, true)
        let range = try XCTUnwrap(e2e.config.towers[.watch]).range
        // Zwei Wachtürme dicht an der Fluglinie, zwei, die am meisten Bodenweg sehen: Welle 3
        // bringt die Flieger zuerst, danach Läufer (D-378).
        let cells = e2e.map.buildableCells
        let nearAir = cells.sorted { distance($0.center, to: air) < distance($1.center, to: air) }.prefix(2)
        let ground = cells.filter { !nearAir.contains($0) }.sorted {
            e2e.map.path.coverage(around: $0.center, radius: range) > e2e.map.path.coverage(around: $1.center, radius: range)
        }.prefix(2)
        for cell in Array(nearAir) + Array(ground) { e2e.build(.watch, at: cell) }
        e2e.nextWave.tap()

        let art = e2e.app.staticTexts["scene.art"], stats = e2e.app.staticTexts["fx.stats"]
        XCTAssertTrue(stats.waitForExistence(timeout: 10), "Effektzähler da")
        let end = Date().addingTimeInterval(180)
        var seenFlying = 0, airHits = 0
        repeat {
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
            // Summe statt Momentaufnahme: Im Zeitraffer ist die Fliegerwelle schneller vorbei,
            // als XCUITest liest (Lauf 47996207942 sah flieger=0, obwohl sie flogen).
            seenFlying = EffectsE2ETests.parse(art.label)["fliegerbisher"] ?? 0
            airHits = EffectsE2ETests.parse(stats.label)["airHits"] ?? 0
            if seenFlying > 0, airHits == 0 { e2e.screenshot("r2-b-schattenflieger", in: self) }
        } while (seenFlying == 0 || airHits == 0) && Date() < end
        XCTAssertGreaterThan(seenFlying, 0, "Flieger schweben über dem Boden: \(art.label)")
        XCTAssertGreaterThan(airHits, 0, "Wachtürme treffen Flieger: \(stats.label)")
    }
}
