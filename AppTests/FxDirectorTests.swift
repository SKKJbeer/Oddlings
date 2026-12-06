import OddlingsCore
import SpriteKit
import XCTest
import UIKit
@testable import Oddlings

/// Effekte an Ereignissen (D-050): Jedes Ereignis spielt seinen Effekt,
/// Effekte enden und räumen auf, Pause hält sie an, Neustart räumt ab.
/// Alles ohne Bildschirm, weil der Director auf der eigenen Uhr läuft.
@MainActor
final class FxDirectorTests: XCTestCase {
    private lazy var config: BalanceConfig = try! BalanceConfig.missionOne()
    private let frameTime = 1.0 / 60

    private func scene(autoplay: Bool) -> BattleScene {
        let scene = BattleScene(model: BattleModel(config: config, seed: 1, autoplay: autoplay))
        // Wie auf dem Gerät mit „Bewegung reduzieren" aus.
        scene.fx.reduceMotion = false
        return scene
    }

    private func run(_ scene: BattleScene, seconds: Double) {
        for _ in 0..<Int(seconds / frameTime) { scene.frame(after: frameTime) }
    }

    private func runMission(_ scene: BattleScene) {
        var frames = 0
        while !scene.model.state.isOver && frames < 200_000 {
            scene.frame(after: frameTime)
            frames += 1
        }
        XCTAssertTrue(scene.model.state.isOver)
    }

    /// Die Zelle, von der ein Wachturm den Weg am besten erreicht.
    private func cellNearPath(_ model: BattleModel) -> Cell {
        let path = model.sim.map.path
        return model.sim.map.buildableCells.min { path.distance(from: $0.center) < path.distance(from: $1.center) }!
    }

    func testWholeMissionPlaysEveryEffect() {
        let scene = scene(autoplay: true)
        runMission(scene)
        // Die Münzen des letzten Treffers kommen erst beim Platzen.
        run(scene, seconds: 1)
        let stats = scene.fx.stats
        XCTAssertEqual(scene.model.state.outcome, .won)
        XCTAssertGreaterThan(stats.arrows, 0, stats.summary)
        XCTAssertGreaterThan(stats.bolts, 0, stats.summary)
        XCTAssertGreaterThan(stats.combos, 0, "Sporenfunke (E2): \(stats.summary)")
        XCTAssertGreaterThan(stats.spores, 0, stats.summary)
        XCTAssertGreaterThan(stats.hits, 0, stats.summary)
        XCTAssertGreaterThan(stats.deaths, 0, stats.summary)
        // Ein gebündelter Tod bringt eine Münze statt aller (D-183).
        XCTAssertEqual(stats.coins, (stats.deaths - stats.merged) * FxStyle.coinsPerKill + stats.merged,
                       "jede Münze kam, keine entfiel: \(stats.summary)")
        XCTAssertEqual(stats.builds, scene.model.state.towers.count, stats.summary)
        XCTAssertGreaterThan(stats.spawns, 0, stats.summary)
    }

    /// Nach dem Ende läuft nichts weiter: kein Tween, kein Sprite außerhalb des
    /// Pools, Effektebene leer, keine sterbenden Gegner mehr.
    func testEffectsEndAndSpritesReturnToPool() {
        let scene = scene(autoplay: true)
        runMission(scene)
        run(scene, seconds: 4)
        XCTAssertEqual(scene.fx.runningTweens, 0)
        XCTAssertEqual(scene.fx.activeSprites, 0)
        XCTAssertGreaterThan(scene.fx.pooledSprites, 0, "Sprites wurden wiederverwendet")
        XCTAssertTrue(scene.effectLayer.children.isEmpty, "\(scene.effectLayer.children)")
        var enemies = 0
        scene.enumerateChildNodes(withName: "//enemy_*") { _, _ in enemies += 1 }
        XCTAssertEqual(enemies, scene.model.state.enemies.count)
    }

    func testLeaksShakeTheFortress() {
        let scene = scene(autoplay: false)
        runMission(scene)
        XCTAssertEqual(scene.model.state.outcome, .lost)
        XCTAssertGreaterThan(scene.fx.stats.leaks, 0)
    }

    func testPauseFreezesEffects() {
        let scene = scene(autoplay: true)
        var frames = 0
        while scene.fx.runningTweens == 0 && frames < 20_000 {
            scene.frame(after: frameTime)
            frames += 1
        }
        XCTAssertGreaterThan(scene.fx.runningTweens, 0)
        scene.model.paused = true
        let time = scene.fx.time, tweens = scene.fx.runningTweens, sprites = scene.fx.activeSprites
        run(scene, seconds: 2)
        XCTAssertEqual(scene.fx.time, time)
        XCTAssertEqual(scene.fx.runningTweens, tweens)
        XCTAssertEqual(scene.fx.activeSprites, sprites)
    }

