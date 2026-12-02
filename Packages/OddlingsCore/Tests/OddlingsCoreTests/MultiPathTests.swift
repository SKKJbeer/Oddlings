import Foundation
import Testing
@testable import OddlingsCore

/// Mehrere Wege (A-9, D-244 bis D-246). Eigene Karte (testing-strategy.md, Regel 4):
/// Weg 0 läuft gerade in Zeile 0,5 von x = 0 bis 40; Weg 1 kommt von unten bei
/// x = 20 herauf und läuft ab (20, 0,5) auf Weg 0 bis zur Festung. Weg 1 ist also
/// 11 + 20 = 31 Felder lang, und ab Strecke 11 auf Weg 1 ist Strecke 20 auf Weg 0.
@Suite("Mehrere Wege")
struct MultiPathTests {
    static let south = [Point(x: 20, y: 11.5), Point(x: 20, y: 0.5), Point(x: 40, y: 0.5)]

    static func config() -> BalanceConfig {
        var config = TestConfig.make()
        config.map.height = 12
        config.map.paths = [south]
        config.waves = [WaveConfig(hpScale: 1, groups: [
            SpawnGroup(enemy: .raider, count: 1, interval: 1),
            SpawnGroup(enemy: .raider, count: 1, interval: 1, path: 1),
        ])]
        return config
    }

    let sim = Simulation(config: MultiPathTests.config())

    /// Ohne Wellen und mit einem zähen Nachzügler am Anfang von Weg 0, damit nur die
    /// gesetzten Gegner laufen und die Mission nicht gewonnen ist.
    private func game(_ enemies: [Enemy], sim: Simulation? = nil) -> GameState {
        var state = (sim ?? self.sim).newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.enemies = enemies + [TestConfig.enemy(99, at: 0, hp: 1_000_000)]
        return state
    }

    private func onSouth(_ id: Int, at distance: Double, hp: Double = 100, kind: EnemyKind = .raider) -> Enemy {
        Enemy(id: id, kind: kind, hp: hp, maxHP: hp, distance: distance, route: 1)
    }

    private func enemy(_ id: Int, in state: GameState) -> Enemy? { state.enemies.first { $0.id == id } }

    @Test("Die Mission ist gültig, die Karte kennt beide Wege mit ihrem Anteil")
    func mapKnowsRoutes() {
        #expect(sim.config.issues().isEmpty)
        #expect(sim.map.routes.count == 2)
        #expect(sim.map.routes[1].length == 31)
        #expect(sim.map.routeWeights == [0.5, 0.5])
    }

    @Test("Eine Gruppe erscheint am Anfang ihres Wegs und bleibt auf ihm")
    func spawnsOnItsPath() {
        var state = sim.newGame(seed: 1)
        sim.step(&state)
        #expect(state.enemies.map(\.route) == [nil, 1], "Weg 0 bleibt nil wie in alten Ständen")
        #expect(sim.map.position(of: state.enemies[1]).x == 20)
        for _ in 0..<90 { sim.step(&state) }
        let south = state.enemies[1]
        #expect(south.route == 1)
        #expect(sim.map.position(of: south).x == 20, "läuft nach oben, nicht nach rechts")
        #expect(sim.map.position(of: south).y < 11.5)
    }

    @Test("Durchbruch nach der Länge des eigenen Wegs")
    func leaksByOwnLength() {
        var state = game([onSouth(1, at: 30.99), TestConfig.enemy(2, at: 30.99)])
        let events = sim.step(&state)
        #expect(events.contains(.enemyLeaked(id: 1, damage: 1)))
        #expect(!events.contains(.enemyLeaked(id: 2, damage: 1)), "Weg 0 ist 40 lang")
    }

    @Test("Ein Turm trifft auf jedem Weg, der durch seine Reichweite führt")
    func towerSeesBothPaths() {
        // Zelle (21, 5): 1,5 neben Weg 1, weit weg von Weg 0.
        let enemies = [TestConfig.enemy(1, at: 5), onSouth(2, at: 6)]
        #expect(sim.target(in: enemies, around: Cell(x: 21, y: 5).center, range: 3, mode: .first) == 1)
    }

    @Test("„Erster“ heißt am nächsten an der Festung, auch über Wege hinweg")
    func firstAcrossPaths() {
        // Weg 0 bei 21,5: noch 18,5 bis zur Festung. Weg 1 bei 13: steht bei x = 22, noch 18.
        let enemies = [TestConfig.enemy(1, at: 21.5), onSouth(2, at: 13)]
        let center = Point(x: 22, y: 2)
        #expect(sim.target(in: enemies, around: center, range: 3, mode: .first) == 1)
        #expect(sim.target(in: enemies, around: center, range: 3, mode: .last) == 0)
    }

