import OddlingsCore
import SpriteKit
import XCTest
import UIKit
@testable import Oddlings

/// Darstellung des Stollens (R2-D Teil 2, D-424, D-427, D-428): Im Berg ist die Figur samt
/// Schatten und Leiste weg, am Mundloch blendet sie ein; Neuheit, Bild und Licht von 2-5b.
@MainActor
final class TunnelAppTests: XCTestCase {
    private func config() throws -> BalanceConfig { try BalanceConfig.bundledMission(named: "mission-2-5b") }

    private func scene(at distance: Double) throws -> (BattleScene, Double) {
        let config = try config()
        var state = Simulation(config: config).newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.enemies = [Enemy(id: 1, kind: .raider, hp: 500, maxHP: 500, distance: distance)]
        state.nextEntityID = 50
        let model = BattleModel(config: config, seed: 1, autoplay: false, resume: state)
        let scene = BattleScene(model: model)
        scene.controller = BattleController(model: model, interactive: true)
        return (scene, 1 / Double(config.simulation.ticksPerSecond))
    }

    func testFigureVanishesInsideAndShowsOutside() throws {
        let tunnel = try XCTUnwrap(config().map.tunnels?.first)
        let (inside, frameTime) = try scene(at: (tunnel.from + tunnel.to) / 2)
        inside.frame(after: frameTime)
        XCTAssertEqual(inside.enemiesHidden, 1)
        XCTAssertTrue(inside.artSummary.contains("imberg=1 imbergbisher=1"), inside.artSummary)

        let (outside, _) = try scene(at: tunnel.to + 2)
        outside.frame(after: frameTime)
        XCTAssertEqual(outside.enemiesHidden, 0)
        XCTAssertTrue(outside.artSummary.contains("imberg=0 imbergbisher=0"), outside.artSummary)
    }

    func testVeilCoversShadowAndHealthButNotTheSpawnFade() throws {
        let node = EnemyNode(enemy: Enemy(id: 1, kind: .raider, hp: 10, maxHP: 10, distance: 0), field: 40)
        XCTAssertEqual(node.children, [node.veil], "alle Teile hängen an der Hülle")
        node.exposure = 0
        XCTAssertEqual(node.alpha, 1, "das Erscheinen bleibt beim Knoten selbst")
        XCTAssertEqual(node.veil.alpha, 0)
    }

    func testFadeAtTheMouthIsHalfAField() {
        XCTAssertEqual(BattleStyle.tunnelFade, 0.5)
    }

    func testNoveltyPictureAndLight() throws {
        XCTAssertEqual(CampaignTexts.novelty(.tunnel), "Neu: Stollen")
        XCTAssertEqual(BattleSprites.groundName(missionID: "mission-2-5b"), "map_mission25b_ground")
        XCTAssertNotNil(UIImage(named: "map_mission25b_ground"), "Kampfplatz 2-5b im Bündel")
        XCTAssertNotNil(BattlefieldLight.color(missionID: "mission-2-5b"), "Licht 2-5b")
    }
}