    func testRestartClearsEffects() {
        let scene = scene(autoplay: true)
        run(scene, seconds: 50)
        XCTAssertGreaterThan(scene.fx.stats.deaths, 0)
        scene.restart()
        XCTAssertEqual(scene.fx.runningTweens, 0)
        XCTAssertEqual(scene.fx.activeSprites, 0)
        XCTAssertTrue(scene.effectLayer.children.isEmpty)
        var enemies = 0
        scene.enumerateChildNodes(withName: "//enemy_*") { _, _ in enemies += 1 }
        XCTAssertEqual(enemies, 0)
    }

    /// Die Simulation trifft sofort, der Pfeil braucht Zeit: Aufblitzen wartet
    /// auf die Ankunft.
    func testArrowDelaysHitFlashUntilArrival() throws {
        let scene = scene(autoplay: false)
        let model = scene.model
        model.enqueue(.build(.watch, cellNearPath(model)))
        model.enqueue(.callNextWave)
        var target: EnemyNode?
        for _ in 0..<20_000 {
            scene.frame(after: frameTime)
            for case .towerFired(_, let targets) in scene.lastEvents { target = targets.first.flatMap { scene.enemyNodes[$0] } }
            if target != nil { break }
        }
        let enemy = try XCTUnwrap(target, "Wachturm hat geschossen")
        let arrival = try XCTUnwrap(scene.fx.arrival(for: enemy.enemyID),
                                    "Pfeil unterwegs: \(scene.fx.stats.summary) Zeit \(scene.fx.time) Ereignisse \(scene.lastEvents)")
        XCTAssertGreaterThan(arrival, scene.fx.time, "Pfeil fliegt noch")
        XCTAssertEqual(enemy.flash?.alpha ?? -1, 0, accuracy: 0.001, "noch kein Aufblitzen")
        var flashed = false
        while scene.fx.time < arrival + 0.1 {
            scene.frame(after: frameTime)
            if (enemy.flash?.alpha ?? 0) > 0.1 { flashed = true }
        }
        XCTAssertTrue(flashed, "blitzt bei Ankunft")
        XCTAssertNil(scene.fx.arrival(for: enemy.enemyID))
    }

    /// Bau wächst aus dem Boden, mit Gerüst, das danach verschwindet (A-2);
    /// Verkauf versinkt, danach ist der Turm ganz weg. Die Szene hat dabei
    /// immer genau eine Node je Turm im Zustand.
    func testBuildRisesAndSellSinks() throws {
        let scene = scene(autoplay: false)
        let model = scene.model
        model.enqueue(.build(.watch, cellNearPath(model)))
        scene.frame(after: 1.0 / Double(config.simulation.ticksPerSecond))
        let tower = try XCTUnwrap(scene.towerNodes.values.first)
        XCTAssertLessThan(tower.lift.yScale, 0.5, "wächst aus dem Boden, fällt nicht")
        XCTAssertEqual(tower.lift.position.y, 0, accuracy: 0.001, "steht auf der Zelle, kein Fall")
        XCTAssertEqual(tower.children.filter { $0.name == "build.scaffold" }.count, 3, "Gerüst steht")
        run(scene, seconds: FxStyle.buildLife + 0.1)
        XCTAssertTrue(tower.children.allSatisfy { $0.name != "build.scaffold" }, "Gerüst ist weg")
        XCTAssertEqual(tower.lift.position.y, 0, accuracy: 0.001)
        XCTAssertEqual(tower.lift.alpha, 1, accuracy: 0.001)
        XCTAssertEqual(tower.lift.yScale, 1, accuracy: 0.01)
        XCTAssertEqual(scene.fx.stats.builds, 1)

        model.enqueue(.sell(towerID: tower.towerID))
        var frames = 0
        while scene.fx.stats.sells == 0 && frames < 100 {
            scene.frame(after: frameTime)
            frames += 1
        }
        XCTAssertTrue(scene.towerNodes.isEmpty)
        XCTAssertNotNil(tower.parent, "versinkt noch")
        run(scene, seconds: FxStyle.sellLife + 0.1)
        XCTAssertNil(tower.parent)
    }