    @Test("Bauen: Abstand zu jedem Weg, nicht nur zu Weg 0")
    func buildDistanceToEveryPath() {
        #expect(sim.map.placement(of: Cell(x: 20, y: 6), occupied: []) == .tooCloseToPath)
        #expect(sim.map.placement(of: Cell(x: 22, y: 6), occupied: []) == .free)
    }

    @Test("Die Furt bremst nur auf dem Weg, der durch sie führt")
    func fordOnlyOnItsPath() {
        var config = Self.config()
        config.map.fords = [CellRect(x: 19, y: 4, width: 2, height: 3)]
        config.terrain = TerrainConfig(ford: .init(speedFactor: 0.5, chainRadiusFactor: 1))
        let sim = Simulation(config: config)
        #expect(config.issues().isEmpty, "die Furt berührt Weg 1, das genügt")
        var state = game([onSouth(1, at: 6), TestConfig.enemy(2, at: 6)], sim: sim)
        sim.step(&state)
        let perTick = 1 / Double(config.simulation.ticksPerSecond)
        #expect(enemy(1, in: state)?.distance == 6 + 0.5 * perTick)
        #expect(enemy(2, in: state)?.distance == 6 + perTick)
    }

    @Test("Zerfall und Ruf bleiben auf dem Weg des Elternteils")
    func childrenKeepPath() throws {
        var config = HealerSplitterTests.config()
        config.map = Self.config().map
        config.waves = Self.config().waves
        let sim = Simulation(config: config)
        var state = game([Enemy(id: 1, kind: .puffball, hp: 5, maxHP: 100, distance: 6, route: 1)], sim: sim)
        sim.step(&state, commands: [.build(.watch, Cell(x: 22, y: 5))])
        let children = state.enemies.filter { $0.kind == .sporeling }
        #expect(children.count == 3)
        #expect(children.allSatisfy { $0.route == 1 })
        #expect(children.allSatisfy { sim.map.position(of: $0).x == 20 }, "am Todesort auf Weg 1")
    }

    @Test("Steinregen rastet am nächsten Punkt irgendeines Wegs ein und trifft auf beiden Wegen")
    func stoneRainHitsBothPaths() {
        var config = Self.config()
        config.ability = AbilityTests.ability
        let sim = Simulation(config: config)
        // Nahe an Weg 1, weit weg von Weg 0: rastet auf Weg 1 ein.
        var state = game([], sim: sim)
        let events = sim.step(&state, commands: [.useAbility(Point(x: 20.6, y: 6))])
        #expect(events.contains(.abilityCast(center: Point(x: 20, y: 6), impactTick: 15)))
        // Am Treffpunkt stehen Gegner beider Wege an derselben Stelle.
        var meet = game([TestConfig.enemy(1, at: 20), onSouth(2, at: 11)], sim: sim)
        meet.enemies[0].stunUntilTick = 100
        meet.enemies[1].stunUntilTick = 100
        sim.step(&meet, commands: [.useAbility(Point(x: 20, y: 0.5))])
        for _ in 0..<15 { sim.step(&meet) }
        #expect(enemy(1, in: meet)?.hp == 60)
        #expect(enemy(2, in: meet)?.hp == 60)
    }

    @Test("Bollwerk auf dem gemeinsamen Stück hält beide Wege, sonst nur den eigenen")
    func bulwarkOnSharedStretch() {
        var config = Self.config()
        config.ability = BulwarkTests.ability
        let sim = Simulation(config: config)
        var state = game([TestConfig.enemy(1, at: 29), onSouth(2, at: 20)], sim: sim)
        sim.step(&state, commands: [.useAbility(Point(x: 30, y: 0.5))])
        #expect(state.ability.barrier?.routeDistances == [30, 21])
        for _ in 0..<59 { sim.step(&state) }
        #expect(enemy(1, in: state)?.distance == 30)
        #expect(enemy(2, in: state)?.distance == 21)

        // Eine Mauer nur auf Weg 0 hält niemanden auf Weg 1.
        var apart = game([onSouth(1, at: 1)], sim: sim)
        sim.step(&apart, commands: [.useAbility(Point(x: 5, y: 0.5))])
        #expect(apart.ability.barrier?.routeDistances == [5, nil])
        for _ in 0..<59 { sim.step(&apart) }
        #expect((enemy(1, in: apart)?.distance ?? 0) > 2.9)

        // Auf Weg 1 eingerastet: Strecke und Weg gelten für Weg 1, Weg 0 läuft frei.
        var south = game([onSouth(1, at: 5), TestConfig.enemy(2, at: 5)], sim: sim)
        sim.step(&south, commands: [.useAbility(Point(x: 20.4, y: 5))])
        #expect(south.ability.barrier?.route == 1)
        #expect(south.ability.barrier?.distance == 6.5)
        #expect(south.ability.barrier?.routeDistances == [nil, 6.5])
        for _ in 0..<59 { sim.step(&south) }
        #expect(enemy(1, in: south)?.distance == 6.5)
        #expect((enemy(2, in: south)?.distance ?? 0) > 6.9)
    }

