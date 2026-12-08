import Foundation
import Testing
@testable import OddlingsCore

/// Lawine (R2-D, D-410 bis D-416). Eigene Karte (testing-strategy.md, Regel 4):
/// Beide Wege laufen von (0, 5,5) bis zur Gabel bei (10, 5,5). Weg 0 geht geradeaus
/// zur Festung bei x = 40 (40 lang), Weg 1 steigt nach Norden, läuft in Zeile 1,5 und
/// kommt bei x = 30 zurück (10 + 4 + 20 + 4 + 10 = 48 lang). Das Schneebrett liegt in
/// Zelle (11, 5), gleich hinter der Gabel auf Weg 0. Lawine in Welle 3.
@Suite("Lawine")
struct AvalancheTests {
    static let blocked = [Point(x: 0, y: 5.5), Point(x: 10, y: 5.5), Point(x: 40, y: 5.5)]
    static let detour = [Point(x: 0, y: 5.5), Point(x: 10, y: 5.5), Point(x: 10, y: 1.5),
                         Point(x: 30, y: 1.5), Point(x: 30, y: 5.5), Point(x: 40, y: 5.5)]
    static let avalanche = AvalancheConfig(path: 0, detour: 1, wave: 3, rect: CellRect(x: 11, y: 5, width: 1, height: 1))

    static func config() -> BalanceConfig {
        var config = TestConfig.make()
        config.map.height = 12
        config.map.path = blocked
        config.map.paths = [detour]
        config.map.avalanche = avalanche
        config.terrain = TerrainConfig(avalanche: .init(forkSlack: 1.5))
        config.enemies[.shadowFlyer] = EnemyConfig(hp: 50, speed: 1, reward: 5, leakDamage: 1, flying: true)
        config.waves = [
            WaveConfig(hpScale: 1, groups: [SpawnGroup(enemy: .raider, count: 1, interval: 1)]),
            WaveConfig(hpScale: 1, groups: [SpawnGroup(enemy: .raider, count: 1, interval: 1)]),
            WaveConfig(hpScale: 1, groups: [SpawnGroup(enemy: .raider, count: 1, interval: 1, path: 1)]),
        ]
        return config
    }

    let sim = Simulation(config: AvalancheTests.config())

    /// Stand kurz vor Welle 3: Welle 2 läuft, die nächste ist fällig.
    private func beforeWaveThree(_ enemies: [Enemy]) -> GameState {
        var state = sim.newGame(seed: 1)
        state.waveIndex = 1
        state.pendingSpawns = []
        state.nextWaveTick = state.tick
        state.enemies = enemies
        return state
    }

    private func onBlocked(_ id: Int, at distance: Double, kind: EnemyKind = .raider) -> Enemy {
        TestConfig.enemy(id, at: distance, hp: 1_000, kind: kind)
    }

    @Test("Die Testkarte ist gültig, die Gabel liegt bei 10")
    func configIsValid() {
        #expect(sim.config.issues().isEmpty)
        #expect(sim.map.avalancheFork == 10)
    }

    @Test("Die Lawine geht genau mit ihrer Welle ab, nicht vorher (D-411)")
    func fallsWithItsWave() {
        var state = sim.newGame(seed: 1)
        var fell: [Int] = []
        for _ in 0..<(30 * 60) where state.waveIndex < 2 || fell.isEmpty {
            let events = sim.step(&state)
            if events.contains(where: { if case .avalancheFell = $0 { true } else { false } }) {
                fell.append(state.waveIndex)
            }
        }
        #expect(fell == [2], "einmal, in dem Takt, in dem Welle 3 beginnt")
        #expect(sim.map.avalancheHasFallen(waveIndex: 2))
        #expect(!sim.map.avalancheHasFallen(waveIndex: 1))
    }

    @Test("Vor der Gabel wechselt, wer auf dem gesperrten Weg läuft, mit gleicher Strecke (D-412)")
    func reroutesBeforeTheFork() {
        var state = beforeWaveThree([onBlocked(1, at: 4), onBlocked(2, at: 10), onBlocked(3, at: 10.5)])
        let events = sim.step(&state)
        #expect(events.contains(.avalancheFell(rerouted: [1, 2])))
        let byID = { (id: Int) in state.enemies.first { $0.id == id } }
        #expect(byID(1)?.route == 1)
        #expect(byID(2)?.route == 1)
        #expect(byID(3)?.route == nil, "schon hinter der Gabel: läuft weiter")
        #expect(byID(1)!.distance > 4 && byID(1)!.distance < 4.1, "behält seine Strecke")
        #expect(sim.map.position(of: byID(1)!).y == 5.5, "springt nicht")
    }