    /// Aufwerten und Spezialisieren haben je einen eigenen Auftritt (A-2, P3)
    /// und enden sauber: Der Turm steht danach unverzerrt und voll sichtbar da.
    func testUpgradeAndSpecializeEndCleanly() throws {
        var special = try BalanceConfig.bundledMission(named: "mission-05a")
        special.mission.startGold = 1_000
        special.mission.firstWaveDelay = 600
        let scene = BattleScene(model: BattleModel(config: special, seed: 1, autoplay: false))
        scene.fx.reduceMotion = false
        let model = scene.model
        model.enqueue(.build(.watch, cellNearPath(model)))
        run(scene, seconds: FxStyle.buildLife + 0.1)
        let tower = try XCTUnwrap(scene.towerNodes.values.first)

        model.enqueue(.upgrade(towerID: tower.towerID))
        scene.frame(after: frameTime)
        XCTAssertEqual(scene.fx.stats.upgrades, 1, scene.fx.stats.summary)
        XCTAssertEqual(scene.fx.stats.specializations, 0, "Stufe II ist keine Spezialisierung")
        var stretched = false
        for _ in 0..<Int(FxStyle.upgradeLife / frameTime) {
            scene.frame(after: frameTime)
            if tower.lift.yScale > 1.02 { stretched = true }
        }
        XCTAssertTrue(stretched, "streckt sich beim Aufwerten")
        run(scene, seconds: 0.2)
        XCTAssertEqual(tower.lift.yScale, 1, accuracy: 0.001)
        XCTAssertEqual(tower.lift.xScale, 1, accuracy: 0.001)

        model.enqueue(.specialize(towerID: tower.towerID, .volley))
        scene.frame(after: frameTime)
        XCTAssertEqual(model.state.towers.first?.specialization, .volley)
        XCTAssertEqual(scene.fx.stats.specializations, 1, scene.fx.stats.summary)
        var sank = false
        for _ in 0..<Int(FxStyle.specializeLife / frameTime) {
            scene.frame(after: frameTime)
            if tower.lift.position.y < -1 { sank = true }
        }
        XCTAssertTrue(sank, "sinkt kurz in den Boden")
        run(scene, seconds: 0.2)
        XCTAssertEqual(tower.lift.position.y, 0, accuracy: 0.001)
        XCTAssertEqual(tower.lift.yScale, 1, accuracy: 0.001)
        XCTAssertEqual(tower.lift.alpha, 1, accuracy: 0.001)
    }

    /// Gegner laufen: Sie heben ab, landen, stauchen und blicken in Laufrichtung.
    func testEnemiesHopAndFaceTheirWay() throws {
        let scene = scene(autoplay: false)
        scene.model.enqueue(.callNextWave)
        var lifts: [CGFloat] = [], scales: [CGFloat] = []
        var enemy: EnemyNode?
        for _ in 0..<3_000 {
            scene.frame(after: frameTime)
            if enemy == nil { enemy = scene.enemyNodes.values.first }
            guard let enemy, enemy.parent != nil else { continue }
            lifts.append(enemy.motion.position.y)
            scales.append(enemy.motion.yScale)
            if lifts.count > 120 { break }
        }
        let node = try XCTUnwrap(enemy)
        XCTAssertGreaterThan(lifts.max() ?? 0, lifts.min() ?? 0, "hüpft")
        XCTAssertLessThan(scales.min() ?? 1, 1, "staucht beim Aufsetzen")
        // Mission 1 beginnt links und läuft nach rechts.
        XCTAssertEqual(node.facing, 1)
        XCTAssertGreaterThan(node.motion.xScale, 0)
    }

    // MARK: Festungsfähigkeit

    /// Szene mit Mitspieler-Steuerung, damit ein Wurf wie auf dem Gerät läuft.
    private func abilityScene(_ race: Race?) throws -> (BattleScene, BattleController) {
        var config = try BalanceConfig.missionOne()
        if let race { config = config.applying(try XCTUnwrap(try RaceTable.bundled()[race])) }
        let model = BattleModel(config: config, seed: 1, autoplay: false)
        let controller = BattleController(model: model, interactive: true)
        let scene = BattleScene(model: model)
        scene.fx.reduceMotion = false
        scene.controller = controller
        return (scene, controller)
    }

    /// Wirft auf den vordersten Gegner, sobald einer weit genug gelaufen ist.
    private func castOnFirstEnemy(_ scene: BattleScene, _ controller: BattleController) throws {
        let model = scene.model
        model.enqueue(.callNextWave)
        var frames = 0
        while (model.state.enemies.first?.distance ?? 0) < 3 && frames < 20_000 {
            scene.frame(after: frameTime)
            frames += 1
        }
        let enemy = try XCTUnwrap(model.state.enemies.first, "Gegner läuft")
        controller.toggleAim()
        controller.cast(at: model.sim.map.path.position(at: enemy.distance + 0.8))
    }

