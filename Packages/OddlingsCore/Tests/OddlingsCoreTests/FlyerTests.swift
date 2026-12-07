import Foundation
import Testing
@testable import OddlingsCore

/// Flieger (R2-A, D-360 bis D-366). Eigene Karte (testing-strategy.md, Regel 4):
/// Weg 0 läuft gerade in Zeile 0,5 von x = 0 bis 40. Die Fluglinie (Weg 1) zieht
/// in Zeile 5,5 bis x = 30 und dann schräg zur Festung bei (40, 0,5).
@Suite("Flieger")
struct FlyerTests {
    static let air = [Point(x: 0, y: 5.5), Point(x: 30, y: 5.5), Point(x: 40, y: 0.5)]

    static func config(watchHitsAir: Bool = true) -> BalanceConfig {
        var config = TestConfig.make()
        config.map.height = 12
        config.map.airPaths = [air]
        config.towers[.watch]?.hitsAir = watchHitsAir ? true : nil
        config.enemies[.shadowFlyer] = EnemyConfig(hp: 50, speed: 1, reward: 5, leakDamage: 1, flying: true)
        config.waves = [WaveConfig(hpScale: 1, groups: [
            SpawnGroup(enemy: .raider, count: 1, interval: 1),
            SpawnGroup(enemy: .shadowFlyer, count: 1, interval: 1, path: 1),
        ])]
        return config
    }

    let sim = Simulation(config: FlyerTests.config())

    private func flyer(_ id: Int, at distance: Double, hp: Double = 100) -> Enemy {
        Enemy(id: id, kind: .shadowFlyer, hp: hp, maxHP: hp, distance: distance, route: 1)
    }

    /// Ohne Wellen und mit einem zähen Nachzügler, damit die Mission nicht endet.
    private func game(_ enemies: [Enemy], sim: Simulation? = nil) -> GameState {
        var state = (sim ?? self.sim).newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.enemies = enemies + [TestConfig.enemy(99, at: 0, hp: 1_000_000)]
        return state
    }

    @Test("Die Mission ist gültig, die Fluglinie zählt nach den Bodenwegen")
    func mapKnowsAirRoute() {
        #expect(sim.config.issues().isEmpty)
        #expect(sim.map.routes.count == 2)
        #expect(sim.map.groundRouteCount == 1)
        #expect(!sim.map.isAirRoute(nil))
        #expect(sim.map.isAirRoute(1))
    }

    @Test("Unter der Fluglinie darf man bauen (D-360)")
    func buildUnderAirRoute() {
        #expect(sim.map.isBuildable(Cell(x: 10, y: 5)))
        var state = game([])
        sim.step(&state, commands: [.build(.watch, Cell(x: 10, y: 5))])
        #expect(state.towers.count == 1)
    }

    @Test("Der Flieger erscheint auf der Fluglinie und bricht nach ihrer Länge durch")
    func flyerFollowsAirRoute() {
        var state = sim.newGame(seed: 1)
        sim.step(&state)
        let spawned = state.enemies.first { $0.kind == .shadowFlyer }
        #expect(spawned?.route == 1)
        #expect(sim.map.position(of: spawned!).y == 5.5)
        let length = sim.map.routes[1].length
        var leak = game([flyer(1, at: length - 0.01)])
        let events = sim.step(&leak)
        #expect(events.contains(.enemyLeaked(id: 1, damage: 1)))
    }

    @Test("Nur ein Turm mit hitsAir zielt auf Flieger (D-362)")
    func onlyAirTowersTarget() {
        let center = Cell(x: 10, y: 4).center
        let enemies = [flyer(1, at: 10)]
        #expect(sim.target(in: enemies, around: center, range: 3, mode: .first, hitsAir: true) == 0, "Index des Fliegers")
        #expect(sim.target(in: enemies, around: center, range: 3, mode: .first, hitsAir: false) == nil)

        let blind = Simulation(config: FlyerTests.config(watchHitsAir: false))
        var state = game([flyer(1, at: 9)], sim: blind)
        blind.step(&state, commands: [.build(.watch, Cell(x: 10, y: 4))])
        for _ in 0..<60 { blind.step(&state) }
        #expect(state.enemies.first { $0.id == 1 }?.hp == 100, "der Wachturm ohne hitsAir schießt vorbei")

        var hit = game([flyer(1, at: 9)])
        sim.step(&hit, commands: [.build(.watch, Cell(x: 10, y: 4))])
        for _ in 0..<60 { sim.step(&hit) }
        #expect((hit.enemies.first { $0.id == 1 }?.hp ?? 0) < 100)
    }

    @Test("Der Kettenblitz springt zwischen Boden und Luft, wenn er Flieger trifft (D-364)")
    func chainJumpsIntoAir() {
        var stats = sim.config.towers[.lightning]!
        stats.chainRadius = 6
        // Plünderer bei (10, 0,5), Flieger bei (11, 5,5): 5,1 Felder auseinander.
        let enemies = [TestConfig.enemy(1, at: 10), flyer(2, at: 11)]
        stats.hitsAir = true
        #expect(sim.chainTargets(in: enemies, from: 0, stats: stats).map(\.index) == [0, 1])
        stats.hitsAir = nil
        #expect(sim.chainTargets(in: enemies, from: 0, stats: stats).map(\.index) == [0])
    }

