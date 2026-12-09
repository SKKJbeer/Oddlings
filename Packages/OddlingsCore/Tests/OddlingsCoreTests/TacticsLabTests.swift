import Foundation
import Testing
@testable import OddlingsCore
@testable import OddlingsLab

/// T-5 „Schwer und taktisch“: das Labor spielt wie die App und misst, ob
/// überlegtes Bauen gewinnt (D-456 bis D-462).
@Suite("Labor: Taktik statt Masse (T-5)")
struct TacticsLabTests {
    let lab = LabConfig.standard

    private func play(_ node: String, _ race: Race = .dwarves) throws -> FirstPlay {
        try #require(try FirstPlay.all(races: [race]).first { $0.node == node })
    }

    private func record(_ node: String, _ bot: LabRecord.Bot, _ variant: String, won: Bool,
                        reserve: Double? = nil, early: Double? = nil) -> LabRecord {
        LabRecord(node: node, race: .dwarves, bot: bot, variant: variant, won: won, livesLeft: 0, leaks: 0, ticks: 0,
                  goldLeft: 0, reserve: reserve, earlyReserve: early, built: [:], violations: [])
    }

    private var noKnown: LabConfig {
        var config = lab
        config.known = []
        return config
    }

    private func level(_ id: String, _ records: [LabRecord], _ play: FirstPlay) -> LabFinding.Level? {
        Lab.evaluate(records, plays: [play], lab: noKnown).first { $0.id == id }?.level
    }

    @Test("App und Labor bauen dieselbe Kampfkonfiguration (D-456)")
    func labPlaysWhatTheAppPlays() throws {
        let m2 = try play("m2")
        let hero = try #require(m2.heroChoices(.first).first)
        #expect(hero.id == .brokk, "Startheld der Zwerge")
        let app = BattleSetup.config(mission: m2.mission, race: try RaceTable.bundled()[.dwarves], hero: hero, progress: [])
        #expect(app == m2.firstConfig)
        #expect(m2.firstConfig.ability == hero.ability, "Meisterschaft I ändert nichts")
        let bare = BattleSetup.config(mission: m2.mission, race: m2.raceConfig, hero: nil, progress: [])
        #expect(bare?.ability == m2.raceConfig.ability, "ohne Held gilt die Volksfähigkeit")
    }

    @Test("Der erfahrene Spieler hat alle Fertigkeiten auf V und mehr Helden, je weiter die Kampagne ist")
    func veteranIsMastered() throws {
        let m1 = try play("m1")
        let m7 = try play("m7")
        #expect(m1.heroChoices(.veteran).map(\.id) == [.brokk])
        #expect(m7.heroChoices(.veteran).count > 1, "bis Mission 7 sind weitere Zwergenhelden frei")
        let hero = try #require(m1.heroChoices(.veteran).first)
        let first = try #require(m1.battleConfig(.first, hero: hero).ability)
        let veteran = try #require(m1.battleConfig(.veteran, hero: hero).ability)
        #expect(veteran.cooldown < first.cooldown)
        #expect((veteran.duration ?? 0) > (first.duration ?? 0))
        #expect(hero.mastered.levels.values.allSatisfy { $0 == 5 })
    }

    @Test("Masse baut jeden Kampfturm reihum, billigster zuerst, ohne Aufwerten (D-457)")
    func massOrderIsEvenAndCheap() throws {
        let config = try play("m3").firstConfig
        let order = Lab.massOrder(config, steps: 9)
        let kinds = TowerKind.combat.filter { config.cost(of: $0) != nil }
        #expect(order.count == 9)
        #expect(order.allSatisfy { if case .build = $0 { true } else { false } })
        #expect(Set(order.map(\.kind)) == Set(kinds))
        let first = order.prefix(kinds.count).map { config.cost(of: $0.kind) ?? 0 }
        #expect(first == first.sorted())
    }