    /// Steinregen: erst Warnung mit fallenden Felsen, dann Einschlag mit
    /// Wackeln; Getroffene zeigen Sternchen, solange sie betäubt sind.
    func testStoneRainWarnsStrikesAndStuns() throws {
        let (scene, controller) = try abilityScene(nil)
        XCTAssertEqual(scene.model.sim.config.ability?.kind, .stoneRain)
        try castOnFirstEnemy(scene, controller)
        // Der Wurf geht mit dem nächsten Simulationsschritt raus (30/s).
        for _ in 0..<4 where scene.fx.stats.casts == 0 { scene.frame(after: frameTime) }
        XCTAssertEqual(scene.fx.stats.casts, 1, scene.fx.stats.summary)
        XCTAssertEqual(scene.fx.stats.impacts, 0, "Einschlag erst nach der Warnzeit")
        var shook = false, stunned = false
        for _ in 0..<Int(2 / frameTime) {
            scene.frame(after: frameTime)
            if scene.fx.stats.impacts > 0 && scene.fx.world.position != .zero { shook = true }
            if scene.enemyNodes.values.contains(where: \.showsStun) { stunned = true }
        }
        XCTAssertEqual(scene.fx.stats.impacts, 1, scene.fx.stats.summary)
        XCTAssertTrue(shook, "Einschlag wackelt")
        XCTAssertTrue(stunned, "Getroffene zeigen Sternchen")
        for _ in 0..<Int(2 / frameTime) { scene.frame(after: frameTime) }
        XCTAssertFalse(scene.enemyNodes.values.contains(where: \.showsStun), "Sternchen gehen mit der Betäubung")
    }

    /// Mondmal: Licht statt Felsen, kein Wackeln.
    func testMoonMarkGlowsWithoutShaking() throws {
        let (scene, controller) = try abilityScene(.elves)
        try castOnFirstEnemy(scene, controller)
        var shook = false
        for _ in 0..<Int(1.5 / frameTime) {
            scene.frame(after: frameTime)
            if scene.fx.world.position != .zero { shook = true }
        }
        XCTAssertEqual(scene.fx.stats.casts, 1, scene.fx.stats.summary)
        XCTAssertEqual(scene.fx.stats.impacts, 1, scene.fx.stats.summary)
        XCTAssertFalse(shook)
        XCTAssertTrue(scene.enemyNodes.values.contains(where: \.showsMoonMark), "Mal am Gegner")
    }

    /// Bollwerk: Mauer schießt federnd hoch, steht, versinkt am Ende und ist
    /// danach ganz weg.
    func testBulwarkRisesStandsAndSinks() throws {
        let (scene, controller) = try abilityScene(.dwarves)
        let model = scene.model
        controller.toggleAim()
        controller.cast(at: model.sim.map.path.position(at: model.sim.map.path.length / 3))
        for _ in 0..<4 where scene.fx.stats.walls == 0 { scene.frame(after: frameTime) }
        let wall = try XCTUnwrap(scene.effectLayer.childNode(withName: BattleScene.wallName))
        XCTAssertLessThan(wall.xScale, 0.6, "wächst aus dem Boden")
        XCTAssertEqual(scene.fx.stats.walls, 1)
        var overshoot = false
        for _ in 0..<Int(FxStyle.wallRise / frameTime) + 2 {
            scene.frame(after: frameTime)
            if wall.xScale > 1.01 { overshoot = true }
        }
        XCTAssertTrue(overshoot, "federt nach")
        XCTAssertEqual(wall.xScale, 1, accuracy: 0.001)
        while model.state.ability.barrier != nil && !model.state.isOver { scene.frame(after: frameTime) }
        XCTAssertNotNil(wall.parent, "versinkt noch")
        run(scene, seconds: FxStyle.wallFall + 0.1)
        XCTAssertNil(wall.parent, "danach weg")
    }

    // MARK: Bildfolgen (FX 02)

    /// Wartet, bis ein Plünderer läuft, und gibt ihn zurück.
    private func walkingRaider(_ scene: BattleScene) throws -> EnemyNode {
        scene.model.enqueue(.callNextWave)
        for _ in 0..<5_000 {
            scene.frame(after: frameTime)
            if let raider = scene.enemyNodes.values.first(where: { $0.kind == .raider }) { return raider }
        }
        throw XCTSkip("keine Plünderer in der ersten Welle")
    }

