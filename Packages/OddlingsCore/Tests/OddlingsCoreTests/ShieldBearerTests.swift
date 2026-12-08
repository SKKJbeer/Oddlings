import Foundation
import Testing
@testable import OddlingsCore

/// Schildträger (R2-C, D-390 bis D-394). Eigene Karte (testing-strategy.md, Regel 4):
/// gerader Weg in Zeile 0,5 nach Osten, also Laufrichtung (1, 0) überall.
@Suite("Schildträger")
struct ShieldBearerTests {
    static let shield = ShieldConfig(frontArc: 60, frontScale: 0.25, coverRange: 1)

    static func config() -> BalanceConfig {
        var config = TestConfig.make()
        config.enemies[.shieldBearer] = EnemyConfig(hp: 200, speed: 1, reward: 8, leakDamage: 1, shield: shield)
        config.enemies[.shadowFlyer] = EnemyConfig(hp: 50, speed: 1, reward: 5, leakDamage: 1, flying: true)
        return config
    }

    let sim = Simulation(config: ShieldBearerTests.config())

    private func bearer(_ id: Int, at distance: Double, hp: Double = 200) -> Enemy {
        TestConfig.enemy(id, at: distance, hp: hp, kind: .shieldBearer)
    }

    /// Quelle im Winkel `degrees` zur Laufrichtung, `radius` Felder vom Gegner bei `distance`.
    private func source(at distance: Double, degrees: Double, radius: Double = 2) -> Point {
        let angle = degrees * .pi / 180
        return Point(x: distance + radius * cos(angle), y: 0.5 + radius * sin(angle))
    }

    @Test("Die Testkarte ist gültig")
    func configIsValid() {
        #expect(sim.config.issues().isEmpty)
    }

    @Test("Von vorn kommt frontScale durch, von der Seite und von hinten alles (D-391)")
    func frontSideBack() {
        let enemies = [bearer(1, at: 10)]
        #expect(sim.shieldScale(for: 0, in: enemies, from: source(at: 10, degrees: 0)) == 0.25)
        #expect(sim.shieldScale(for: 0, in: enemies, from: source(at: 10, degrees: -30)) == 0.25)
        #expect(sim.shieldScale(for: 0, in: enemies, from: source(at: 10, degrees: 90)) == 1)
        #expect(sim.shieldScale(for: 0, in: enemies, from: source(at: 10, degrees: 180)) == 1)
    }

    @Test("Die Grenze liegt bei frontArc, nach beiden Seiten (D-391)")
    func arcBoundary() {
        let enemies = [bearer(1, at: 10)]
        #expect(sim.shieldScale(for: 0, in: enemies, from: source(at: 10, degrees: 59)) == 0.25)
        #expect(sim.shieldScale(for: 0, in: enemies, from: source(at: 10, degrees: -59)) == 0.25)
        #expect(sim.shieldScale(for: 0, in: enemies, from: source(at: 10, degrees: 61)) == 1)
        #expect(sim.shieldScale(for: 0, in: enemies, from: source(at: 10, degrees: -61)) == 1)
    }

    @Test("Treffer von oben gehen voll durch (D-393)")
    func fromAboveIsFull() {
        #expect(sim.shieldScale(for: 0, in: [bearer(1, at: 10)], from: nil) == 1)
    }

    @Test("Bis coverRange dahinter ist ein Läufer mitgeschützt, weiter nicht (D-392)")
    func coverReachesOneField() {
        let front = source(at: 12, degrees: 0)
        let near = [bearer(1, at: 10), TestConfig.enemy(2, at: 9.1)]
        #expect(sim.shieldScale(for: 1, in: near, from: front) == 0.25)
        let far = [bearer(1, at: 10), TestConfig.enemy(2, at: 8.9)]
        #expect(sim.shieldScale(for: 1, in: far, from: front) == 1)
        // Vor dem Träger schützt er niemanden.
        let ahead = [bearer(1, at: 10), TestConfig.enemy(2, at: 10.5)]
        #expect(sim.shieldScale(for: 1, in: ahead, from: front) == 1)
        // Von der Seite hilft die Deckung so wenig wie der Schild selbst.
        #expect(sim.shieldScale(for: 1, in: near, from: source(at: 9.1, degrees: 90)) == 1)
    }

    @Test("Ein toter Träger deckt niemanden")
    func deadBearerGivesNoCover() {
        let enemies = [bearer(1, at: 10, hp: 0), TestConfig.enemy(2, at: 9.5)]
        #expect(sim.shieldScale(for: 1, in: enemies, from: source(at: 12, degrees: 0)) == 1)
    }

    @Test("Flieger sind nie gedeckt (D-392)")
    func flyersAreNeverCovered() {
        let enemies = [bearer(1, at: 10), TestConfig.enemy(2, at: 9.5, kind: .shadowFlyer)]
        #expect(sim.shieldScale(for: 1, in: enemies, from: source(at: 12, degrees: 0)) == 1)
    }

