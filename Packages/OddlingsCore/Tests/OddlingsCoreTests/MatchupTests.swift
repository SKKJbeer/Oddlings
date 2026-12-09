import Foundation
import Testing
@testable import OddlingsCore

/// Konter (Konzept T, D-441, D-443): Faktor je Turm oder Spezialisierung auf den Treffer
/// gegen eine Gegnerart, vor Schild und Rüstung. Gerade Testkarte aus `TestConfig`.
@Suite("Konter")
struct MatchupTests {
    static func config(factors: [String: Double], kind: EnemyKind = .raider) -> BalanceConfig {
        var config = TestConfig.make()
        config.enemies[kind]?.towerFactors = factors
        return config
    }

    /// Stellt einen Turm neben einen einzelnen Gegner und lässt ihn einmal feuern.
    private func shoot(_ tower: TowerKind, config: BalanceConfig, enemy: Enemy = TestConfig.enemy(1, at: 10))
        -> (state: GameState, events: [Event]) {
        let sim = Simulation(config: config)
        var state = sim.newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.enemies = [enemy]
        var events = sim.step(&state, commands: [.build(tower, Cell(x: 10, y: 1))])
        for _ in 0..<60 where !events.contains(where: { if case .towerFired = $0 { true } else { false } }) {
            events = sim.step(&state)
        }
        return (state, events)
    }

    @Test("Stärkster Konter für den Wellenzettel (T-3, D-451)")
    func strongestCounter() throws {
        let raider = try #require(Self.config(factors: ["lightning": 1.5, "watch": 0.5]).enemies[.raider])
        #expect(raider.strongestCounter() == .lightning)
        let tie = try #require(Self.config(factors: ["spore": 1.5, "watch": 1.5]).enemies[.raider])
        #expect(tie.strongestCounter() == .watch, "Gleichstand: Reihenfolge von TowerKind.combat")
        let none = try #require(Self.config(factors: ["lightning": 0, "watch": 1]).enemies[.raider])
        #expect(none.strongestCounter() == nil, "ohne Faktor über 1 kein Zeichen")
        let m1 = try BalanceConfig.missionOne()
        #expect(m1.enemies[.raider]?.strongestCounter() == .lightning, "Plünderer-Trupp gegen den Blitz (D-448)")
    }

    @Test("Die Testkarten sind gültig")
    func configsAreValid() {
        #expect(Self.config(factors: ["watch": 1.5, "volley": 0.5, "spore": 0]).issues().isEmpty)
    }

    @Test("Spezialisierung schlägt Turm, ohne Eintrag gilt 1")
    func lookupOrder() {
        let stats = EnemyConfig(hp: 1, speed: 1, reward: 1, leakDamage: 1,
                                towerFactors: ["watch": 1.5, "falconHold": 0.5])
        #expect(stats.factor(against: .watch) == 1.5)
        #expect(stats.factor(against: .watch, specialization: .volley) == 1.5)
        #expect(stats.factor(against: .watch, specialization: .falconHold) == 0.5)
        #expect(stats.factor(against: .lightning) == 1)
        #expect(EnemyConfig(hp: 1, speed: 1, reward: 1, leakDamage: 1).factor(against: .spore) == 1)
    }

    @Test("Stark: anderthalbfacher Schaden und Ereignis matchup(strong: true)")
    func strongHit() {
        let (state, events) = shoot(.watch, config: Self.config(factors: ["watch": 1.5]))
        #expect(state.enemies.first?.hp == 85)
        #expect(events.contains(.enemyDamaged(id: 1, amount: 15)))
        #expect(events.contains(.matchup(id: 1, strong: true)))
    }

    @Test("Schwach: halber Schaden und Ereignis matchup(strong: false)")
    func weakHit() {
        let (state, events) = shoot(.watch, config: Self.config(factors: ["watch": 0.5]))
        #expect(state.enemies.first?.hp == 95)
        #expect(events.contains(.matchup(id: 1, strong: false)))
    }