    /// Der Plünderer setzt beim Laufen die Beine: Das Bild wechselt mit der
    /// Strecke und läuft durch alle acht Bilder der Folge.
    func testRaiderStepsThroughHisWalkFrames() throws {
        let scene = scene(autoplay: false)
        let raider = try walkingRaider(scene)
        XCTAssertTrue(raider.hasFrames)
        var seen = Set<Int>()
        for _ in 0..<600 where raider.parent != nil {
            scene.frame(after: frameTime)
            seen.insert(raider.walkIndex)
        }
        XCTAssertEqual(seen, Set(0..<8), "alle Laufbilder")
        let body = try XCTUnwrap(raider.body as? SKSpriteNode)
        XCTAssertTrue(body.texture === raider.shownWalkFrames[raider.walkIndex] || raider.holdsFrame)
    }

    /// Steht die Simulation (Pause), bleibt auch das Laufbild stehen.
    func testRaiderFrameStandsStillWhenPaused() throws {
        let scene = scene(autoplay: false)
        let raider = try walkingRaider(scene)
        scene.model.paused = true
        let index = raider.walkIndex
        run(scene, seconds: 1)
        XCTAssertEqual(raider.walkIndex, index)
    }

    /// Ein Treffer spielt das Zucken und gibt das Bild danach an den Lauf zurück.
    func testHitPlaysFlinchAndReturnsToWalking() throws {
        let scene = scene(autoplay: false)
        let raider = try walkingRaider(scene)
        scene.fx.hit(raider)
        scene.frame(after: frameTime)
        XCTAssertTrue(raider.holdsFrame, "Zucken hält das Bild")
        let body = try XCTUnwrap(raider.body as? SKSpriteNode)
        XCTAssertTrue(raider.hitFrames.contains { $0 === body.texture })
        XCTAssertEqual(scene.fx.stats.flinches, 1)
        run(scene, seconds: FxStyle.hitFramesLife + 0.1)
        XCTAssertFalse(raider.holdsFrame, "zurück zum Lauf")
    }

    /// Beim Tod kippt der Plünderer um (letztes Sturzbild), statt zu
    /// zerplatzen, und verschwindet danach ganz.
    func testDeathPlaysFallAndRemovesTheRaider() throws {
        let scene = scene(autoplay: false)
        let raider = try walkingRaider(scene)
        raider.removeFromParent()
        scene.effectLayer.addChild(raider)
        scene.fx.death(raider, reward: 1)
        run(scene, seconds: FxStyle.deathFramesLife * 0.95)
        let body = try XCTUnwrap(raider.body as? SKSpriteNode)
        XCTAssertTrue(body.texture === raider.dieFrames.last, "liegt am Ende")
        XCTAssertEqual(raider.reaction.xScale, 1, accuracy: 0.001, "kein Stauchen")
        XCTAssertEqual(scene.fx.stats.falls, 1)
        run(scene, seconds: FxStyle.deathLife + 0.2)
        XCTAssertNil(raider.parent, "danach weg")
    }

    // MARK: Sporenfunke und Einstieg (P2-8)

    /// Farben nach Anteilen vergleichen: SpriteKit gibt `color` im eigenen
    /// Farbraum zurück, ein `==` mit der gesetzten Farbe schlägt dann fehl.
    private func same(_ a: SKColor, _ b: SKColor) -> Bool {
        var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 0
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 0
        guard a.getRed(&ar, green: &ag, blue: &ab, alpha: &aa), b.getRed(&br, green: &bg, blue: &bb, alpha: &ba) else {
            return false
        }
        return abs(ar - br) < 0.01 && abs(ag - bg) < 0.01 && abs(ab - bb) < 0.01 && abs(aa - ba) < 0.01
    }