    @Test("Aufwertung und Spezialisierung erben hitsAir")
    func upgradesInherit() {
        var config = FlyerTests.config()
        config.upgrades = [.watch: UpgradeConfig(cost: 7, scale: [.damage: 1.5])]
        #expect(config.stats(of: .watch, level: 2)?.hitsAir == true)
        let base = config.towers[.watch]!
        #expect(SpecializationConfig(cost: 5, targets: 2).apply(to: base).hitsAir == true)
    }

    @Test("Sporen verlangsamen Flieger nicht (D-363)")
    func sporesIgnoreFlyers() {
        var state = game([flyer(1, at: 10, hp: 1_000_000)])
        sim.step(&state, commands: [.build(.spore, Cell(x: 10, y: 4))])
        for _ in 0..<30 { sim.step(&state) }
        let enemy = state.enemies.first { $0.id == 1 }
        #expect(enemy?.slow == nil)
        #expect(enemy?.hp == 1_000_000)
    }

    @Test("Einschläge am Boden treffen Flieger nicht, ausdrücklich gezählt schon (D-363)")
    func groundAreaIgnoresFlyers() {
        let enemies = [flyer(1, at: 10), TestConfig.enemy(2, at: 10)]
        let around = Point(x: 10, y: 3)
        #expect(sim.enemiesInRange(enemies, around: around, range: 5) == [1])
        #expect(sim.enemiesInRange(enemies, around: around, range: 5, includesFlying: true) == [0, 1])
    }

    @Test("Prüfung: Flieger auf Bodenweg, Läufer in der Luft")
    func validationRoutes() {
        var config = FlyerTests.config()
        config.waves = [WaveConfig(hpScale: 1, groups: [
            SpawnGroup(enemy: .shadowFlyer, count: 1, interval: 1),
            SpawnGroup(enemy: .raider, count: 1, interval: 1, path: 1),
        ])]
        let issues = config.issues()
        #expect(issues.contains(ConfigIssue(field: "waves[0].groups[0].path", rule: .flyerOnGround)))
        #expect(issues.contains(ConfigIssue(field: "waves[0].groups[1].path", rule: .walkerInAir)))
    }

    @Test("Prüfung: Flieger ohne Turm, der sie trifft")
    func validationNoAirDefense() {
        #expect(FlyerTests.config(watchHitsAir: false).issues()
            .contains(ConfigIssue(field: "towers", rule: .noAirDefense)))
    }

    @Test("Prüfung: Flieger zerfallen nicht, führen nicht und entstehen nicht aus einem Zerfall")
    func validationFlyerShape() {
        var config = FlyerTests.config()
        config.enemies[.shadowFlyer]?.split = SplitConfig(into: .raider, count: 2, spread: 0.3)
        #expect(config.issues().contains(ConfigIssue(field: "enemies.shadowFlyer.flying", rule: .flyerCannotSplitOrLead)))

        var child = FlyerTests.config()
        child.enemies[.brute]?.split = SplitConfig(into: .shadowFlyer, count: 2, spread: 0.3)
        #expect(child.issues().contains(ConfigIssue(field: "enemies.brute.split.into", rule: .flyerCannotSplitOrLead)))
    }

    /// Laborprobe (Konzept R2-A, Tests): Fünf Flieger, die je drei Leben kosten,
    /// gegen eine Festung mit zehn. Wer nur Sporen baut, verliert; wer Wachtürme
    /// stellt, die Flieger treffen, gewinnt. Der Bot stellt sie dabei selbst unter
    /// die Fluglinie (D-365).
    @Test("Labor: ohne Luftabwehr verliert die Bauweise, mit Wachtürmen gewinnt sie")
    func laborProbe() {
        var config = FlyerTests.config()
        config.enemies[.shadowFlyer]?.leakDamage = 3
        config.enemies[.raider]?.hp = 10
        config.waves = [WaveConfig(hpScale: 1, groups: [
            SpawnGroup(enemy: .raider, count: 1, interval: 1),
            SpawnGroup(enemy: .shadowFlyer, count: 5, interval: 1.5, path: 1),
        ])]
        #expect(config.issues().isEmpty)
        func play(_ order: [StrategyStep]) -> GameState {
            let sim = Simulation(config: config)
            var player = Autoplayer(order: order)
            var state = sim.newGame(seed: 1)
            while !state.isOver && state.tick < 100_000 {
                sim.step(&state, commands: player.commands(for: state, in: sim))
            }
            return state
        }
        #expect(play(Array(repeating: .build(.spore), count: 6)).outcome == .lost)
        let watch = play(Array(repeating: .build(.watch), count: 6))
        #expect(watch.outcome == .won)
        let air = Simulation(config: config).map.routes[1]
        #expect(watch.towers.allSatisfy { air.distance(from: $0.cell.center) <= config.towers[.watch]!.range },
                "jeder Wachturm erreicht die Fluglinie")
    }

    @Test("Ohne Fluglinie bleibt alles wie vorher")
    func groundOnlyUnchanged() {
        let plain = Simulation(config: TestConfig.make())
        #expect(plain.map.groundRouteCount == plain.map.routes.count)
        #expect(!plain.isFlying(TestConfig.enemy(1, at: 0)))
    }
}