    @Test("Masse, die gewinnt, ist rot ab M4; M1 bis M3 und N1 lehren das Kombinieren (D-457, D-464)")
    func massWinningIsRed() throws {
        let won = [record("m4", .mass, "von allem", won: true, reserve: 1.6)]
        #expect(level("masse-bot|m4|dwarves", won, try play("m4")) == .failure)
        let lost = [record("m4", .mass, "von allem", won: false, reserve: 0.9)]
        #expect(level("masse-bot|m4|dwarves", lost, try play("m4")) == .ok)
        for node in ["m1", "m2", "m3", "n1"] {
            let trio = [record(node, .mass, "von allem", won: true, reserve: 1.6)]
            #expect(level("masse-bot|\(node)|dwarves", trio, try play(node)) == nil, "\(node): drei Türme, Mischung ist die Lektion")
        }
    }

    @Test("Denkprämie: der beste Mix muss deutlich vor der Masse liegen (D-458)")
    func thinkingPremiumWarns() throws {
        let m4 = try play("m4")
        let premium = try #require(lab.targets.tactics.thinkingPremium["m4"])
        func level(mass: Double) -> LabFinding.Level? {
            self.level("denken|m4|dwarves", [record("m4", .greedy, "Mix", won: true, reserve: 1.4),
                                             record("m4", .mass, "von allem", won: false, reserve: mass)], m4)
        }
        #expect(level(mass: 1.4 - premium + 0.05) == .warning)
        #expect(level(mass: 1.4 - premium - 0.05) == .ok)
    }

    @Test("Frühreserve: zu leichte erste Wellen warnen (D-461)")
    func earlyReserveWarns() throws {
        let m2 = try play("m2")
        let cap = try #require(lab.targets.tactics.earlyReserveMax["m2"])
        func level(_ early: Double) -> LabFinding.Level? {
            self.level("frueh|m2|dwarves", [record("m2", .greedy, "Mix", won: true, reserve: 1.3, early: early)], m2)
        }
        #expect(level(cap + 0.1) == .warning)
        #expect(level(cap - 0.1) == .ok)
    }

    @Test("Menschenbot im Band, erfahrener Spieler mit Decke, Zufall mit Decke (D-459, D-460)")
    func ratesHaveCeilings() throws {
        let m2 = try play("m2")
        let target = try #require(lab.targets.humanWinRate["m2"])
        func runs(_ bot: LabRecord.Bot, won: Int, of count: Int) -> [LabRecord] {
            (0..<count).map { record("m2", bot, String($0), won: $0 < won) }
        }
        let tooEasy = runs(.human, won: 6, of: 6)
        #expect(level("mensch|m2", tooEasy, m2) == .warning, "zu leicht warnt seit T-5 auch")
        let fair = runs(.human, won: Int((target * 10).rounded()), of: 10)
        #expect(level("mensch|m2", fair, m2) == .ok)
        #expect(level("erfahren|m2", fair + runs(.veteran, won: 10, of: 10), m2) == .warning)
        #expect(level("erfahren|m2", fair + runs(.veteran, won: 7, of: 10), m2) == .ok)
        #expect(level("zufall-sieg|m2", runs(.random, won: 5, of: 6), m2) == .warning)
        #expect(level("zufall-sieg|m2", runs(.random, won: 1, of: 6), m2) == .ok)
    }

    @Test("Ein Lauf bis zur Welle hört auf, bevor sie beginnt; die Frühreserve misst nur den Anfang (D-461)")
    func earlyRunStopsAtWave() throws {
        let config = try BalanceConfig.missionOne()
        let name = try #require(config.demoStrategy)
        let order = try #require(config.simStrategies?[name])
        let sim = Simulation(config: config)
        let run = sim.play(order, castsAbility: true, untilWave: 2, lab: lab)
        #expect(run.state.waveIndex == 2 && !run.state.isOver)
        let early = sim.earlyReserve(order, waves: 2, castsAbility: true, lab: lab)
        #expect(early > 0, "Mission 1 fängt ohne Durchbruch an")
        let later = sim.earlyReserve(order, waves: config.waves.count, castsAbility: true, lab: lab)
        #expect(early >= later - 1e-9, "mehr Wellen ohne Durchbruch halten nie mehr aus als weniger")
    }

