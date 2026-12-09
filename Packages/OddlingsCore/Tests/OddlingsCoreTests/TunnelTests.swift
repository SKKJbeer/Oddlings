import Foundation
import Testing
@testable import OddlingsCore

/// Stollen (R2-D Teil 2, D-420 bis D-425). Eigene Karte (testing-strategy.md, Regel 4):
/// der gerade Weg der Testkonfiguration in Zeile 0,5 von x = 0 bis 40; von Strecke 10 bis
/// 20 liegt er im Berg. Eine Fluglinie in Zeile 5,5 zieht über den Berg und endet an der Festung.
@Suite("Stollen")
struct TunnelTests {
    static let tunnel = TunnelConfig(path: 0, from: 10, to: 20)
    static let rule = TerrainConfig.TunnelRule(minLength: 2, entrySpace: 1, exitSpace: 3)

    static func config(tunnels: [TunnelConfig]? = [tunnel]) -> BalanceConfig {
        var config = TestConfig.make()
        config.map.tunnels = tunnels
        config.map.airPaths = [[Point(x: 0, y: 5.5), Point(x: 30, y: 5.5), Point(x: 40, y: 0.5)]]
        config.terrain = tunnels == nil ? nil : TerrainConfig(tunnel: rule)
        config.towers[.watch]?.hitsAir = true
        config.enemies[.shadowFlyer] = EnemyConfig(hp: 50, speed: 1, reward: 5, leakDamage: 1, flying: true)
        config.enemies[.shieldBearer] = EnemyConfig(hp: 200, speed: 1, reward: 8, leakDamage: 1,
                                                    shield: ShieldConfig(frontArc: 60, frontScale: 0.25, coverRange: 1))
        config.waves = [WaveConfig(hpScale: 1, groups: [
            SpawnGroup(enemy: .raider, count: 1, interval: 1),
            SpawnGroup(enemy: .shadowFlyer, count: 1, interval: 1, path: 1),
        ])]
        return config
    }

    let sim = Simulation(config: TunnelTests.config())
    let open = Simulation(config: TunnelTests.config(tunnels: nil))

    private func game(_ enemies: [Enemy], sim: Simulation? = nil) -> GameState {
        var state = (sim ?? self.sim).newGame(seed: 1)
        state.waveIndex = 0
        state.pendingSpawns = []
        state.nextWaveTick = nil
        state.enemies = enemies
        return state
    }

    @Test("Die Testkarte ist gültig")
    func configIsValid() {
        #expect(sim.config.issues().isEmpty)
        #expect(open.config.issues().isEmpty)
    }

    @Test("Im Berg ab from, draußen ab to (D-420)")
    func boundaries() {
        #expect(!sim.map.isHidden(route: nil, distance: 9.99))
        #expect(sim.map.isHidden(route: nil, distance: 10))
        #expect(sim.map.isHidden(route: 0, distance: 19.99))
        #expect(!sim.map.isHidden(route: 0, distance: 20))
        #expect(!sim.map.isHidden(route: 1, distance: 15), "die Fluglinie liegt nie im Berg")
    }

    @Test("Sichtbarkeit fürs Bild: 0 im Berg, linear am Mundloch, 1 draußen (D-424)")
    func visibility() {
        #expect(sim.map.visibility(route: 0, distance: 15, fade: 0.5) == 0)
        #expect(sim.map.visibility(route: 0, distance: 9.75, fade: 0.5) == 0.5)
        #expect(sim.map.visibility(route: 0, distance: 20.25, fade: 0.5) == 0.5)
        #expect(sim.map.visibility(route: 0, distance: 5, fade: 0.5) == 1)
        #expect(open.map.visibility(route: 0, distance: 15, fade: 0.5) == 1)
    }

    @Test("Im Berg zielt kein Turm, draußen schon (D-421)")
    func noTargetInside() {
        let center = Point(x: 15.5, y: 2.5)
        #expect(sim.target(in: [TestConfig.enemy(1, at: 15)], around: center, range: 3, mode: .first) == nil)
        #expect(open.target(in: [TestConfig.enemy(1, at: 15)], around: center, range: 3, mode: .first) == 0)
        let exit = Point(x: 21.5, y: 2.5)
        #expect(sim.target(in: [TestConfig.enemy(1, at: 21)], around: exit, range: 3, mode: .first) == 0)
    }

    @Test("Die Kette springt nicht in den Berg (D-421)")
    func chainStopsAtTheMountain() {
        var stats = sim.config.towers[.lightning]!
        stats.chainRadius = 3
        let enemies = [TestConfig.enemy(1, at: 9), TestConfig.enemy(2, at: 10.5), TestConfig.enemy(3, at: 11)]
        #expect(sim.chainTargets(in: enemies, from: 0, stats: stats).map(\.index) == [0])
        #expect(open.chainTargets(in: enemies, from: 0, stats: stats).map(\.index) == [0, 1, 2])
    }

    @Test("Sporen, Einschläge und Steinregen erreichen niemanden im Berg (D-421)")
    func areaIgnoresHidden() {
        let enemies = [TestConfig.enemy(1, at: 9), TestConfig.enemy(2, at: 12)]
        let around = Point(x: 10.5, y: 1)
        #expect(sim.enemiesInRange(enemies, around: around, range: 3) == [0])
        #expect(open.enemiesInRange(enemies, around: around, range: 3) == [0, 1])
    }

