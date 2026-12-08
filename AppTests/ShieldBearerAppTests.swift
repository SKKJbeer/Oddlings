import OddlingsCore
import SpriteKit
import XCTest
import UIKit
@testable import Oddlings

/// Darstellung des Schildträgers (R2-C, D-396, D-397): Abprall mit Funken und hellem
/// Klang, Name im Wellenzettel, Neuheit am Knoten, Bild und Licht von Mission 2-4.
@MainActor
final class ShieldBearerAppTests: XCTestCase {
    /// Mission 2-4 mit einem Träger kurz vor der Ecke am Torfeld: Er läuft frontal auf
    /// die Zelle (14, 7) zu, der Wachturm dort schießt ihm auf den Schild.
    private func scene() throws -> (BattleModel, BattleScene, Double) {
        let config = try BalanceConfig.bundledMission(named: "mission-2-4")
        let straight = try XCTUnwrap(config.map.path.firstIndex { $0 == Point(x: 12.5, y: 7.5) })
        let corner = Simulation(config: config).map.route(0).nearest(to: config.map.path[straight]).distance
        var state = Simulation(config: config).newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.waveIndex = config.waves.count - 1
        state.enemies = [Enemy(id: 1, kind: .shieldBearer, hp: 500, maxHP: 500, distance: corner - 0.3)]
        state.nextEntityID = 50
        let model = BattleModel(config: config, seed: 1, autoplay: false, resume: state)
        let scene = BattleScene(model: model)
        scene.controller = BattleController(model: model, interactive: true)
        return (model, scene, 1 / Double(config.simulation.ticksPerSecond))
    }

    func testFrontalShotDeflectsWithSparks() throws {
        let (model, scene, frameTime) = try scene()
        let cell = Cell(x: 14, y: 7)
        XCTAssertLessThan(model.sim.shieldScale(for: 0, in: model.state.enemies, from: cell.center), 1, "frontal")
        model.enqueue(.build(.watch, cell))
        for _ in 0..<20 { scene.frame(after: frameTime) }
        XCTAssertLessThan(model.state.enemies.first { $0.id == 1 }?.hp ?? 500, 500, "getroffen")
        XCTAssertGreaterThan(scene.fx.stats.deflects, 0, scene.fx.stats.summary)
        XCTAssertTrue(scene.fx.stats.summary.contains("deflects="), "E2E liest den Zähler")
    }

    func testDeflectIsThrottledPerEnemy() throws {
        let (_, scene, frameTime) = try scene()
        scene.frame(after: frameTime)
        let node = try XCTUnwrap(scene.enemyNodes[1])
        XCTAssertTrue(scene.fx.deflect(node))
        XCTAssertFalse(scene.fx.deflect(node), "gleich danach kein zweiter Funkenregen")
        XCTAssertEqual(scene.fx.stats.deflects, 1)
    }

    func testDeflectSoundsHigherThanAHit() {
        let requests = SoundMap.requests(for: .deflected)
        XCTAssertEqual(requests.map(\.cue), [.hit])
        XCTAssertGreaterThan(requests.first?.semitones ?? 0, 0, "hell wie Eis, Gegenstück zur Panzerung")
    }

    func testNameNoveltyPictureAndLight() throws {
        XCTAssertEqual(BattleTexts.enemy(.shieldBearer, count: 1), "1 Schildträger")
        XCTAssertEqual(BattleTexts.enemy(.shieldBearer, count: 4), "4 Schildträger")
        XCTAssertEqual(CampaignTexts.novelty(.shieldBearer), "Neu: Schildträger")
        XCTAssertNotNil(BattleSprites.texture(named: BattleSprites.enemyName(.shieldBearer)), "gemaltes Standbild im Atlas")
        XCTAssertEqual(BattleSprites.groundName(missionID: "mission-2-4"), "map_mission24_ground")
        XCTAssertNotNil(UIImage(named: "map_mission24_ground"), "Kampfplatz 2-4 im Bündel")
        XCTAssertNotNil(BattlefieldLight.color(missionID: "mission-2-4"), "Licht 2-4")
    }
}
