import OddlingsCore
import SpriteKit
import XCTest
@testable import Oddlings

/// Lesbarkeit der Konter (T-3, D-451 bis D-453): Wellenzettel mit dem starken Turm,
/// Reihe an der Turmtafel, Funke und Klang bei starken und schwachen Treffern.
@MainActor
final class MatchupAppTests: XCTestCase {
    /// Mission 1 mit einem Plünderer direkt vor einem Bauplatz: Der Blitz trifft ihn stark
    /// (×1,5), die Wache schwach (×0,5) (D-448).
    private func scene() throws -> (BattleModel, BattleScene, Cell, Double) {
        let config = try BalanceConfig.missionOne()
        let sim = Simulation(config: config)
        let cell = try XCTUnwrap(sim.map.buildableCells.first)
        let near = sim.map.route(0).nearest(to: cell.center).distance
        var state = sim.newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.enemies = [Enemy(id: 1, kind: .raider, hp: 5000, maxHP: 5000, distance: max(0, near - 0.5))]
        state.nextEntityID = 50
        state.gold = 10_000
        let model = BattleModel(config: config, seed: 1, autoplay: false, resume: state)
        let scene = BattleScene(model: model)
        scene.controller = BattleController(model: model, interactive: true)
        return (model, scene, cell, 1 / Double(config.simulation.ticksPerSecond))
    }

    func testStrongHitSparksGold() throws {
        let (model, scene, cell, frameTime) = try scene()
        model.enqueue(.build(.lightning, cell))
        for _ in 0..<90 where scene.fx.stats.strongHits == 0 { scene.frame(after: frameTime) }
        XCTAssertGreaterThan(scene.fx.stats.strongHits, 0, scene.fx.stats.summary)
        XCTAssertEqual(scene.fx.stats.weakHits, 0)
        XCTAssertTrue(scene.fx.stats.summary.contains("strongHits="), "E2E liest den Zähler")
    }

    func testWeakHitSparksGrey() throws {
        let (model, scene, cell, frameTime) = try scene()
        model.enqueue(.build(.watch, cell))
        for _ in 0..<90 where scene.fx.stats.weakHits == 0 { scene.frame(after: frameTime) }
        XCTAssertGreaterThan(scene.fx.stats.weakHits, 0, scene.fx.stats.summary)
        XCTAssertEqual(scene.fx.stats.strongHits, 0)
    }

    func testMatchupSparkIsThrottledPerEnemy() throws {
        let (_, scene, _, frameTime) = try scene()
        scene.frame(after: frameTime)
        let node = try XCTUnwrap(scene.enemyNodes[1])
        XCTAssertTrue(scene.fx.matchup(node, strong: true))
        XCTAssertFalse(scene.fx.matchup(node, strong: false), "gleich danach kein zweiter Funke")
        XCTAssertEqual(scene.fx.stats.strongHits, 1)
    }

    func testStrongSoundsBrighterThanWeak() {
        let strong = SoundMap.requests(for: .strongHit)
        let weak = SoundMap.requests(for: .weakHit)
        XCTAssertEqual(Set(strong.map(\.cue)), [.hit], "kein neuer Klang (D-082)")
        XCTAssertEqual(weak.map(\.cue), [.hit])
        XCTAssertGreaterThan(strong.map(\.semitones).min() ?? 0, 0, "stark klingt hell")
        XCTAssertLessThan(weak.first?.semitones ?? 0, AudioStyle.armorSemitones, "schwach dumpfer als die Panzerung")
    }

    func testForecastNamesTheStrongTower() throws {
        let config = try BalanceConfig.missionOne()
        let forecast = try XCTUnwrap(WaveForecast(waves: config.waves, index: 0, map: config.map, enemies: config.enemies))
        let raider = try XCTUnwrap(forecast.entries.first { $0.kind == .raider })
        XCTAssertEqual(raider.counter, .lightning)
        XCTAssertTrue(BattleTexts.forecast(forecast).contains("Plünderer (Blitzturm stark)"), BattleTexts.forecast(forecast))
        let without = try XCTUnwrap(WaveForecast(waves: config.waves, index: 0, map: config.map))
        XCTAssertNil(without.entries.first?.counter, "ohne Gegnerwerte kein Zeichen")
        if let brute = config.waves.indices.lazy
            .compactMap({ WaveForecast(waves: config.waves, index: $0, map: config.map, enemies: config.enemies) })
            .flatMap(\.entries).first(where: { $0.kind == .brute }) {
            XCTAssertNil(brute.counter, "Panzerbestie: kein Turm über 1")
        }
    }

    func testPanelListsMatchupsOfThisMissionOnly() throws {
        let (_, scene, _, _) = try scene()
        let controller = try XCTUnwrap(scene.controller)
        let lightning = controller.matchups(for: .lightning)
        XCTAssertEqual(lightning.strong, [.raider])
        XCTAssertTrue(lightning.useless.allSatisfy { kind in
            (try? BalanceConfig.missionOne().waves.contains { $0.groups.contains { $0.enemy == kind } }) == true
        }, "nur Gegner dieser Mission")
        XCTAssertFalse(controller.matchups(for: .watch).strong.contains(.moorKing), "kein Moorkönig in Mission 1")
        XCTAssertEqual(BattleTexts.matchups(strong: [.raider], useless: [.brute]),
                       "stark gegen Plünderer, wirkungslos gegen Panzerbestie")
        XCTAssertEqual(BattleTexts.matchups(strong: [], useless: []), "")
    }

    /// Kampfbilanz je Gegnerart (D-455): Die Tafel nennt das Hauptziel mit Anteil und
    /// Konterfaktor; der Blitz trifft den Plünderer stark, die Wache schwach.
    func testTallyNamesTheMainTarget() throws {
        for (kind, expected) in [(TowerKind.lightning, ", stark"), (.watch, ", schwach")] {
            let (model, scene, cell, frameTime) = try scene()
            model.enqueue(.build(kind, cell))
            for _ in 0..<90 where (model.state.towers.first?.damageDealt ?? 0) == 0 { scene.frame(after: frameTime) }
            let tower = try XCTUnwrap(model.state.towers.first)
            let controller = try XCTUnwrap(scene.controller)
            let target = try XCTUnwrap(controller.mainTarget(of: tower), "\(kind)")
            XCTAssertEqual(target.kind, .raider)
            XCTAssertEqual(target.share, 1, accuracy: 1e-9)
            XCTAssertEqual(TowerStatTexts.mainTarget(tower), "100 % gegen Plünderer")
            XCTAssertEqual(BattleTexts.mainTarget(target), "100 % des Schadens gegen Plünderer" + expected)
        }
        let unhit = Tower(id: 9, kind: .watch, cell: Cell(x: 0, y: 0), cooldownTicks: 0, spent: 0)
        XCTAssertNil(TowerStatTexts.mainTarget(unhit), "ohne Schaden kein Hauptziel")
        XCTAssertEqual(TowerStatTexts.percent(0.625), "63 %")
    }
}
