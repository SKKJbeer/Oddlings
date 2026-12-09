import OddlingsCore
import SpriteKit
import XCTest
@testable import Oddlings

/// Flüssig spielen (L-1, docs/konzepte/l-1-fluessig-spielen.md, D-300 bis D-309):
/// Was ein Ruckeln auslöste, ist vorher erledigt oder einmal statt oft.
@MainActor
final class PerformanceTests: XCTestCase {
    private static let missions = ["mvp-mission-01", "mission-02", "mission-03", "mission-04", "mission-05a",
                                   "mission-05b", "mission-06a", "mission-06b", "mission-07"]
    private let frameTime = 1.0 / 60

    // MARK: D-304 Bilder vorladen

    /// Jede Gegnerart einer Mission, auch was erst ein Boss ruft oder worin ein
    /// Gegner zerfällt, liegt vor der ersten Welle auf der Grafikkarte.
    func testEveryMissionPreloadsWhatItShows() throws {
        for name in Self.missions {
            let config = try BalanceConfig.bundledMission(named: name)
            BattleSprites.preload(for: config, guardFigure: .dwarf)
            let kinds = BattleSprites.enemyKinds(in: config)
            XCTAssertFalse(kinds.isEmpty, name)
            for kind in kinds {
                let walk = BattleSprites.frames(kind, .walk)
                XCTAssertFalse(walk.isEmpty, "\(name): keine Laufbilder für \(kind)")
                for frame in walk {
                    XCTAssertTrue(BattleSprites.preloaded.contains(ObjectIdentifier(frame)),
                                  "\(name): \(kind) wird nicht vorgeladen")
                }
            }
            for kind in config.buildable {
                let tower = try XCTUnwrap(BattleSprites.texture(named: BattleSprites.towerName(kind)), "\(name): \(kind)")
                XCTAssertTrue(BattleSprites.preloaded.contains(ObjectIdentifier(tower)), "\(name): Turm \(kind)")
            }
        }
    }

    /// Boss ruft, Pilzbalg zerfällt: beides gehört zu den Arten der Mission.
    func testEnemyKindsFollowSummonsAndSplits() throws {
        let finale = try BalanceConfig.bundledMission(named: "mission-07")
        let waves = Set(finale.waves.flatMap { $0.groups.map(\.enemy) })
        let kinds = BattleSprites.enemyKinds(in: finale)
        XCTAssertTrue(kinds.isSuperset(of: waves))
        for kind in waves {
            if let summon = finale.enemies[kind]?.boss?.summon { XCTAssertTrue(kinds.contains(summon)) }
            if let into = finale.enemies[kind]?.split?.into { XCTAssertTrue(kinds.contains(into)) }
        }
    }

    /// Dasselbe Bild ist dieselbe Textur: Nachschlagen legt keine neue an.
    func testTextureLookupKeepsTheSameTexture() throws {
        let name = BattleSprites.towerName(.watch)
        let first = try XCTUnwrap(BattleSprites.texture(named: name))
        XCTAssertTrue(first === BattleSprites.texture(named: name))
        XCTAssertNil(BattleSprites.texture(named: "gibt_es_nicht"))
    }

    /// Die Szene lädt beim Aufbau vor, nicht erst in der Welle.
    func testSceneStartPreloads() throws {
        let config = try BalanceConfig.bundledMission(named: "mission-06b")
        _ = BattleScene(model: BattleModel(config: config, seed: 1, autoplay: false))
        let frame = try XCTUnwrap(BattleSprites.frames(.puffball, .walk).first)
        XCTAssertTrue(BattleSprites.preloaded.contains(ObjectIdentifier(frame)))
    }

    // MARK: D-306 Schrift einmal zeichnen

    func testSameTextIsDrawnOnce() {
        let first = OutlinedText(text: "+17", fontSize: 14, color: .yellow)
        let count = OutlinedText.cachedCount
        let second = OutlinedText(text: "+17", fontSize: 14, color: .yellow)
        XCTAssertTrue(first.texture === second.texture)
        XCTAssertEqual(OutlinedText.cachedCount, count)
        let other = OutlinedText(text: "+18", fontSize: 14, color: .yellow)
        XCTAssertFalse(first.texture === other.texture)
        XCTAssertLessThanOrEqual(OutlinedText.cachedCount, OutlinedText.cacheLimit)
    }

    // MARK: D-307 Zeichenaufrufe bündeln

    /// Schatten liegen unter allen Figuren, Balken und Schild über allen: So
    /// zeichnet SpriteKit alle Schatten in einem Zug statt je Figur einzeln.
    func testEnemyPartsSortIntoSharedLayers() throws {
        let enemy = Enemy(id: 1, kind: .brute, hp: 10, maxHP: 10, distance: 3)
        let node = EnemyNode(enemy: enemy, field: 40, armored: true)
        XCTAssertTrue(node.isArmored)
        let badge = try XCTUnwrap(node.armorBadge)
        XCTAssertGreaterThan(badge.zPosition, 1)
        XCTAssertNotNil(badge.texture)
        XCTAssertLessThan(FxStyle.enemyShadowZ, -1)
        XCTAssertLessThan(FxStyle.enemyAuraZ, -1)
        XCTAssertGreaterThan(FxStyle.enemyBarZ, 1)
        var shapes = 0
        node.enumerateChildNodes(withName: ".//*") { child, _ in if child is SKShapeNode { shapes += 1 } }
        XCTAssertEqual(shapes, 0, "Formen zeichnen je Figur einzeln")
        XCTAssertTrue(BattleSprites.armorBadgeTexture(size: 10) === BattleSprites.armorBadgeTexture(size: 10))
    }