    /// Ein Blitz in ein verlangsamtes Ziel: Das Glied leuchtet in der Farbe des
    /// Funkens und ist dicker als ein normales.
    func testSparkLinkIsGreenAndThicker() {
        let scene = scene(autoplay: false)
        let field = scene.layout.field
        let tower = TowerNode(tower: Tower(id: 1, kind: .lightning, cell: Cell(x: 0, y: 0), cooldownTicks: 0, spent: 1),
                              field: field)
        let enemy = Enemy(id: 7, kind: .raider, hp: 10, maxHP: 10, distance: 3, slow: SlowEffect(factor: 0.5, untilTick: 99))
        let slowed = EnemyNode(enemy: enemy, field: field)
        slowed.show(enemy)
        let plain = EnemyNode(enemy: Enemy(id: 8, kind: .raider, hp: 10, maxHP: 10, distance: 5), field: field)
        plain.position = CGPoint(x: 200, y: 100)
        for node in [tower, slowed, plain] { scene.effectLayer.addChild(node) }
        // Vor dem Blitz: Das erste Glied schlägt ohne Verzögerung ein.
        var called: [CGPoint] = []
        scene.fx.onCombo = { called.append($0) }
        scene.fx.bolt(from: tower, through: [slowed, plain])
        scene.fx.advance(by: 0.001)
        let glows = scene.effectLayer.children.compactMap { $0 as? SKSpriteNode }.filter { $0.zPosition == 3 }
        XCTAssertTrue(glows.contains { same($0.color, FxStyle.comboColor) && abs($0.size.height - FxStyle.comboGlowWidth * field) < 0.01 },
                      "grünes, dickes Glied in das verlangsamte Ziel")
        XCTAssertFalse(glows.contains { same($0.color, FxStyle.comboColor) && abs($0.size.height - FxStyle.boltGlowWidth * field) < 0.01 })
        run(scene, seconds: 0.5)
        XCTAssertEqual(scene.fx.stats.combos, 1, "nur das verlangsamte Ziel sprüht")
        XCTAssertEqual(called.count, 1)
    }

    /// „Sporenfunke!“ springt je Mission einmal auf; der Satz darunter kommt nur
    /// einmal je Gerät und nur im eigenen Spiel.
    func testCalloutOncePerMissionSentenceOnceEver() {
        let name = "FxDirectorTests-\(UUID().uuidString)"
        addTeardownBlock { UserDefaults(suiteName: name)?.removePersistentDomain(forName: name) }
        let memory = GuideMemory(defaults: UserDefaults(suiteName: name)!)
        let scene = scene(autoplay: true)
        scene.controller = BattleController(model: scene.model, interactive: true, memory: memory)
        runMission(scene)
        run(scene, seconds: 4)
        XCTAssertGreaterThan(scene.fx.stats.combos, 1, scene.fx.stats.summary)
        XCTAssertEqual(scene.fx.stats.callouts, 1, scene.fx.stats.summary)
        XCTAssertEqual(scene.fx.stats.sentences, 1, scene.fx.stats.summary)
        XCTAssertTrue(memory.seen(.spark))

        scene.restart()
        runMission(scene)
        run(scene, seconds: 4)
        XCTAssertEqual(scene.fx.stats.callouts, 2, "neue Mission, neues Wort")
        XCTAssertEqual(scene.fx.stats.sentences, 1, "der Satz kommt nie wieder")
        XCTAssertTrue(scene.effectLayer.children.isEmpty, "Wort und Satz sind weg")
    }

    /// Die Hand tippt in Schleife, bis sie weggenommen wird; danach läuft nichts weiter.
    func testGuideHandLoopsUntilCleared() {
        let scene = scene(autoplay: false)
        scene.fx.guideTap(at: CGPoint(x: 100, y: 100))
        run(scene, seconds: FxStyle.guidePeriod * 3.5)
        XCTAssertTrue(scene.fx.showsGuide, "läuft nach drei Tippern weiter")
        let before = scene.fx.runningTweens
        XCTAssertGreaterThan(before, 0)
        // Pause: Die Uhr steht, die Hand auch.
        let hand = scene.effectLayer.childNode(withName: FxDirector.guideName)?.childNode(withName: "hand")
        let position = hand?.position
        scene.fx.advance(by: 0)
        XCTAssertEqual(hand?.position, position)
        scene.fx.clearGuide()
        XCTAssertFalse(scene.fx.showsGuide)
        run(scene, seconds: 1)
        XCTAssertEqual(scene.fx.runningTweens, 0)
        XCTAssertTrue(scene.effectLayer.children.isEmpty)
        XCTAssertEqual(scene.fx.stats.guides, 1)
    }

