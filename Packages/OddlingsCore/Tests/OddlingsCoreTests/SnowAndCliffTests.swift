import Foundation
import Testing
@testable import OddlingsCore

/// Schneewehe und Klippe (R2-B Teil 3, D-383, D-384). Karte wie `FlyerTests`: Bodenweg in
/// Zeile 0,5, Fluglinie in Zeile 5,5. Eigene Werte (testing-strategy.md, Regel 4): Wehe ×0,85
/// über x 9 bis 12 und die ganze Höhe bis Zeile 6, damit auch ein Flieger darin liegt; Klippe
/// ×1,2 am Boden, ×1,56 gegen Flieger auf Zelle (10, 1), Vergleichsinsel auf (20, 1).
@Suite("Schneewehe und Klippe")
struct SnowAndCliffTests {
    static let drift = CellRect(x: 9, y: 0, width: 3, height: 6)
    static let cliff = BuildZone(id: "klippe", kind: .cliff, rects: [CellRect(x: 10, y: 1, width: 1, height: 1)])
    static let plain = BuildZone(id: "wiese", kind: .longSide, rects: [CellRect(x: 20, y: 1, width: 1, height: 1)])

    static func config() -> BalanceConfig {
        var config = FlyerTests.config()
        config.map.zones = [cliff, plain]
        config.map.snowdrifts = [drift]
        config.terrain = TerrainConfig(snowdrift: .init(speedFactor: 0.85),
                                       cliff: .init(rangeFactor: 1.2, airRangeFactor: 1.56, maxCells: 2))
        return config
    }

    let sim = Simulation(config: SnowAndCliffTests.config())

    private func tower(_ kind: TowerKind, at cell: Cell) -> Tower {
        Tower(id: 1, kind: kind, cell: cell, cooldownTicks: 0, spent: 10)
    }

    private func flyer(_ id: Int, at distance: Double) -> Enemy {
        Enemy(id: id, kind: .shadowFlyer, hp: 100, maxHP: 100, distance: distance, route: 1)
    }

    private func game(_ enemies: [Enemy]) -> GameState {
        var state = sim.newGame(seed: 1)
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.enemies = enemies + [TestConfig.enemy(99, at: 0, hp: 1_000_000)]
        state.nextEntityID = 100
        return state
    }