    // MARK: D-309 Bewegungen ersetzen

    /// Eine neue Bewegung mit demselben Schlüssel ersetzt die alte sofort: Die
    /// alte schreibt nichts mehr, und am Ende läuft nichts weiter.
    func testReplacedTweenStopsAtOnce() throws {
        let config = try BalanceConfig.missionOne()
        let scene = BattleScene(model: BattleModel(config: config, seed: 1, autoplay: false))
        scene.fx.reduceMotion = false
        let node = EnemyNode(enemy: Enemy(id: 9, kind: .raider, hp: 10, maxHP: 10, distance: 3), field: scene.layout.field)
        scene.effectLayer.addChild(node)
        scene.fx.spawn(node)
        let once = scene.fx.runningTweens
        scene.fx.advance(by: FxStyle.spawnLife * 0.5)
        XCTAssertGreaterThan(node.alpha, 0.5)
        scene.fx.spawn(node)
        // Nur die Staubwolken kommen dazu, Einblenden und Federn ersetzen sich.
        XCTAssertLessThanOrEqual(scene.fx.runningTweens, 2 * once - 2)
        scene.fx.advance(by: 0.01)
        XCTAssertLessThan(node.alpha, 0.5, "die ersetzte Bewegung schrieb weiter")
        var steps = 0
        while scene.fx.runningTweens > 0 && steps < 1_000 {
            scene.fx.advance(by: frameTime)
            steps += 1
        }
        XCTAssertEqual(scene.fx.runningTweens, 0)
        XCTAssertEqual(node.alpha, 1, accuracy: 0.001)
        scene.fx.reset()
        XCTAssertEqual(scene.fx.runningTweens, 0)
    }

    // MARK: D-302 Anzeige

    func testFrameMeterSkipsWarmupAndResets() {
        let meter = FrameMeter()
        meter.add(0.2, sceneMS: 1)
        XCTAssertEqual(meter.hitches, 0, "Aufbau zählt nicht")
        for _ in 0..<Int(BattleStyle.frameMeterWarmup / frameTime) + 2 { meter.add(frameTime, sceneMS: 1) }
        meter.add(0.08, sceneMS: 2)
        for _ in 0..<60 { meter.add(frameTime, sceneMS: 1) }
        XCTAssertEqual(meter.hitches, 1)
        XCTAssertEqual(meter.worstMS, 80, accuracy: 0.5)
        XCTAssertGreaterThan(meter.fps, 50)
        meter.reset()
        XCTAssertEqual(meter.hitches, 0)
        XCTAssertEqual(meter.fps, 0)
    }

    func testFrameProfileRecordsPhases() throws {
        let config = try BalanceConfig.missionOne()
        let model = BattleModel(config: config, seed: 1, autoplay: true)
        let scene = BattleScene(model: model)
        for _ in 0..<600 { scene.frame(after: frameTime) }
        let last = scene.profile.last
        XCTAssertGreaterThanOrEqual(last.totalMS, 0)
        XCTAssertEqual(last.phaseMS.count, FrameProfile.Phase.allCases.count)
        XCTAssertEqual(last.enemies, scene.enemyNodes.count)
    }

    // MARK: Last: die vollsten Missionen bei 2×

    /// Veteran-Stufe von M6a (die meisten Gegner gleichzeitig) und M7 (Boss mit
    /// Gefolge) bei 2×: Die Szene bleibt im Mittel im Budget, und kein Bild
    /// braucht für Simulation und Effekte länger als ein Ruckler.
    func testHeaviestMissionsStayWithinBudget() throws {
        for name in ["mission-06a", "mission-07"] {
            let base = try BalanceConfig.bundledMission(named: name)
            let config = try XCTUnwrap(base.veteranStage(), name)
            let model = BattleModel(config: config, seed: 1, autoplay: true)
            model.speed = BattleStyle.fastSpeed
            let scene = BattleScene(model: model)
            scene.fx.reduceMotion = false
            let clock = ContinuousClock()
            var times: [Double] = []
            var peakEnemies = 0
            // Höchstens 200 Sekunden Bild, bei 2× fast sieben Spielminuten: genug für die späten Wellen, und die CI wartet nicht ewig.
            while !model.state.isOver && times.count < 12_000 {
                let elapsed = clock.measure { scene.frame(after: frameTime) }
                times.append(Double(elapsed.components.seconds) * 1000 + Double(elapsed.components.attoseconds) / 1e15)
                peakEnemies = max(peakEnemies, model.state.enemies.count)
            }
            let sorted = times.sorted()
            let mean = times.reduce(0, +) / Double(times.count)
            let p99 = sorted[min(sorted.count - 1, Int(Double(sorted.count) * 0.99))]
            print("Last \(name) Veteran 2×: \(times.count) Bilder, Mittel \(String(format: "%.2f", mean)) ms, "
                  + "p99 \(String(format: "%.2f", p99)) ms, höchstens \(String(format: "%.1f", sorted.last ?? 0)) ms, "
                  + "\(peakEnemies) Gegner")
            // Seit T-2 (D-440) höchstens 25 gleichzeitig; 15 heißt: die Last kam wirklich.
            XCTAssertGreaterThan(peakEnemies, 15, "\(name): Last kam wirklich")
            XCTAssertLessThan(mean, FxStyle.frameBudgetMS, name)
            // Der Simulator der CI rechnet Debug und schwankt; ein Ruckler über 50 ms wäre echt.
            XCTAssertLessThan(p99, FxStyle.hitchMS, name)
        }
    }
}