    @Test("Schilde stapeln nicht: Ein Träger hinter einem Träger hat nur seinen eigenen (D-392)")
    func noStacking() {
        let enemies = [bearer(1, at: 10), bearer(2, at: 9.5)]
        #expect(sim.shieldScale(for: 1, in: enemies, from: source(at: 12, degrees: 0)) == 0.25)
    }

    @Test("Ohne Schildträger in der Mission ändert sich nichts")
    func withoutBearersEverythingIsFull() {
        let plain = Simulation(config: TestConfig.make())
        let enemies = [TestConfig.enemy(1, at: 10), TestConfig.enemy(2, at: 9.5)]
        #expect(plain.shieldScale(for: 1, in: enemies, from: source(at: 12, degrees: 0)) == 1)
    }

    @Test("Der Schild teilt vor der Rüstung, das Mal wirkt danach (D-394)")
    func shieldBeforeArmorBeforeMark() {
        var config = Self.config()
        config.enemies[.shieldBearer]?.armor = 4
        config.enemies[.shieldBearer]?.armorMinShare = 0.25
        let armored = Simulation(config: config)
        var enemy = bearer(1, at: 10)
        enemy.vulnerable = VulnerableEffect(factor: 2, untilTick: 100)
        let hit = armored.strike(&enemy, by: 20, tick: 0, frontShare: 0.5)
        // 20 × 0,5 = 10, Rüstung: max(10 − 4, 2,5) = 6, Mal: × 2 = 12.
        #expect(hit.dealt == 12)
        #expect(enemy.hp == 188)
    }

    @Test("Ein Wachturm von vorn: Viertel des Schadens und Ereignis shieldDeflected (D-396)")
    func frontalWatchShotDeflects() {
        var state = sim.newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.enemies = [bearer(1, at: 10), TestConfig.enemy(99, at: 0, hp: 1_000_000)]
        var events = sim.step(&state, commands: [.build(.watch, Cell(x: 12, y: 1))])
        for _ in 0..<60 where !events.contains(where: { if case .towerFired = $0 { true } else { false } }) {
            events = sim.step(&state)
        }
        let hp = state.enemies.first { $0.id == 1 }?.hp
        #expect(hp == 200 - 10 * 0.25)
        #expect(events.contains(.shieldDeflected(id: 1)))
        #expect(events.contains(.enemyDamaged(id: 1, amount: 2.5)))
    }

    @Test("Der Kettenblitz springt von hinten voll auf den Träger (D-393)")
    func chainHopFromBehindIsFull() {
        var state = sim.newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        // Der Läufer 1,2 Felder hinter dem Träger ist nicht mehr gedeckt; der Turm vorn zielt
        // auf den letzten, der Blitz springt von ihm nach vorn auf den Träger.
        state.enemies = [bearer(1, at: 12), TestConfig.enemy(2, at: 10.8), TestConfig.enemy(99, at: 0, hp: 1_000_000)]
        sim.step(&state, commands: [.build(.lightning, Cell(x: 13, y: 1))])
        // Schuss im nächsten Takt mit genau dieser Lage: Der Turm steht 33° vor dem Träger.
        state.towers[0].targetMode = .last
        state.towers[0].cooldownTicks = 1
        state.enemies[0].distance = 12
        state.enemies[0].hp = 200
        state.enemies[1].distance = 10.8
        state.enemies[1].hp = 100
        #expect(sim.shieldScale(for: 0, in: state.enemies, from: Cell(x: 13, y: 1).center) == 0.25)
        let events = sim.step(&state)
        #expect(events.contains(.towerFired(towerID: state.towers[0].id, targets: [2, 1])))
        let damage = sim.config.towers[.lightning]!.damage
        #expect(events.contains(.enemyDamaged(id: 2, amount: damage)))
        #expect(events.contains(.enemyDamaged(id: 1, amount: damage * 0.8)))
        #expect(!events.contains(.shieldDeflected(id: 1)))
    }

    @Test("Prüfung: Winkel, Anteil, Deckung und kein Schild am Flieger")
    func validation() {
        func issues(_ change: (inout EnemyConfig) -> Void) -> [ConfigIssue] {
            var config = Self.config()
            change(&config.enemies[.shieldBearer]!)
            return config.issues()
        }
        func breaks(_ rule: ConfigIssue.Rule, _ change: (inout EnemyConfig) -> Void) -> Bool {
            issues(change).contains { $0.rule == rule }
        }
        #expect(breaks(.shieldArcOutOfRange) { $0.shield?.frontArc = 0 })
        #expect(breaks(.shieldArcOutOfRange) { $0.shield?.frontArc = 181 })
        let halfCircle = issues { $0.shield?.frontArc = 180 }
        #expect(halfCircle.isEmpty)
        #expect(breaks(.mustBeFraction) { $0.shield?.frontScale = 1.2 })
        #expect(breaks(.mustNotBeNegative) { $0.shield?.frontScale = -0.1 })
        let fullDeflect = issues { $0.shield?.frontScale = 0 }
        #expect(fullDeflect.isEmpty)
        #expect(breaks(.mustNotBeNegative) { $0.shield?.coverRange = -1 })
        #expect(breaks(.flyerCannotCarryShield) { $0.flying = true })
    }
}