    @Test("Tempo: Leerlauf, lange Pausen und später erster Treffer warnen (0.84.2, D-465)")
    func tempoWarns() throws {
        let m2 = try play("m2")
        let tempo = try #require(lab.targets.tactics.tempo)
        func human(idle: Double = 0, longest: Int = 0, first: Int? = 300) -> LabRecord {
            var run = record("m2", .human, "0", won: true)
            run.idleShare = idle
            run.longestIdle = longest
            run.firstHitTick = first
            return run
        }
        #expect(level("leerlauf|m2", [human(idle: tempo.idleShareMax + 0.05)], m2) == .warning)
        #expect(level("leerlauf|m2", [human(idle: tempo.idleShareMax - 0.05)], m2) == .ok)
        #expect(level("pause|m2", [human(longest: tempo.longestIdleTicks + 1)], m2) == .warning)
        #expect(level("pause|m2", [human(longest: tempo.longestIdleTicks)], m2) == .ok)
        #expect(level("erster-treffer|m2", [human(first: tempo.firstHitTicks + 30)], m2) == .warning)
        #expect(level("erster-treffer|m2", [human(first: tempo.firstHitTicks - 30)], m2) == .ok)
    }

    @Test("Tempo wird im Lauf gezählt: erster Treffer nach dem Vorlauf, Pausen zwischen den Wellen (0.84.2)")
    func tempoIsCounted() throws {
        let config = try BalanceConfig.missionOne()
        let name = try #require(config.demoStrategy)
        let order = try #require(config.simStrategies?[name])
        let run = Simulation(config: config).play(order, castsAbility: true, lab: lab)
        let rate = config.simulation.ticksPerSecond
        let hit = try #require(run.firstHitTick)
        #expect(hit >= Int(config.mission.firstWaveDelay * Double(rate)), "vor der ersten Welle trifft kein Turm")
        #expect(run.activeTicks > 0 && run.idleTicks < run.activeTicks)
        #expect(run.longestIdle > 0, "zwischen zwei Wellen ist das Feld kurz leer")
        #expect(run.longestIdle <= run.idleTicks)
    }

    @Test("Gedränge über der Grenze aus S50 ist rot, nicht nur Warnung (0.84.2, D-465)")
    func crowdIsRed() throws {
        let m2 = try play("m2")
        let limit = try #require(lab.targets.crowdLimit?["m2"])
        #expect(lab.targets.tactics.crowdIsRed)
        func level(_ alive: Int) -> LabFinding.Level? {
            var best = record("m2", .greedy, "Mix", won: true, reserve: 1.3)
            best.maxAlive = alive
            return self.level("masse|m2|dwarves", [best], m2)
        }
        #expect(level(limit + 1) == .failure)
        #expect(level(limit) == .ok)
    }

    @Test("Region 1 wird nicht über mehr Gegner schwerer: Mission 2 beginnt wieder mit 4, 6 und 5 (Steffen 09.12.2026)")
    func missionTwoStartsSmall() throws {
        let m2 = try play("m2").mission
        let counts = m2.waves.prefix(3).map { $0.groups.reduce(0) { $0 + $1.count } }
        #expect(counts == [4, 6, 5])
    }

    @Test("Zähigkeit eines Gegners: Lebenspunkte gegen den Grundwert seiner Art (D-466)")
    func toughnessIsHpOverBase() throws {
        let config = try BalanceConfig.missionOne()
        let base = try #require(config.enemies[.raider]?.hp)
        #expect(config.toughness(of: Enemy(id: 1, kind: .raider, hp: base, maxHP: base, distance: 0)) == 1)
        #expect(config.toughness(of: Enemy(id: 2, kind: .raider, hp: 1, maxHP: base * 2.5, distance: 0)) == 2.5,
                "zählt die vollen Lebenspunkte, nicht die übrigen")
    }
}
