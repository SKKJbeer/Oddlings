import OddlingsCore
import SpriteKit
import XCTest
import UIKit
@testable import Oddlings

/// Darstellung der Lawine (R2-D, D-414 bis D-418): Warnung am Zettel, Schneebrett mit
/// Staub, Ruck und Donner, liegen bleiben nach dem Laden, Bild und Licht von 2-5a.
@MainActor
final class AvalancheAppTests: XCTestCase {
    private func config() throws -> BalanceConfig { try BalanceConfig.bundledMission(named: "mission-2-5a") }

    /// Stand kurz vor der Lawinenwelle; `fallen` setzt ihn eine Welle weiter.
    private func scene(fallen: Bool = false) throws -> (BattleModel, BattleScene, Double) {
        let config = try config()
        let wave = try XCTUnwrap(config.map.avalanche?.wave)
        var state = Simulation(config: config).newGame(seed: 1)
        state.pendingSpawns = []
        state.waveIndex = fallen ? wave - 1 : wave - 2
        state.nextWaveTick = fallen ? nil : state.tick
        state.enemies = [Enemy(id: 1, kind: .raider, hp: 500, maxHP: 500, distance: 1)]
        state.nextEntityID = 50
        let model = BattleModel(config: config, seed: 1, autoplay: false, resume: state)
        let scene = BattleScene(model: model)
        scene.controller = BattleController(model: model, interactive: true)
        return (model, scene, 1 / Double(config.simulation.ticksPerSecond))
    }

    func testAvalancheFallsWithItsWaveAndShowsTheSlab() throws {
        let (model, scene, frameTime) = try scene()
        XCTAssertNil(scene.fx.layerChild(named: FxDirector.avalancheName), "vorher liegt nichts")
        for _ in 0..<5 { scene.frame(after: frameTime) }
        XCTAssertEqual(scene.fx.stats.avalanches, 1, scene.fx.stats.summary)
        XCTAssertTrue(scene.fx.stats.summary.contains("avalanches=1"), "E2E liest den Zähler")
        XCTAssertNotNil(scene.fx.layerChild(named: FxDirector.avalancheName))
        XCTAssertEqual(model.state.enemies.first { $0.id == 1 }?.route, 1, "vor der Gabel auf den Umweg")
    }

    func testSlabLiesStillAfterLoadingWithoutAnotherFall() throws {
        let (_, scene, frameTime) = try scene(fallen: true)
        scene.frame(after: frameTime)
        XCTAssertNotNil(scene.fx.layerChild(named: FxDirector.avalancheName), "D-416: liegt nach dem Laden")
        XCTAssertEqual(scene.fx.stats.avalanches, 0, "ohne Auftritt")
    }

    func testForecastWarnsOnlyInTheAvalancheWave() throws {
        let config = try config()
        let wave = try XCTUnwrap(config.map.avalanche?.wave)
        for index in config.waves.indices {
            let forecast = try XCTUnwrap(WaveForecast(waves: config.waves, index: index, map: config.map))
            XCTAssertEqual(forecast.avalanche, index == wave - 1, "Welle \(index + 1)")
            XCTAssertEqual(BattleTexts.forecast(forecast).contains("Lawine"), index == wave - 1)
        }
        let other = try BalanceConfig.bundledMission(named: "mission-2-4")
        XCTAssertFalse(WaveForecast(waves: other.waves, index: 0, map: other.map)?.avalanche ?? true)
    }

    func testSoundHapticNoveltyPictureAndLight() throws {
        let requests = SoundMap.requests(for: .avalanche)
        XCTAssertFalse(requests.isEmpty)
        XCTAssertTrue(requests.allSatisfy { $0.semitones < 0 }, "grollt tief")
        XCTAssertEqual(FeedbackPlayer.haptic(for: .avalancheFell(rerouted: [])), .heavy)
        XCTAssertEqual(CampaignTexts.novelty(.avalanche), "Neu: Lawine")
        XCTAssertNotNil(BattleSprites.texture(named: BattleSprites.avalancheName), "Schneebrett im Bündel")
        XCTAssertEqual(BattleSprites.groundName(missionID: "mission-2-5a"), "map_mission25a_ground")
        XCTAssertNotNil(UIImage(named: "map_mission25a_ground"), "Kampfplatz 2-5a im Bündel")
        XCTAssertNotNil(BattlefieldLight.color(missionID: "mission-2-5a"), "Licht 2-5a")
    }
}