    /// Die Szene stellt die Hand dorthin, wo der Guide sie will, und nimmt sie
    /// mit dem ersten Turm weg.
    func testSceneShowsHandFromGuideAndRemovesItAfterBuilding() throws {
        let name = "FxDirectorTests-\(UUID().uuidString)"
        addTeardownBlock { UserDefaults(suiteName: name)?.removePersistentDomain(forName: name) }
        let scene = scene(autoplay: false)
        let controller = BattleController(model: scene.model, interactive: true, intro: true,
                                          memory: GuideMemory(defaults: UserDefaults(suiteName: name)!))
        scene.controller = controller
        run(scene, seconds: BattleStyle.guideBuildDelay + 0.5)
        guard case .build(let cell) = controller.guide.shown else { return XCTFail("Hand erwartet") }
        XCTAssertEqual(scene.model.sim.map.zone(of: cell)?.kind, .outpost)
        XCTAssertTrue(scene.fx.showsGuide)
        let hand = try XCTUnwrap(scene.effectLayer.childNode(withName: FxDirector.guideName))
        let expected = scene.layout.scenePoint(cell.center)
        // SpriteKit speichert Positionen als Float: nur auf Bruchteile eines Punkts genau.
        XCTAssertEqual(hand.position.x, expected.x, accuracy: 0.01)
        XCTAssertEqual(hand.position.y, expected.y, accuracy: 0.01)
        scene.model.enqueue(.build(.watch, cell))
        run(scene, seconds: 0.5)
        XCTAssertFalse(scene.fx.showsGuide)
    }

    // MARK: Effektbudget (A-5 Teil 2, D-181 bis D-184)

    private func sporeTower(_ scene: BattleScene, id: Int, at point: CGPoint) -> TowerNode {
        let tower = TowerNode(tower: Tower(id: id, kind: .spore, cell: Cell(x: 0, y: 0), cooldownTicks: 0, spent: 1),
                              field: scene.layout.field)
        tower.position = point
        scene.towerLayer.addChild(tower)
        return tower
    }

    private func raider(_ scene: BattleScene, id: Int, at point: CGPoint) -> EnemyNode {
        let node = EnemyNode(enemy: Enemy(id: id, kind: .raider, hp: 10, maxHP: 10, distance: 3), field: scene.layout.field)
        node.position = point
        scene.effectLayer.addChild(node)
        return node
    }

    /// D-182: Sporenwolken liegen über den Türmen und unter den Gegnern.
    func testSporeCloudsLieUnderTheEnemies() {
        let scene = scene(autoplay: false)
        let tower = sporeTower(scene, id: 1, at: CGPoint(x: 300, y: 150))
        let enemy = raider(scene, id: 9, at: CGPoint(x: 300, y: 150))
        scene.fx.spores(from: tower, range: 1.5)
        scene.fx.advance(by: 0.05)
        let puff = FxTextures.texture(.puff)
        let clouds = scene.effectLayer.children.compactMap { $0 as? SKSpriteNode }.filter { $0.texture === puff }
        XCTAssertFalse(clouds.isEmpty)
        for cloud in clouds {
            let z = scene.effectLayer.zPosition + cloud.zPosition
            XCTAssertGreaterThan(z, scene.towerLayer.zPosition + 1, "über den Türmen")
            XCTAssertLessThan(z, scene.enemyLayer.zPosition, "unter den Gegnern")
        }
        XCTAssertEqual(scene.fx.occludedEnemies([enemy]), 0)
    }

    /// D-181: Am Turmhaufen spielt der dritte Stoß gedämpft, ein ferner voll.
    func testThirdSporeCloudOnAHeapIsDamped() {
        let scene = scene(autoplay: false)
        let field = scene.layout.field
        let towers = (0..<3).map { sporeTower(scene, id: $0 + 1, at: CGPoint(x: 300 + CGFloat($0) * field, y: 150)) }
        for tower in towers { scene.fx.spores(from: tower, range: 1.5) }
        XCTAssertEqual(scene.fx.stats.damped, 1, scene.fx.stats.summary)
        let far = sporeTower(scene, id: 9, at: CGPoint(x: 300 + 10 * field, y: 150))
        scene.fx.spores(from: far, range: 1.5)
        XCTAssertEqual(scene.fx.stats.damped, 1, "ferner Turm voll")
        // Ist der Stoß vorbei, kommt der nächste wieder voll.
        run(scene, seconds: 1.5)
        scene.fx.spores(from: towers[0], range: 1.5)
        XCTAssertEqual(scene.fx.stats.damped, 1)
    }

    /// D-183: Zwei Gegner fallen nah beieinander, eine Zahl mit der Summe.
    func testNearbyDeathsShareOneGoldNumber() {
        let scene = scene(autoplay: false)
        let field = scene.layout.field
        let first = raider(scene, id: 1, at: CGPoint(x: 300, y: 150))
        let second = raider(scene, id: 2, at: CGPoint(x: 300 + 0.5 * field, y: 150))
        scene.fx.death(first, reward: 4)
        run(scene, seconds: 0.1)
        scene.fx.death(second, reward: 5)
        run(scene, seconds: FxStyle.deathLife)
        XCTAssertEqual(scene.fx.stats.merged, 1, scene.fx.stats.summary)
        XCTAssertEqual(goldTexts(scene), ["+9"])
        XCTAssertEqual(scene.fx.stats.coins, FxStyle.coinsPerKill + 1, "eine Münze mehr statt drei")
        run(scene, seconds: 2)
        XCTAssertEqual(goldTexts(scene), [], "die Zahl endet")
    }

