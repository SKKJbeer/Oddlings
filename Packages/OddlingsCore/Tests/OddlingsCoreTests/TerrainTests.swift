import Testing
@testable import OddlingsCore

/// Gelände mit Regel (A-6, D-230 bis D-232). Eigene Werte (testing-strategy.md,
/// Regel 4): Anhöhe ×1,2 Reichweite auf höchstens 2 Feldern, Furt ×0,85 Tempo und
/// ×1,3 Sprungradius. Weg in Zeile 0,5 wie in `TestConfig`.
@Suite("Gelände")
struct TerrainTests {
    static let height = BuildZone(id: "anhoehe", kind: .height, rects: [CellRect(x: 5, y: 3, width: 1, height: 1)])
    static let plain = BuildZone(id: "wiese", kind: .longSide, rects: [CellRect(x: 10, y: 3, width: 1, height: 1)])
    static let ford = CellRect(x: 9, y: 0, width: 3, height: 1)

    static func config() -> BalanceConfig {
        var config = TestConfig.make()
        config.map.zones = [height, plain]
        config.map.fords = [ford]
        config.terrain = TerrainConfig(height: .init(rangeFactor: 1.2, maxCells: 2),
                                       ford: .init(speedFactor: 0.85, chainRadiusFactor: 1.3))
        return config
    }

    let sim = Simulation(config: TerrainTests.config())

    private func tower(_ kind: TowerKind, at cell: Cell) -> Tower {
        Tower(id: 1, kind: kind, cell: cell, cooldownTicks: 0, spent: 10)
    }

    private func game(_ enemies: [Enemy]) -> GameState {
        var state = sim.newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.enemies = enemies
        state.nextEntityID = 100
        return state
    }

    // MARK: Anhöhe