    @Test("Ohne Faktor kein Konter-Ereignis: Missionen ohne Tabelle liefern dieselben Ereignisse")
    func neutralHasNoEvent() {
        let (state, events) = shoot(.watch, config: TestConfig.make())
        #expect(state.enemies.first?.hp == 90)
        #expect(!events.contains { if case .matchup = $0 { true } else { false } })
    }

    @Test("Der Konter wirkt vor der Rüstung (D-443)")
    func factorBeforeArmor() {
        var config = Self.config(factors: ["watch": 1.5], kind: .brute)
        config.enemies[.brute]?.armor = 4
        config.enemies[.brute]?.armorMinShare = 0.25
        let (state, _) = shoot(.watch, config: config, enemy: TestConfig.enemy(1, at: 10, hp: 400, kind: .brute))
        // 10 × 1,5 = 15, Rüstung: 15 − 4 = 11. Danach wäre es 6 × 1,5 = 9.
        #expect(state.enemies.first?.hp == 389)
    }

    @Test("Sporen wirkungslos: kein Puls, kein Schaden, keine Verlangsamung (Pilzbalg, D-441, D-446)")
    func uselessSporesDoNotSlow() {
        let (state, events) = shoot(.spore, config: Self.config(factors: ["spore": 0]))
        #expect(state.enemies.first?.hp == 100)
        #expect(state.enemies.first?.slow == nil)
        #expect(!events.contains(.enemySlowed(id: 1)))
        #expect(!events.contains { if case .towerFired = $0 { true } else { false } })
    }

    @Test("Ein Turm zielt über einen immunen Gegner hinweg auf den nächsten (D-446)")
    func skipsImmuneTarget() {
        let config = Self.config(factors: ["watch": 0], kind: .brute)
        let sim = Simulation(config: config)
        var state = sim.newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        // Die Panzerbestie läuft vorn, der Plünderer dahinter: „erster“ nähme sonst sie.
        state.enemies = [TestConfig.enemy(1, at: 10.5, hp: 400, kind: .brute), TestConfig.enemy(2, at: 9.5)]
        let tower = Tower(id: 1, kind: .watch, cell: Cell(x: 10, y: 1), cooldownTicks: 0, spent: 0)
        #expect(sim.aim(of: tower, in: state) == [2])
        _ = sim.step(&state, commands: [.build(.watch, Cell(x: 10, y: 1))])
        var events: [Event] = []
        for _ in 0..<60 where !events.contains(where: { if case .towerFired = $0 { true } else { false } }) {
            events = sim.step(&state)
        }
        #expect(events.contains(.towerFired(towerID: 1, targets: [2])))
        #expect(state.enemies.first { $0.id == 1 }?.hp == 400)
    }

    @Test("Der Kettenblitz springt über einen immunen Gegner hinweg (D-446)")
    func chainSkipsImmune() {
        let config = Self.config(factors: ["lightning": 0], kind: .brute)
        let sim = Simulation(config: config)
        let enemies = [TestConfig.enemy(1, at: 10), TestConfig.enemy(2, at: 10.5, hp: 400, kind: .brute),
                       TestConfig.enemy(3, at: 11)]
        let tower = Tower(id: 1, kind: .lightning, cell: Cell(x: 10, y: 1), cooldownTicks: 0, spent: 0)
        guard let stats = sim.stats(of: tower) else { Issue.record("keine Werte"); return }
        let chain = sim.chainTargets(in: enemies, from: 0, stats: stats, for: tower)
        #expect(!chain.contains { $0.index == 1 })
        #expect(sim.chainTargets(in: enemies, from: 0, stats: stats).contains { $0.index == 1 })
    }

