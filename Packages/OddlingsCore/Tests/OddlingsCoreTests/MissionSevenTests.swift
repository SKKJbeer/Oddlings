import Foundation
import Testing
@testable import OddlingsCore
import OddlingsLab

/// Mission 7 „Bosslichtung“, der Boss von Region 1 (P3-4, K7). Werte sind
/// Hypothese bis nach dem Spieltest; die Tests halten Beziehungen fest.
@Suite("Mission 7")
struct MissionSevenTests {
    let sim: Simulation
    let strategies: [(name: String, order: [StrategyStep])]

    init() throws {
        let config = try BalanceConfig.bundledMission(named: "mission-07")
        sim = Simulation(config: config)
        strategies = Strategies.of(config)
    }

    /// D-240 (Karte S40): Der Boss steht an der Kurve von D-146 (Reserve 1,12
    /// beim ersten Spielen). Ohne Rang und Ausrüstung darf dort jede Bauweise
    /// verlieren; Sieg und Boss gelten für das erste Spielen, mit jedem Volk.
    /// Seit T-2 (D-441) gewinnt dort, wer nach Kontern baut; Falkenhorste allein
    /// verlieren an den Sporlingen, die Bolzen nicht treffen (D-449).
    /// Die freie Wahl reicht dort nicht mehr, der Boss verlangt die Ruinen-Formen
    /// oder Fäulnis mit Falkenhorsten.
    private func firstPlays() throws -> [(race: Race, sim: Simulation)] {
        try FirstPlay.all(races: Race.allCases).filter { $0.mission.mission.id == "mission-07" }
            .map { ($0.race, Simulation(config: $0.greedyConfig)) }
    }

    private func order(_ name: String) throws -> [StrategyStep] {
        try #require(strategies.first { $0.name == name }, "\(name)").order
    }

    /// Wie weit der Boss beim Spielen einer Bauweise kam: kleinster Lebensanteil
    /// und ob er den Schild gehoben hat.
    private func bossRun(_ name: String, on sim: Simulation) throws -> (outcome: Outcome?, lowest: Double, shield: Bool) {
        var bot = LabBot(sim: sim, order: try order(name), profile: .greedy(castsAbility: true),
                         weights: LabConfig.standard.greedy)
        var state = sim.newGame(seed: 1)
        var lowest = 1.0, shield = false
        while !state.isOver {
            for event in sim.step(&state, commands: bot.commands(for: state)) {
                if case .bossShieldRaised = event { shield = true }
            }
            for enemy in state.enemies where enemy.kind == .moorKing { lowest = min(lowest, enemy.hp / enemy.maxHP) }
        }
        return (state.outcome, lowest, shield)
    }

    @Test("Der Moorkönig kommt einmal, in der letzten Welle, und kostet beim Durchbruch alle Leben")
    func bossInLastWave() throws {
        #expect(sim.config.mission.id == "mission-07")
        let king = try #require(sim.config.enemies[.moorKing])
        #expect(king.boss != nil)
        #expect(king.leakDamage >= sim.config.mission.fortressLives)
        #expect((king.slowScale ?? 1) < 1, "Verlangsamung wirkt nur teilweise (K7)")
        let counts = sim.config.waves.map { $0.groups.filter { $0.enemy == .moorKing }.reduce(0) { $0 + $1.count } }
        #expect(counts.last == 1)
        #expect(counts.dropLast().allSatisfy { $0 == 0 })
        #expect(sim.config.specializations(for: .watch).count == 2, "die Wahl aus M6 bleibt")
    }