    @Test("Das Testgelände ist gültig")
    func valid() { #expect(SnowAndCliffTests.config().issues().isEmpty) }

    // MARK: Schneewehe

    @Test("In der Wehe läuft ein Bodengegner 0,85-mal so schnell, außerhalb normal")
    func driftSlowsWalkers() {
        var state = game([TestConfig.enemy(1, at: 9.5), TestConfig.enemy(2, at: 2)])
        for _ in 0..<30 { sim.step(&state) }
        #expect(abs(state.enemies[0].distance - 10.35) < 1e-9)
        #expect(abs(state.enemies[1].distance - 3) < 1e-9)
    }

    @Test("Ein Flieger über der Wehe fliegt ungebremst (D-363)")
    func driftIgnoresFlyers() {
        #expect(sim.map.isSnowdrift(sim.map.position(of: flyer(1, at: 9.5))), "der Flieger liegt in der Wehe")
        var state = game([flyer(1, at: 9.5)])
        for _ in 0..<30 { sim.step(&state) }
        #expect(abs(state.enemies[0].distance - 10.5) < 1e-9)
    }

    @Test("Wehe und Sporen multiplizieren sich")
    func driftStacksWithSpores() {
        var enemy = TestConfig.enemy(1, at: 9.5)
        enemy.slow = SlowEffect(factor: 0.5, untilTick: 1_000)
        var state = game([enemy])
        for _ in 0..<30 { sim.step(&state) }
        #expect(abs(state.enemies[0].distance - 9.925) < 1e-9)
    }

    @Test("Aus der Wehe springt der Blitz nicht weiter (kein Kettenbonus)")
    func driftNoChainBonus() throws {
        let stats = try #require(sim.config.towers[.lightning])
        let inDrift = [TestConfig.enemy(1, at: 10), TestConfig.enemy(2, at: 11.6)]
        #expect(sim.chainTargets(in: inDrift, from: 0, stats: stats).count == 1)
    }

    // MARK: Klippe

    @Test("Ein Turm auf der Klippe hat am Boden 1,2-fache Reichweite, daneben nicht")
    func cliffLiftsGroundRange() throws {
        for kind in TowerKind.combat {
            let base = try #require(sim.config.stats(of: kind, level: 1)).range
            #expect(abs(try #require(sim.stats(of: tower(kind, at: Cell(x: 10, y: 1)))).range - base * 1.2) < 1e-9)
            #expect(try #require(sim.stats(of: tower(kind, at: Cell(x: 20, y: 1)))).range == base)
            #expect(abs(sim.rangeFactor(at: Cell(x: 10, y: 1)) - 1.2) < 1e-9)
        }
        #expect(abs(try #require(sim.airRange(of: tower(.watch, at: Cell(x: 10, y: 1)))) - 3 * 1.56) < 1e-9)
        #expect(sim.airRange(of: tower(.watch, at: Cell(x: 20, y: 1))) == nil)
    }

    @Test("Auf der Klippe trifft der Wachturm einen Flieger, den er daneben nicht erreicht")
    func cliffReachesFlyers() {
        // Zellmitte (10,5; 1,5), Flieger bei (10,5; 5,5): Abstand 4. Boden 3,6, Luft 4,68.
        var state = game([flyer(1, at: 10.5)])
        state.towers = [tower(.watch, at: Cell(x: 10, y: 1))]
        #expect(sim.aim(of: state.towers[0], in: state) == [1])
        sim.step(&state)
        #expect(state.enemies.first?.hp == 90, "der Wachturm schießt in die Luft")

        var flat = game([flyer(1, at: 20.5)])
        flat.towers = [tower(.watch, at: Cell(x: 20, y: 1))]
        #expect(sim.aim(of: flat.towers[0], in: flat).isEmpty, "ohne Klippe reicht er nicht")
    }

    @Test("Die Luftreichweite gilt nicht am Boden und nicht für Türme ohne hitsAir")
    func cliffAirRangeOnlyForFlyers() {
        // Bodengegner 4 Felder weiter: außerhalb von 3,6, obwohl innerhalb von 4,68.
        var state = game([TestConfig.enemy(1, at: 14.4)])
        state.towers = [tower(.watch, at: Cell(x: 10, y: 1))]
        #expect(sim.aim(of: state.towers[0], in: state).isEmpty)
        var spore = game([flyer(1, at: 10.5)])
        spore.towers = [tower(.spore, at: Cell(x: 10, y: 1))]
        #expect(sim.aim(of: spore.towers[0], in: spore).isEmpty, "Sporen treffen nie Flieger")
    }

    @Test("Ohne Klippe und Wehe rechnet alles wie vorher")
    func noTerrainNoChange() {
        let plain = Simulation(config: FlyerTests.config())
        #expect(plain.rangeFactor(at: Cell(x: 10, y: 1)) == 1)
        #expect(plain.airRange(of: tower(.watch, at: Cell(x: 10, y: 1))) == nil)
        #expect(!plain.map.isSnowdrift(Point(x: 10, y: 0.5)))
    }

    // MARK: Prüfung beim Laden

    private func rules(_ config: BalanceConfig) -> [ConfigIssue.Rule] { config.issues().map(\.rule) }

    @Test("Wehe ohne Werte, Werte ohne Wehe, Wehe nur an der Fluglinie werden abgewiesen")
    func driftValidation() {
        var missing = SnowAndCliffTests.config()
        missing.terrain?.snowdrift = nil
        #expect(rules(missing).contains(.terrainMissing))

        var unused = SnowAndCliffTests.config()
        unused.map.snowdrifts = []
        #expect(rules(unused).contains(.terrainUnused))

        var airOnly = SnowAndCliffTests.config()
        airOnly.map.snowdrifts = [CellRect(x: 9, y: 5, width: 3, height: 1)]
        #expect(rules(airOnly).contains(.snowdriftOffPath), "die Wehe muss einen Bodenweg berühren")

        var strong = SnowAndCliffTests.config()
        strong.terrain?.snowdrift?.speedFactor = 1.2
        #expect(rules(strong).contains(.mustBeFraction))
    }

    @Test("Klippe ohne Werte, zu große Klippe, Luft schwächer als Boden werden abgewiesen")
    func cliffValidation() {
        var missing = SnowAndCliffTests.config()
        missing.terrain?.cliff = nil
        #expect(rules(missing).contains(.terrainMissing))

        var unused = SnowAndCliffTests.config()
        unused.map.zones = [SnowAndCliffTests.plain]
        #expect(rules(unused).contains(.terrainUnused))

        var large = SnowAndCliffTests.config()
        large.map.zones = [BuildZone(id: "klippe", kind: .cliff, rects: [CellRect(x: 10, y: 1, width: 3, height: 1)])]
        #expect(rules(large).contains(.cliffTooLarge))

        var weak = SnowAndCliffTests.config()
        weak.terrain?.cliff?.airRangeFactor = 1.1
        #expect(rules(weak).contains(.airRangeBelowGround))
    }
}
