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

    @Test("Masse, die gewinnt, ist rot ab M2, in M1 nicht geprüft (D-457)")
    func massWinningIsRed() throws {
        let won = [record("m2", .mass, "von allem", won: true, reserve: 1.6)]
        #expect(level("masse-bot|m2|dwarves", won, try play("m2")) == .failure)
        let lost = [record("m2", .mass, "von allem", won: false, reserve: 0.9)]
        #expect(level("masse-bot|m2|dwarves", lost, try play("m2")) == .ok)
        let tutorial = [record("m1", .mass, "von allem", won: true, reserve: 1.6)]
        #expect(level("masse-bot|m1|dwarves", tutorial, try play("m1")) == nil)
    }

    @Test("Denkprämie: der beste Mix muss deutlich vor der Masse liegen (D-458)")
    func thinkingPremiumWarns() throws {
        let m2 = try play("m2")
        let premium = try #require(lab.targets.tactics.thinkingPremium["m2"])
        func level(mass: Double) -> LabFinding.Level? {
            self.level("denken|m2|dwarves", [record("m2", .greedy, "Mix", won: true, reserve: 1.4),
                                             record("m2", .mass, "von allem", won: false, reserve: mass)], m2)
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
}