    @Test("Prüfsumme unterscheidet den Weg; ein Weg 0 ändert sie nicht")
    func checksumSeesRoute() {
        let state = game([TestConfig.enemy(1, at: 5)])
        var other = state
        other.enemies[0].route = 1
        #expect(other.checksum != state.checksum)
        var zero = state
        zero.pendingSpawns = [PendingSpawn(tick: 9, enemy: .raider, hpScale: 1)]
        var routed = zero
        routed.pendingSpawns[0].route = 1
        #expect(routed.checksum != zero.checksum)
    }

    @Test("Abdeckung ist nach dem Anteil der Gegner je Weg gewichtet, bei einem Weg unverändert")
    func coverageWeighted() {
        var config = Self.config()
        config.waves = [WaveConfig(hpScale: 1, groups: [
            SpawnGroup(enemy: .raider, count: 1, interval: 1),
            SpawnGroup(enemy: .raider, count: 9, interval: 1, path: 1),
        ])]
        let sim = Simulation(config: config)
        #expect(sim.map.routeWeights == [0.1, 0.9])
        let center = Cell(x: 22, y: 5).center
        let expected = 0.1 * sim.map.routes[0].coverage(around: center, radius: 3)
            + 0.9 * sim.map.routes[1].coverage(around: center, radius: 3)
        #expect(sim.map.coverage(around: center, radius: 3) == expected)
        let single = Simulation(config: TestConfig.make())
        let near = Cell(x: 5, y: 1).center
        #expect(single.map.coverage(around: near, radius: 3) == single.map.path.coverage(around: near, radius: 3))
    }

    // MARK: Laden

    @Test("Prüfung: anderes Ende, unbekannter Weg, ungenutzter Weg, Insel zu nah an Weg 1")
    func validation() {
        var config = Self.config()
        config.map.paths = [[Point(x: 20, y: 11.5), Point(x: 20, y: 0.5)]]
        #expect(config.issues() == [ConfigIssue(field: "map.paths[0]", rule: .pathsEndApart)])

        config = Self.config()
        config.waves[0].groups[1].path = 2
        #expect(config.issues().contains(ConfigIssue(field: "waves[0].groups[1].path", rule: .unknownPath)))
        #expect(config.issues().contains(ConfigIssue(field: "map.paths[0]", rule: .pathUnused)))

        config = Self.config()
        config.map.paths = [[Point(x: 40, y: 0.5)]]
        #expect(config.issues().contains(ConfigIssue(field: "map.paths[0]", rule: .pathTooShort)))

        config = Self.config()
        config.map.zones = [BuildZone(id: "unten", kind: .longSide, rects: [CellRect(x: 19, y: 5, width: 3, height: 1)])]
        #expect(config.issues() == [ConfigIssue(field: "map.zones[0].rects[0]", rule: .zoneOnPath)])
    }

    @Test("Gesicherter Stand: mit Weg lädt, ein Weg, den die Mission nicht hat, wird verworfen")
    func suspendedRoute() throws {
        var state = game([onSouth(1, at: 5)])
        state.nextEntityID = 100
        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        #expect(decoded == state)
        #expect(SuspendedBattle(node: "test", rules: "", seed: 1, state: state).problems(for: sim).isEmpty)
        state.enemies[0].route = 2
        #expect(!SuspendedBattle(node: "test", rules: "", seed: 1, state: state).problems(for: sim).isEmpty)
        let single = Simulation(config: TestConfig.make())
        state.enemies[0].route = 1
        #expect(!SuspendedBattle(node: "test", rules: "", seed: 1, state: state).problems(for: single).isEmpty)
    }
}
