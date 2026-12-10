import OddlingsCore
import SpriteKit
import XCTest
@testable import Oddlings

/// Wucht zäher Gegner (0.84.2, D-466): weniger Gegner, dafür zähere, die man spürt.
/// Schwere Figuren wanken bei Treffern weniger und fallen mit Staub und kurzem Beben.
@MainActor
final class HeftAppTests: XCTestCase {
    private func scene(hpFactor: Double) throws -> (BattleScene, EnemyNode) {
        let config = try BalanceConfig.missionOne()
        let base = try XCTUnwrap(config.enemies[.raider]?.hp)
        let sim = Simulation(config: config)
        var state = sim.newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.enemies = [Enemy(id: 1, kind: .raider, hp: base * hpFactor, maxHP: base * hpFactor, distance: 2)]
        state.nextEntityID = 50
        let model = BattleModel(config: config, seed: 1, autoplay: false, resume: state)
        let scene = BattleScene(model: model)
        scene.frame(after: 1 / Double(config.simulation.ticksPerSecond))
        return (scene, try XCTUnwrap(scene.enemyNodes[1]))
    }

    func testHeftFollowsToughness() {
        XCTAssertEqual(FxStyle.heft(toughness: 1), 0, "Grundwert: keine Wucht")
        XCTAssertEqual(FxStyle.heft(toughness: FxStyle.heftFrom), 0)
        XCTAssertEqual(FxStyle.heft(toughness: FxStyle.heftFull), 1)
        XCTAssertEqual(FxStyle.heft(toughness: 20), 1, "nach oben begrenzt")
        XCTAssertGreaterThan(FxStyle.heft(toughness: 2.5), 0)
    }

    func testToughEnemyFallsHeavy() throws {
        let (scene, tough) = try scene(hpFactor: FxStyle.heftFull)
        XCTAssertEqual(tough.heft, 1, accuracy: 0.001, "die Szene setzt die Wucht aus der Simulation")
        scene.fx.hit(tough)
        scene.fx.death(tough, reward: 5)
        XCTAssertEqual(scene.fx.stats.heavyHits, 1, scene.fx.stats.summary)
        XCTAssertEqual(scene.fx.stats.heavyFalls, 1)
        XCTAssertTrue(scene.fx.stats.summary.contains("heavyFalls=1"), "E2E liest den Zähler")
    }

    func testPlainEnemyStaysLight() throws {
        let (scene, plain) = try scene(hpFactor: 1)
        XCTAssertEqual(plain.heft, 0)
        scene.fx.hit(plain)
        scene.fx.death(plain, reward: 5)
        XCTAssertEqual(scene.fx.stats.heavyHits, 0)
        XCTAssertEqual(scene.fx.stats.heavyFalls, 0)
        XCTAssertEqual(scene.fx.stats.deaths, 1)
    }
}