    @Test("Ein Turm auf der Anhöhe hat 1,2-fache Reichweite, daneben nicht")
    func heightLiftsRange() throws {
        for kind in TowerKind.combat {
            let base = try #require(sim.config.stats(of: kind, level: 1)).range
            #expect(abs(try #require(sim.stats(of: tower(kind, at: Cell(x: 5, y: 3)))).range - base * 1.2) < 1e-9)
            #expect(try #require(sim.stats(of: tower(kind, at: Cell(x: 10, y: 3)))).range == base)
            #expect(abs(try #require(sim.stats(of: kind, level: 1, at: Cell(x: 5, y: 3))).range - base * 1.2) < 1e-9,
                    "die Vorschau vor dem Bau rechnet dasselbe")
        }
    }

    @Test("Die Anhöhe trifft einen Gegner, den derselbe Turm ohne Anhöhe nicht trifft")
    func heightReachesFurther() {
        // Zellmitte (5,5; 3,5), Gegner bei x = 7,4: Abstand 3,55, Reichweite 3 bzw. 3,6.
        let enemy = TestConfig.enemy(7, at: 7.4)
        var state = game([enemy])
        state.towers = [tower(.watch, at: Cell(x: 5, y: 3))]
        #expect(sim.aim(of: state.towers[0], in: state) == [7])
        _ = sim.step(&state)
        #expect(state.enemies.first?.hp == 90, "der Wachturm schießt")

        var flat = TerrainTests.config()
        flat.map.zones = [BuildZone(id: "anhoehe", kind: .longSide, rects: [CellRect(x: 5, y: 3, width: 1, height: 1)]),
                          TerrainTests.plain]
        flat.terrain?.height = nil
        let plainSim = Simulation(config: flat)
        var other = game([enemy])
        other.towers = [tower(.watch, at: Cell(x: 5, y: 3))]
        #expect(plainSim.aim(of: other.towers[0], in: other).isEmpty)
    }

    @Test("Die Spezialisierung auf der Anhöhe behält den Faktor")
    func heightKeepsFactorOnSpecialization() throws {
        let config = try BalanceConfig.bundledMission(named: "mission-05a")
        var lifted = config
        lifted.map.zones = [BuildZone(id: "kuppe", kind: .height, rects: [config.map.zones![0].rects[0]])] + config.map.zones!.dropFirst()
        lifted.terrain = TerrainConfig(height: .init(rangeFactor: 1.2, maxCells: 100))
        let liftedSim = Simulation(config: lifted)
        let cell = lifted.map.zones![0].cells[0]
        let special = try #require(Specialization.allCases.first { config.stats(of: $0.tower, specialization: $0) != nil })
        let base = try #require(config.stats(of: special.tower, specialization: special)).range
        var raised = tower(special.tower, at: cell)
        raised.level = 2
        raised.specialization = special
        #expect(abs(try #require(liftedSim.stats(of: raised)).range - base * 1.2) < 1e-9)
    }

    // MARK: Furt

    @Test("In der Furt läuft ein Gegner 0,85-mal so schnell, außerhalb normal")
    func fordSlows() {
        var state = game([TestConfig.enemy(1, at: 9.5), TestConfig.enemy(2, at: 2)])
        for _ in 0..<30 { _ = sim.step(&state) }
        #expect(abs(state.enemies[0].distance - 10.35) < 1e-9)
        #expect(abs(state.enemies[1].distance - 3) < 1e-9)
    }

    @Test("Furt und Sporen multiplizieren sich")
    func fordStacksWithSpores() {
        var enemy = TestConfig.enemy(1, at: 9.5)
        enemy.slow = SlowEffect(factor: 0.5, untilTick: 1_000)
        var state = game([enemy])
        for _ in 0..<30 { _ = sim.step(&state) }
        #expect(abs(state.enemies[0].distance - 9.925) < 1e-9)
    }

    @Test("Aus der Furt springt der Blitz 1,3-mal so weit, vom trockenen Ufer nicht")
    func lightningJumpsFurtherFromFord() throws {
        let stats = try #require(sim.config.towers[.lightning])
        // Abstand 1,6: größer als 1,3, aber kleiner als 1,69.
        let wet = [TestConfig.enemy(1, at: 10), TestConfig.enemy(2, at: 11.6)]
        #expect(sim.chainTargets(in: wet, from: 0, stats: stats).count == 2)
        let dry = [TestConfig.enemy(1, at: 20), TestConfig.enemy(2, at: 21.6)]
        #expect(sim.chainTargets(in: dry, from: 0, stats: stats).count == 1)
    }

    @Test("Ohne Gelände rechnet alles wie vorher")
    func noTerrainNoChange() {
        let plain = Simulation(config: TestConfig.make())
        var state = plain.newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.enemies = [TestConfig.enemy(1, at: 9.5)]
        for _ in 0..<30 { _ = plain.step(&state) }
        #expect(abs(state.enemies[0].distance - 10.5) < 1e-9)
        #expect(plain.rangeFactor(at: Cell(x: 5, y: 3)) == 1)
    }

    // MARK: Prüfung beim Laden

    private func rules(_ config: BalanceConfig) -> [ConfigIssue.Rule] { config.issues().map(\.rule) }

    @Test("Das Testgelände ist gültig")
    func validTerrain() { #expect(TerrainTests.config().issues().isEmpty) }

    @Test("Anhöhe ohne Werte, Werte ohne Anhöhe, zu große Anhöhe werden abgewiesen")
    func heightValidation() {
        var missing = TerrainTests.config()
        missing.terrain?.height = nil
        #expect(rules(missing).contains(.terrainMissing))

        var unused = TerrainTests.config()
        unused.map.zones = [TerrainTests.plain]
        #expect(rules(unused).contains(.terrainUnused))

        var large = TerrainTests.config()
        large.map.zones = [BuildZone(id: "anhoehe", kind: .height, rects: [CellRect(x: 5, y: 3, width: 3, height: 1)])]
        #expect(rules(large).contains(.heightTooLarge))

        var weak = TerrainTests.config()
        weak.terrain?.height?.rangeFactor = 0.9
        #expect(rules(weak).contains(.mustBeAtLeastOne), "Gelände macht nie schwächer")
    }

    @Test("Furt ohne Werte, abseits des Wegs oder mit falschen Faktoren wird abgewiesen")
    func fordValidation() {
        var missing = TerrainTests.config()
        missing.terrain?.ford = nil
        #expect(rules(missing).contains(.terrainMissing))

        var unused = TerrainTests.config()
        unused.map.fords = []
        #expect(rules(unused).contains(.terrainUnused))

        var off = TerrainTests.config()
        off.map.fords = [CellRect(x: 9, y: 4, width: 3, height: 1)]
        #expect(rules(off).contains(.fordOffPath))

        var outside = TerrainTests.config()
        outside.map.fords = [CellRect(x: 38, y: 0, width: 5, height: 1)]
        #expect(rules(outside).contains(.zoneOutsideMap))

        var fast = TerrainTests.config()
        fast.terrain?.ford?.speedFactor = 1.2
        #expect(rules(fast).contains(.mustBeFraction))

        var short = TerrainTests.config()
        short.terrain?.ford?.chainRadiusFactor = 0.8
        #expect(rules(short).contains(.mustBeAtLeastOne))
    }

    @Test("Gelände ist deterministisch: zwei Läufe, dieselbe Prüfsumme")
    func deterministic() {
        var a = game([TestConfig.enemy(1, at: 8), TestConfig.enemy(2, at: 9.2), TestConfig.enemy(3, at: 10.4)])
        a.towers = [tower(.lightning, at: Cell(x: 10, y: 3))]
        var b = a
        for _ in 0..<120 {
            _ = sim.step(&a)
            _ = sim.step(&b)
        }
        #expect(a.checksum == b.checksum)
    }
}
