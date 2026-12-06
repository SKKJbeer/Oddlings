import Foundation
import Testing
@testable import OddlingsCore
import OddlingsLab

/// Nebenmissionen N1 „Zwei Türme“ und N2 „Leere Kasse“ (P3-5, D-320 bis D-325).
/// Die Sonderregel ist Daten; die Tests halten fest, dass die Daten sie tragen
/// und dass trotzdem eine Mischung gewinnt (Säule 1).
@Suite("Nebenmissionen")
struct SideMissionTests {
    static func mission(_ name: String) throws -> BalanceConfig { try BalanceConfig.bundledMission(named: name) }

    @Test("N1 bietet nur Wachturm und Sporenturm an, ein Blitzturm wird abgewiesen")
    func twoTowers() throws {
        let config = try Self.mission("mission-n1")
        #expect(config.mission.specialRule == .twoTowers)
        #expect(config.buildable == [.watch, .spore])
        let sim = Simulation(config: config)
        var state = sim.newGame(seed: 1)
        let cell = try #require(MissionMap(config: config.map).buildableCells.first)
        let command = Command.build(.lightning, cell)
        #expect(sim.step(&state, commands: [command]) == [.commandRejected(command, reason: .unknownTower)])
    }

    @Test("N2 zahlt für keinen Gegner Gold, hat aber Bank und Aufwerten")
    func emptyPurse() throws {
        let config = try Self.mission("mission-n2")
        #expect(config.mission.specialRule == .emptyPurse)
        #expect(config.bank != nil)
        #expect(config.mission.earlyCallBonus == nil, "kein Gold fürs frühe Rufen")
        for kind in TowerKind.combat { #expect(config.upgrades?[kind] != nil, "\(kind)") }
        let sim = Simulation(config: config)
        var state = sim.newGame(seed: 3)
        var kills = 0
        let strategy = try #require(Strategies.of(config).first { $0.name == "Mix mit Bank" })
        var bot = LabBot(sim: sim, order: strategy.order, profile: .greedy(castsAbility: false), weights: LabConfig.standard.greedy)
        while state.outcome == nil, state.tick < 200_000 {
            let events = sim.step(&state, commands: bot.commands(for: state))
            for case .enemyKilled(_, let reward) in events {
                kills += 1
                #expect(reward == 0)
            }
        }
        #expect(kills > 0)
    }

    /// Wer die Nebenmission zum frühesten Zeitpunkt spielt, gewinnt mit einer
    /// Mischung; N2 nur mit Bank, das ist die Frage der Mission.
    @Test("Beim ersten Spielen gewinnt eine Mischung, N2 nur mit Bank", arguments: Race.allCases)
    func mixWinsOnFirstPlay(race: Race) throws {
        let plays = try FirstPlay.all(races: [race]).filter { $0.node.hasPrefix("n") }
        #expect(plays.map(\.node) == ["n1", "n2"])
        for play in plays {
            let sim = Simulation(config: play.greedyConfig)
            let mixes = Strategies.of(sim.config).filter { $0.name.hasPrefix("Mix") }
            let best = mixes.map { sim.reserve($0.order, castsAbility: true) }.max() ?? 0
            #expect(best > 1.1, "\(play.node) \(race): beste Mischung \(best)")
        }
        let n2 = try #require(plays.last).greedyConfig
        let withoutBank = try #require(Strategies.of(n2).first { $0.name == "Mix ohne Bank" })
        #expect(Simulation(config: n2).play(withoutBank.order, castsAbility: true).state.outcome == .lost)
    }

    /// D-325: N1 nach M1 und M2, N2 nach M1 bis M5a, jeweils mit drei Sternen.
    @Test("Das Labor spielt Nebenmissionen mit dem kleinsten Fortschritt, der sie öffnet")
    func earliestProgress() throws {
        let plays = try FirstPlay.all(races: [.dwarves])
        let n1 = try #require(plays.first { $0.node == "n1" })
        let n2 = try #require(plays.first { $0.node == "n2" })
        #expect(n1.progress.totalStars == 6)
        #expect(n2.progress.totalStars == 15)
        #expect(n2.progress.stars(for: "m5a") == 3 && n2.progress.stars(for: "m5b") == 0)
    }

    @Test("Gleicher Seed, gleicher Ausgang", arguments: ["mission-n1", "mission-n2"])
    func deterministic(name: String) throws {
        let sim = Simulation(config: try Self.mission(name))
        let order = try #require(Strategies.of(sim.config).first).order
        let a = sim.play(order, seed: 7), b = sim.play(order, seed: 7)
        #expect(a.state == b.state)
    }
}