    @Test("Ab der Gabel führt der Umweg nach Norden")
    func reroutedTakesTheDetour() {
        var state = beforeWaveThree([onBlocked(1, at: 9)])
        for _ in 0..<(30 * 3) { sim.step(&state) }
        let enemy = state.enemies.first { $0.id == 1 }!
        #expect(enemy.route == 1)
        #expect(sim.map.position(of: enemy).x == 10)
        #expect(sim.map.position(of: enemy).y < 5.5)
    }

    @Test("Flieger kümmert die Lawine nicht (D-410)")
    func flyersStay() {
        var state = beforeWaveThree([onBlocked(1, at: 4, kind: .shadowFlyer)])
        let events = sim.step(&state)
        #expect(events.contains(.avalancheFell(rerouted: [])))
        #expect(state.enemies.first?.route == nil)
    }

    @Test("Wer aus einer früh gerufenen Welle noch erscheint, kommt auf dem Umweg (D-412)")
    func pendingSpawnsTakeTheDetour() {
        var state = beforeWaveThree([])
        state.pendingSpawns = [PendingSpawn(tick: state.tick + 30, enemy: .raider, hpScale: 1)]
        sim.step(&state)
        #expect(state.pendingSpawns.first?.route == 1)
    }

    @Test("Ein Stand nach der Lawine übersteht Sichern und Laden (D-416)")
    func survivesSaving() throws {
        var state = beforeWaveThree([onBlocked(1, at: 4)])
        sim.step(&state)
        let data = try JSONEncoder().encode(state)
        let loaded = try JSONDecoder().decode(GameState.self, from: data)
        #expect(loaded == state)
        #expect(sim.map.avalancheHasFallen(waveIndex: loaded.waveIndex))
    }

    // MARK: Prüfungen (jede einmal rot)

    private func issues(_ change: (inout BalanceConfig) -> Void) -> [ConfigIssue.Rule] {
        var config = Self.config()
        change(&config)
        return config.issues().map(\.rule)
    }

    @Test("Ohne Werte in terrain ist die Lawine ungültig")
    func needsTerrain() {
        let found1 = issues { c in c.terrain = nil; return }
        #expect(found1 == [.terrainMissing])
        let found2 = issues { c in c.map.avalanche = nil; return }
        #expect(found2.contains(.terrainUnused))
    }

    @Test("Eine Gruppe ab der Lawine auf dem gesperrten Weg ist ungültig (D-413)")
    func groupOnBlockedPath() {
        let found3 = issues { c in c.waves[2].groups[0].path = nil; return }
        #expect(found3.contains(.groupOnBlockedPath))
    }

    @Test("Welle außerhalb, gleiche Wege oder Fluglinie sind ungültig")
    func badReferences() {
        let found4 = issues { c in c.map.avalanche?.wave = 4; return }
        #expect(found4 == [.avalancheWaveOutside])
        let found5 = issues { c in c.map.avalanche?.wave = 0; return }
        #expect(found5 == [.avalancheWaveOutside])
        let found6 = issues { c in c.map.avalanche?.detour = 0; return }
        #expect(found6.contains(.avalancheNeedsGround))
        let found7 = issues { c in c.map.avalanche?.detour = 5; return }
        #expect(found7.contains(.avalancheNeedsGround))
    }

    @Test("Wege ohne gemeinsamen Anfang sind ungültig (D-412)")
    func needsFork() {
        let found8 = issues { c in c.map.paths = [[Point(x: 0, y: 1.5), Point(x: 40, y: 5.5)]]; return }
        #expect(found8 == [.avalancheNoFork])
    }

    @Test("Das Schneebrett liegt gleich hinter der Gabel und nicht auf dem Umweg (D-412)")
    func slabPlacement() {
        let found9 = issues { c in c.map.avalanche?.rect = CellRect(x: 20, y: 5, width: 1, height: 1); return }
        #expect(found9 == [.avalancheOffFork])
        let found10 = issues { c in c.map.avalanche?.rect = CellRect(x: 11, y: 0, width: 1, height: 1); return }
        #expect(found10 == [.avalancheOffFork])
        let found11 = issues { c in c.map.avalanche?.rect = CellRect(x: 9, y: 4, width: 3, height: 2); return }
        #expect(found11
            .contains(.avalancheBlocksDetour))
        let found12 = issues { c in c.terrain?.avalanche?.forkSlack = 0; return }
        #expect(found12.contains(.mustBePositive))
    }
}