    @Test("Durchschlag aus der Spezialisierung umgeht die Rüstung (Falkenhorst, D-443)")
    func piercingIgnoresArmor() {
        var config = TestConfig.make()
        config.enemies[.brute]?.armor = 8
        config.enemies[.brute]?.armorMinShare = 0.25
        config.towers[.watch]?.piercesArmor = true
        let (state, events) = shoot(.watch, config: config, enemy: TestConfig.enemy(1, at: 10, hp: 400, kind: .brute))
        #expect(state.enemies.first?.hp == 390)
        #expect(!events.contains { if case .armorAbsorbed = $0 { true } else { false } })
    }

    @Test("Spezialisierung setzt hitsAir und piercesArmor (D-442, D-443)")
    func specializationOverridesAirAndArmor() {
        let second = TowerConfig(cost: 10, range: 3, damage: 10, attackInterval: 1, targeting: .first, hitsAir: true)
        let grounded = SpecializationConfig(cost: 5, hitsAir: false, piercesArmor: true).apply(to: second)
        #expect(grounded.hitsAir == false)
        #expect(grounded.piercesArmor == true)
        let inherited = SpecializationConfig(cost: 5, targets: 2).apply(to: second)
        #expect(inherited.hitsAir == true)
        #expect(inherited.piercesArmor == nil)
    }

    @Test("Prüfung: unbekannter Schlüssel und Faktor außerhalb 0 bis 3")
    func validation() {
        let issues = Self.config(factors: ["catapult": 1, "watch": 3.5, "spore": -1]).issues()
        #expect(issues.contains(.init(field: "enemies.raider.towerFactors.catapult", rule: .unknownMatchup)))
        #expect(issues.contains(.init(field: "enemies.raider.towerFactors.watch", rule: .matchupOutOfRange)))
        #expect(issues.contains(.init(field: "enemies.raider.towerFactors.spore", rule: .matchupOutOfRange)))
        #expect(Self.config(factors: ["bank": 1]).issues()
            .contains(.init(field: "enemies.raider.towerFactors.bank", rule: .unknownMatchup)))
    }

    @Test("Tafel: stark, schwach und wirkungslos je Turm in fester Reihenfolge")
    func sheetMatchups() {
        var config = Self.config(factors: ["watch": 1.5, "spore": 0])
        config.enemies[.runner]?.towerFactors = ["watch": 1.5, "lightning": 0.5]
        let watch = TowerMatchups(kind: .watch, config: config)
        #expect(watch.strong == [.raider, .runner])
        #expect(watch.weak.isEmpty)
        #expect(TowerMatchups(kind: .lightning, config: config).weak == [.runner])
        #expect(TowerMatchups(kind: .spore, config: config).useless == [.raider])
        #expect(TowerMatchups(kind: .watch, config: TestConfig.make()).isEmpty)
    }

    @Test("Fairness: Jeder Gegner einer Welle hat zwei Türme, die ihn treffen (D-441)")
    func needsTwoAnswers() {
        var config = Self.config(factors: ["lightning": 0, "spore": 0])
        #expect(config.issues().contains(.init(field: "enemies.raider", rule: .needsTwoAnswers)))
        config.enemies[.raider]?.towerFactors = ["lightning": 0]
        #expect(config.issues().isEmpty)
        // Gegner ohne Auftritt in einer Welle zählen nicht.
        config.enemies[.brute]?.towerFactors = ["watch": 0, "lightning": 0]
        #expect(config.issues().isEmpty)
    }

    @Test("Flieger brauchen nur die Wachturm-Linie, keine zweite Antwort (D-442)")
    func flyersNeedOnlyAirDefense() {
        var config = TestConfig.make()
        config.map.airPaths = [[Point(x: 0, y: 2.5), Point(x: 40, y: 0.5)]]
        config.enemies[.shadowFlyer] = EnemyConfig(hp: 50, speed: 1, reward: 5, leakDamage: 1, flying: true,
                                                   towerFactors: ["lightning": 0, "spore": 0])
        config.waves = [WaveConfig(hpScale: 1, groups: [SpawnGroup(enemy: .shadowFlyer, count: 1, interval: 1, path: 1)])]
        config.towers[.watch]?.hitsAir = true
        #expect(config.issues().isEmpty)
    }
}
