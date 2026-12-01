import Testing
@testable import OddlingsCore

/// Gelände in Region 1 (A-7, D-237): Anhöhe in M4 und M7, Furt in M5a und M7.
/// Die Orte hat das Labor gewählt; die Tests halten fest, dass jeder Ort seine Regel
/// sichtbar macht, nicht die genauen Zahlen.
@Suite("Gelände in Region 1")
struct RegionTerrainTests {
    static let withHeight = ["mission-04", "mission-07"]
    static let withFord = ["mission-05a", "mission-07"]
    static let without = ["mvp-mission-01", "mission-02", "mission-03", "mission-05b", "mission-06a", "mission-06b"]

    @Test("Die Anhöhe sieht weiter auf den Weg als dieselbe Zelle ohne Anhöhe", arguments: withHeight)
    func heightReachesMorePath(name: String) throws {
        let sim = Simulation(config: try BalanceConfig.bundledMission(named: name))
        let hills = sim.map.zones.filter { $0.kind == .height }
        #expect(hills.count == 1, "\(name): genau eine Anhöhe")
        let range = try #require(sim.config.stats(of: .watch, level: 1)).range
        for cell in try #require(hills.first).cells {
            #expect(sim.rangeFactor(at: cell) > 1)
            let plain = sim.map.path.coverage(around: cell.center, radius: range)
            let lifted = sim.map.path.coverage(around: cell.center, radius: range * sim.rangeFactor(at: cell))
            #expect(lifted > plain + 1, "\(name) \(cell): \(plain) → \(lifted)")
        }
    }

    @Test("In der Furt läuft ein Gegner langsamer als davor", arguments: withFord)
    func fordSlowsOnTheMissionPath(name: String) throws {
        let sim = Simulation(config: try BalanceConfig.bundledMission(named: name))
        let ford = try #require(sim.map.fords.first)
        let path = sim.map.path
        let step = 0.05
        let wet = try #require(stride(from: 0, to: path.length, by: step).first { sim.map.isFord(path.position(at: $0)) })
        func walked(from distance: Double) -> Double {
            var state = sim.newGame(seed: 1)
            state.pendingSpawns = []
            state.nextWaveTick = nil
            state.enemies = [TestConfig.enemy(1, at: distance)]
            _ = sim.step(&state)
            return state.enemies[0].distance - distance
        }
        #expect(walked(from: wet + step) < walked(from: max(0, wet - 1)), "\(name): Furt \(ford)")
    }

    @Test("Die übrigen Missionen haben kein Gelände", arguments: without)
    func othersPlain(name: String) throws {
        let config = try BalanceConfig.bundledMission(named: name)
        #expect(config.terrain == nil)
        #expect((config.map.fords ?? []).isEmpty)
        #expect(!(config.map.zones ?? []).contains { $0.kind == .height })
    }
}
