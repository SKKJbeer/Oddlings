import OddlingsCore
import SpriteKit
import XCTest
@testable import Oddlings

/// Darstellung des Schattenfliegers (R2-A, D-366): Figur über dem eigenen Schatten,
/// über allen Läufern, Schützen zielen auf die Figur, Name und Bild.
@MainActor
final class FlyerAppTests: XCTestCase {
    /// Mission 1 mit einer Fluglinie quer über die Karte und einem Wachturm, der Flieger trifft.
    /// `over`: eine freie Bauzelle, über die die Fluglinie knapp hinwegzieht.
    private func scene(_ enemies: [Enemy], over cell: Cell? = nil) throws -> (BattleModel, BattleScene, Double) {
        var config = try BalanceConfig.missionOne()
        let fortress = try XCTUnwrap(config.map.path.last)
        let y = cell.map { $0.center.y + 0.6 } ?? Double(config.map.height) - 1.5
        let x = cell?.center.x ?? 0
        config.map.airPaths = [[Point(x: -1, y: y), Point(x: x, y: y), fortress]]
        config.towers[.watch]?.hitsAir = true
        config.enemies[.shadowFlyer] = EnemyConfig(hp: 60, speed: 1, reward: 4, leakDamage: 1, flying: true)
        var state = Simulation(config: config).newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.waveIndex = config.waves.count - 1
        state.enemies = enemies
        state.nextEntityID = 50
        let model = BattleModel(config: config, seed: 1, autoplay: false, resume: state)
        let scene = BattleScene(model: model)
        scene.controller = BattleController(model: model, interactive: true)
        return (model, scene, 1 / Double(config.simulation.ticksPerSecond))
    }

    func testFlyerHoversAboveItsShadowAndAboveWalkers() throws {
        let flyer = Enemy(id: 1, kind: .shadowFlyer, hp: 60, maxHP: 60, distance: 6, route: 1)
        // Der Läufer steht weiter vorn (tiefer im Bild) und läge sonst über dem Flieger.
        let walker = Enemy(id: 2, kind: .raider, hp: 70, maxHP: 70, distance: 6)
        let (model, scene, frameTime) = try scene([flyer, walker])
        scene.frame(after: frameTime)
        let air = try XCTUnwrap(scene.enemyNodes[1])
        let ground = try XCTUnwrap(scene.enemyNodes[2])
        XCTAssertEqual(air.lift, BattleStyle.flyAltitude * scene.layout.field, accuracy: 0.001)
        XCTAssertEqual(ground.lift, 0)
        XCTAssertGreaterThan(air.zPosition, ground.zPosition, "Flieger liegen über allen Läufern")
        XCTAssertEqual(air.aimPoint.y, air.position.y + air.lift, accuracy: 0.001)
        // Die Node steht auf dem Schatten, also auf der Fluglinie der Regel.
        let rule = scene.layout.scenePoint(model.sim.map.route(1).position(at: model.state.enemies[0].distance))
        XCTAssertLessThan(hypot(air.position.x - rule.x, air.position.y - rule.y), scene.layout.field * 0.5)
        XCTAssertEqual(air.motion.position.y, air.lift, accuracy: scene.layout.field * 0.2, "die Figur schwebt")
    }

    func testFlyerKicksUpNoDust() {
        XCTAssertEqual(FxStyle.dustSize(.shadowFlyer), 0)
        XCTAssertEqual(FxStyle.laneWidth(.shadowFlyer), FxStyle.laneWidth(.raider))
    }

    func testWatchTowerShootsTheFlyer() throws {
        // Erst eine freie Bauinsel suchen, dann die Fluglinie knapp über sie legen;
        // der Flieger steht anfangs eine halbe Turmreichweite vor der Zelle.
        let plain = Simulation(config: try BalanceConfig.missionOne())
        let cell = try XCTUnwrap((0..<plain.config.map.height).lazy.flatMap { y in
            (2..<plain.config.map.width).lazy.map { Cell(x: $0, y: y) }
        }.first { plain.map.placement(of: $0, occupied: []) == .free })
        let range = try XCTUnwrap(plain.config.stats(of: .watch, level: 1)?.range)
        let flyer = Enemy(id: 1, kind: .shadowFlyer, hp: 60, maxHP: 60,
                          distance: 1 + cell.center.x - range / 2, route: 1)
        let (model, scene, frameTime) = try scene([flyer], over: cell)
        model.enqueue(.build(.watch, cell))
        for _ in 0..<60 { scene.frame(after: frameTime) }
        XCTAssertLessThan(model.state.enemies.first { $0.id == 1 }?.hp ?? 0, 60, "getroffen")
        XCTAssertGreaterThan(scene.fx.stats.arrows, 0, scene.fx.stats.summary)
    }

    func testNameAndPicture() {
        XCTAssertEqual(BattleTexts.enemy(.shadowFlyer, count: 1), "1 Schattenflieger")
        XCTAssertEqual(BattleTexts.enemy(.shadowFlyer, count: 3), "3 Schattenflieger")
        XCTAssertNotNil(BattleSprites.texture(named: BattleSprites.enemyName(.shadowFlyer)), "gemaltes Standbild im Atlas")
    }
}