    @Test("Der Weg ist der Vorschlag des Grafik-Threads")
    func pathMatchesProposal() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("art/karten/wegvorschlaege/mission-07.json")
        struct Proposal: Decodable { var map: MapConfig }
        let proposal = try JSONDecoder().decode(Proposal.self, from: Data(contentsOf: url))
        // Der Weg bleibt der Vorschlag; Bauinseln kamen mit Review 2 dazu (R2-2, D-210).
        var expected = proposal.map
        expected.zones = sim.config.map.zones
        expected.fords = sim.config.map.fords   // Furten kamen mit A-7 dazu (D-237)
        #expect(sim.config.map == expected)
    }

    /// D-249 (Karte S43): Der zweite Eingang im Norden bleibt bis Welle 7 still,
    /// dann kommen Vorboten, im Finale der Moorkönig selbst von dort.
    @Test("Vorboten ab Welle 7, der Moorkönig kommt im Finale von Norden (D-249)")
    func heraldsBeforeKing() throws {
        #expect(sim.map.routes.count == 2)
        let north = sim.config.waves.map { $0.groups.filter { ($0.path ?? 0) == 1 }.map(\.enemy) }
        let quiet = north.prefix(6).allSatisfy { $0.isEmpty }
        let heralds = north[6]
        let kingEarly = north.dropLast().contains { $0.contains(.moorKing) }
        #expect(quiet, "bis Welle 6 nur der Hauptweg")
        #expect(!heralds.isEmpty, "Vorboten ab Welle 7")
        #expect(!kingEarly, "der König kommt erst im Finale")
        let finale = try #require(sim.config.waves.last)
        #expect(finale.groups.filter { $0.enemy == .moorKing }.allSatisfy { $0.path == 1 })
    }

    /// D-177: M7 setzt nur eine der Gabeln M6a/M6b voraus. Darum zeigt eine
    /// frühe Welle beide neuen Gegner einzeln, bevor sie gemischt kommen.
    @Test("Moorhexe und Pilzbalg erscheinen früh einzeln und später gemischt (D-177)")
    func newEnemiesIntroducedEarly() throws {
        let config = try BalanceConfig.bundledMission(named: "mission-07")
        func count(_ kind: EnemyKind, _ wave: Int) -> Int {
            config.waves[wave].groups.filter { $0.enemy == kind }.reduce(0) { $0 + $1.count }
        }
        for kind: EnemyKind in [.witch, .puffball] {
            let first = try #require(config.waves.indices.first { count(kind, $0) > 0 }, "\(kind)")
            #expect(first <= 2, "\(kind) zuerst in Welle \(first + 1)")
            #expect(count(kind, first) <= 2, "\(kind) wird vorgestellt, nicht gestapelt")
            #expect(config.waves.indices.filter { count(kind, $0) > 0 }.count >= 3, "\(kind) kommt wieder")
        }
    }

    @Test("Beim ersten Spielen gewinnen Bauweisen mit beiden Seiten, jede Monokultur verliert")
    func outcomes() throws {
        for (race, sim) in try firstPlays() {
            for name in ["Mix nach Kontern", "Mix nach Kontern mit Funkensäule"] {
                #expect(sim.play(try order(name), castsAbility: true).state.outcome == .won, "\(race) \(name)")
            }
            for name in ["Nur Wachtürme", "Salven", "Falkenhorste", "Nur Blitz", "Nur Blitz, Gewitterkronen", "Nur Blitz, Funkensäulen"] {
                #expect(sim.play(try order(name), castsAbility: true).state.outcome == .lost, "\(race) \(name)")
            }
        }
    }

    /// Kern des Bosses (S17): Wer nur Gruppen- oder nur Einzelschaden baut, kommt
    /// nicht durch. Seit T-2 (D-441) fällt reiner Gruppenschaden schon an den
    /// Panzerbestien, vor dem Boss; reiner Einzelschaden bleibt weit hinter der
    /// Mischung und gewinnt höchstens knapp (Elfen, offen für den Spieltest).
    @Test("Reiner Gruppenschaden verliert, reiner Einzelschaden bleibt weit hinter der Mischung, die durch den Schild gewinnt")
    func bossNeedsBothKinds() throws {
        for (race, sim) in try firstPlays() {
            #expect(try bossRun("Nur Gruppenschaden", on: sim).outcome == .lost, "\(race)")
            let single = sim.reserve(try order("Nur Einzelschaden"), castsAbility: true)
            let mixed = sim.reserve(try order("Mix nach Kontern"), castsAbility: true)
            #expect(single + 0.1 < mixed, "\(race): Einzelschaden \(single), Mischung \(mixed)")
            let mix = try bossRun("Mix nach Kontern", on: sim)
            #expect(mix.outcome == .won, "\(race)")
            #expect(mix.shield, "\(race): der Sieg führt durch den Schild")
        }
    }

    @Test("Keine Kombination liegt mehr als 0,3 vor der besten Mischung")
    func noDominantCombo() throws {
        let best = try ["Mix mit freier Wahl", "Mix mit Ruinen-Spezialisierungen", "Mix nach Kontern", "Mix nach Kontern, Blitz vorn"].map { sim.reserve(try order($0)) }.max() ?? 0
        for name in ["Gewitterkronen mit Fäulnis", "Fäulnis mit Falkenhorsten", "Salven mit Moorherz"] {
            let combo = sim.reserve(try order(name))
            #expect(combo <= best + 0.3, "\(name): \(combo) gegen \(best)")
        }
    }

    @Test("Gleicher Seed, gleiche Befehle, gleicher Endzustand")
    func deterministic() throws {
        let mix = try order("Mix mit freier Wahl")
        #expect(sim.play(mix, seed: 7).state == sim.play(mix, seed: 7).state)
    }

    @Test("Jedes Volk hilft und hebt die Reserve um höchstens 0,3")
    func racesBounded() throws {
        let mix = try order(try #require(sim.config.demoStrategy))
        var plain = sim.config
        plain.ability = nil
        let without = Simulation(config: plain).reserve(mix)
        let table = try RaceTable.bundled()
        for race in Race.allCases {
            let with = Simulation(config: sim.config.applying(try #require(table[race]))).reserve(mix, castsAbility: true)
            #expect(with >= without - reserveNoise, "\(race) hilft")
            #expect(with <= without + 0.3, "\(race): \(with) gegen \(without)")
        }
    }
}
