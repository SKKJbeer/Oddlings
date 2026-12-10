import Foundation
import Testing
@testable import OddlingsCore
import OddlingsLab

/// Veteran-Stufe im Gleichgewicht (A-10, D-260): Gespielt wird sie frühestens
/// nach dem Sieg. Seit 0.84.2 (D-467) wie in der App mit Volk und Startheld
/// (`BattleSetup`), nicht mehr mit Rang und Ausrüstung. Für das schwächere Volk hält die beste Mischung knapp
/// (Reserve im Band), keine Monokultur gewinnt.
@Suite("Veteran-Stufe im Gleichgewicht")
struct VeteranBalanceTests {
    /// Band der besten Reserve für das schwächere Volk; Testwerte (Regel 7, Ausnahme Tests).
    static let band = 1.0...1.2
    /// Abstand zwischen den Völkern. In Mission 1 trägt das Mondmal der Elfen ab
    /// Rang II weit (D-262); die Völker abzugleichen ist nicht Teil von A-10.
    static let raceSpread = 0.45

    static let nodes = ["m1", "m2", "m3", "m4", "m5a", "m6a", "m5b", "m6b", "m7"]

    /// Wie weit die beste Mischung trägt, und ob eine Monokultur gewinnt.
    private func measure(_ play: FirstPlay) throws -> (best: Double, monocultureWins: [TowerKind]) {
        var veteran = play
        veteran.progress = play.progress.recording(stars: StarRating.maximum, for: play.node)
        veteran.mission = try #require(play.mission.veteranStage(), "\(play.node)")
        let sim = Simulation(config: veteran.greedyConfig)
        let best = Strategies.of(play.mission).map { sim.reserve($0.order, castsAbility: true) }.max() ?? 0
        let winners = [TowerKind.lightning, .spore].filter { kind in
            guard veteran.mission.towers[kind] != nil else { return false }
            let order = Array(repeating: StrategyStep.build(kind), count: LabConfig.standard.monocultureSteps)
            return sim.play(order, castsAbility: true).state.outcome == .won
        }
        return (best, winners)
    }

    @Test("Jede Veteran-Stufe: beste Mischung hält knapp, keine Monokultur gewinnt", arguments: nodes)
    func balanced(node: String) throws {
        let plays = try FirstPlay.all(races: Race.allCases).filter { $0.node == node }
        #expect(plays.count == Race.allCases.count)
        var bests: [Double] = []
        for play in plays {
            let result = try measure(play)
            bests.append(result.best)
            #expect(result.monocultureWins.isEmpty, "\(node) \(play.race): \(result.monocultureWins) gewinnt allein")
        }
        let weakest = bests.min() ?? 0, strongest = bests.max() ?? 0
        #expect(Self.band.contains(weakest), "\(node): schwächeres Volk \(weakest)")
        #expect(strongest - weakest <= Self.raceSpread, "\(node): Völker \(bests)")
    }
}