    func testDistantDeathsKeepTheirOwnNumbers() {
        let scene = scene(autoplay: false)
        let field = scene.layout.field
        scene.fx.death(raider(scene, id: 1, at: CGPoint(x: 200, y: 150)), reward: 4)
        scene.fx.death(raider(scene, id: 2, at: CGPoint(x: 200 + 5 * field, y: 150)), reward: 4)
        run(scene, seconds: FxStyle.deathLife)
        XCTAssertEqual(scene.fx.stats.merged, 0)
        XCTAssertEqual(goldTexts(scene).sorted(), ["+4", "+4"])
    }

    /// Texte der Goldzahlen.
    private func goldTexts(_ scene: BattleScene) -> [String] {
        scene.effectLayer.children.compactMap { node in
            guard let label = node as? OutlinedText, label.text.hasPrefix("+") else { return nil }
            return label.text
        }
    }

    /// U1 (D-211): Das Wellenschild ist ein einziges Bild. Beim Einblenden darf
    /// keine dunkle Lage durch die helle Schrift scheinen.
    func testWaveBannerFadesAsOneImage() throws {
        let scene = scene(autoplay: false)
        scene.fx.banner("Welle 3 von 10", size: scene.size)
        run(scene, seconds: FxStyle.bannerIn / 3)
        let banner = try XCTUnwrap(scene.effectLayer.childNode(withName: "banner") as? OutlinedText)
        XCTAssertTrue(banner.children.isEmpty, "keine gestapelten Kopien")
        XCTAssertLessThan(banner.alpha, 1, "Probe mitten im Einblenden")
        XCTAssertNotNil(banner.texture)
        // Die Mitte eines Buchstabens ist hell, nicht Konturbraun.
        let image = OutlinedText.draw("I", font: UIFont(name: BattleStyle.font, size: 40) ?? .boldSystemFont(ofSize: 40), fill: .white).image
        let center = try XCTUnwrap(pixel(image, atFraction: CGPoint(x: 0.5, y: 0.45)))
        XCTAssertGreaterThan(center, 0.8, "Füllung weiß, Helligkeit \(center)")
    }

    func testGoldNumberChangesTextInPlace() throws {
        let label = OutlinedText(text: "+4", fontSize: 20, color: FxStyle.gold)
        let narrow = label.size.width
        label.setText("+128")
        XCTAssertEqual(label.text, "+128")
        XCTAssertGreaterThan(label.size.width, narrow)
    }

    /// Helligkeit eines Bildpunkts (0 bis 1) an einer Stelle in Bruchteilen der Größe.
    private func pixel(_ image: UIImage, atFraction point: CGPoint) -> CGFloat? {
        guard let cg = image.cgImage else { return nil }
        let x = Int(CGFloat(cg.width) * point.x), y = Int(CGFloat(cg.height) * point.y)
        var rgba = [UInt8](repeating: 0, count: 4)
        guard let context = CGContext(data: &rgba, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.draw(cg, in: CGRect(x: -x, y: y - cg.height + 1, width: cg.width, height: cg.height))
        return (CGFloat(rgba[0]) + CGFloat(rgba[1]) + CGFloat(rgba[2])) / (3 * 255)
    }

    /// Säule 2 (Review R1, D-184): Eine ganze Mission mit allen Effekten, und
    /// in keinem Bild steht ein Gegner unter einer Wolke.
    func testNoEnemyIsEverHiddenUnderACloud() {
        let scene = scene(autoplay: true)
        var frames = 0, hidden = 0, peak = 0
        while !scene.model.state.isOver && frames < 200_000 {
            scene.frame(after: frameTime)
            frames += 1
            if frames % 4 == 0 {
                let enemies = scene.enemyLayer.children.compactMap { $0 as? EnemyNode }
                let count = scene.fx.occludedEnemies(enemies)
                if count > 0 { hidden += 1 }
                peak = max(peak, count)
            }
        }
        XCTAssertEqual(scene.model.state.outcome, .won)
        XCTAssertEqual(hidden, 0, "Bilder mit verdecktem Gegner, höchstens \(peak) zugleich")
        XCTAssertGreaterThan(scene.fx.stats.spores, 0)
    }
}