    @Test("Eine Bremse läuft im Berg weiter (D-421)")
    func slowKeepsWorking() {
        var enemy = TestConfig.enemy(1, at: 12)
        enemy.slow = SlowEffect(factor: 0.5, untilTick: 10_000)
        var state = game([enemy])
        for _ in 0..<30 { sim.step(&state) }
        let moved = state.enemies[0].distance - 12
        #expect(abs(moved - 0.5) < 0.01, "eine Sekunde zum halben Tempo")
    }

    @Test("Ein Schildträger im Berg deckt niemanden (D-421)")
    func hiddenBearerDoesNotCover() {
        let enemies = [TestConfig.enemy(1, at: 10.3, hp: 200, kind: .shieldBearer), TestConfig.enemy(2, at: 9.5)]
        let ahead = Point(x: 14, y: 0.5)
        #expect(open.shieldScale(for: 1, in: enemies, from: ahead) == 0.25)
        #expect(sim.shieldScale(for: 1, in: enemies, from: ahead) == 1)
    }

    @Test("Ein Wachturm über dem Berg erlegt nichts, derselbe am Ausgang schon (D-429)")
    func towerAboveTheMountainHitsNothing() {
        var above = game([TestConfig.enemy(1, at: 11)])
        sim.step(&above, commands: [.build(.watch, Cell(x: 15, y: 1))])
        for _ in 0..<(30 * 7) { sim.step(&above) }
        #expect(above.enemies.first { $0.id == 1 }?.hp == 100, "sieben Sekunden im Berg, kein Treffer")

        var exit = game([TestConfig.enemy(1, at: 18)])
        sim.step(&exit, commands: [.build(.watch, Cell(x: 22, y: 1))])
        for _ in 0..<(30 * 5) { sim.step(&exit) }
        #expect((exit.enemies.first { $0.id == 1 }?.hp ?? 0) < 100)
    }

    @Test("Abdeckung zählt den Berg nicht, ohne Stollen bitgleich (D-423)")
    func coverageSkipsTheMountain() {
        let center = Point(x: 15.5, y: 1.5)
        #expect(sim.map.coverage(around: center, radius: 3, includesAir: false) == 0)
        #expect(open.map.coverage(around: center, radius: 3, includesAir: false) > 2)
        let edge = Point(x: 9.5, y: 1.5)
        let full = open.map.coverage(around: edge, radius: 3, includesAir: false)
        let part = sim.map.coverage(around: edge, radius: 3, includesAir: false)
        #expect(part > 0 && part < full)
        // Bitgleich ohne Stollen: dieselbe Rechnung wie über den ganzen Weg.
        let route = open.map.routes[0]
        #expect(open.map.coverage(around: edge, radius: 3, includesAir: false)
            == open.map.routeWeights[0] * route.coverage(around: edge, radius: 3))
    }

    @Test("Teilweg: Stützpunkte zwischen from und to mit geschnittenen Enden")
    func slice() {
        let path = PathGeometry(points: [Point(x: 0, y: 0), Point(x: 4, y: 0), Point(x: 4, y: 4)])
        let piece = path.slice(from: 2, to: 6)
        #expect(piece?.points == [Point(x: 2, y: 0), Point(x: 4, y: 0), Point(x: 4, y: 2)])
        #expect(piece?.length == 4)
        #expect(path.slice(from: 3, to: 3) == nil)
    }

    @Test("Ohne Stollen ändert sich nichts an Mission 1")
    func missionOneUnchanged() throws {
        let config = try BalanceConfig.missionOne()
        let map = MissionMap(config: config.map)
        #expect(map.tunnels.isEmpty)
        #expect(!map.isHidden(route: nil, distance: 3))
    }

    @Test("Prüfung: zu kurz, außerhalb, Überlappung, Fluglinie, Gelände (D-422)")
    func validation() {
        func rules(_ tunnels: [TunnelConfig]?, terrain: TerrainConfig? = TerrainConfig(tunnel: TunnelTests.rule)) -> [ConfigIssue.Rule] {
            var config = TunnelTests.config(tunnels: tunnels)
            config.terrain = terrain
            return config.issues().map(\.rule)
        }
        #expect(rules([TunnelConfig(path: 0, from: 10, to: 11)]).contains(.tunnelTooShort))
        #expect(rules([TunnelConfig(path: 0, from: 0.5, to: 10)]).contains(.tunnelOutside))
        #expect(rules([TunnelConfig(path: 0, from: 30, to: 38)]).contains(.tunnelOutside))
        #expect(rules([TunnelConfig(path: 0, from: 10, to: 20), TunnelConfig(path: 0, from: 18, to: 25)])
            .contains(.tunnelsOverlap))
        #expect(rules([TunnelConfig(path: 1, from: 10, to: 20)]).contains(.tunnelNeedsGround))
        #expect(rules([TunnelConfig(path: 7, from: 10, to: 20)]).contains(.tunnelNeedsGround))
        #expect(rules([TunnelTests.tunnel], terrain: nil).contains(.terrainMissing))
        #expect(rules([], terrain: TerrainConfig(tunnel: TunnelTests.rule)).contains(.terrainUnused))
        #expect(rules([TunnelTests.tunnel], terrain: TerrainConfig(tunnel: .init(minLength: 0, entrySpace: 1, exitSpace: 3)))
            .contains(.mustBePositive))
        #expect(rules([TunnelTests.tunnel]).isEmpty)
    }
}
