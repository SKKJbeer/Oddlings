import Foundation
import OddlingsCore

extension LabConfig {
    /// Die Datei aus dem Paket. Ist sie kaputt, gibt es kein Labor: Ein Lauf mit
    /// erfundenen Ersatzwerten sähe gültig aus und wäre es nicht.
    public static let standard: LabConfig = {
        do { return try bundled() } catch { fatalError("labor.json: \(error)") }
    }()
}

/// Bauweisen aus `simStrategies` der Missionsdatei. Die Simulation kennt das
/// Feld nicht: Es ist Prüfwerkzeug, keine Spielregel.
public enum Strategies {
    /// Nach Namen sortiert, weil ein Dictionary keine Reihenfolge hat.
    public static func missionOne() throws -> [(name: String, order: [StrategyStep])] {
        try of(BalanceConfig.missionOne())
    }

    public static func of(_ config: BalanceConfig) -> [(name: String, order: [StrategyStep])] {
        let strategies = config.simStrategies ?? [:]
        return strategies.keys.sorted().map { ($0, strategies[$0]!) }
    }
}

/// Eine zu Ende gespielte Mission mit dem, was das Labor misst.
public struct BotRun: Sendable {
    public var state: GameState
    public var leaks = 0
    /// Durchbrüche je Welle, ab Welle 1 gezählt.
    public var leaksPerWave: [Int] = []
    /// Befehle je Tick, für den Replay-Test.
    public var log: [(tick: Int, commands: [Command])] = []
    /// Verletzte Invarianten, je eine Zeile; leer, wenn alles hielt.
    public var violations: [String] = []
    /// Je Turmart, wie oft sie gebaut wurde.
    public var built: [TowerKind: Int] = [:]
    /// Verlorene Leben je Welle, ab Welle 1 gezählt (A-6, Spitze).
    public var livesLostPerWave: [Int] = []
    /// Höchstens so viele Gegner lebten gleichzeitig (Konzept T, `crowd`, D-444).
    public var maxAlive = 0
    /// Schaden je Turm-ID, auch von später verkauften Türmen (Konzept T, `damageShare`).
    public var damageByTower: [Int: (kind: TowerKind, dealt: Double)] = [:]
    /// Tempo (T-5, 0.84.2): Ticks ohne lebenden Gegner nach dem ersten Auftritt,
    /// die längste solche Strecke und der erste Treffer eines Turms.
    public var idleTicks = 0
    public var longestIdle = 0
    public var activeTicks = 0
    public var firstHitTick: Int?

    /// Anteil am gesamten Turmschaden je Turmart; leer, wenn kein Turm traf.
    public var damageShare: [TowerKind: Double] {
        var sum: [TowerKind: Double] = [:]
        for kind in TowerKind.allCases { sum[kind] = 0 }
        for id in damageByTower.keys.sorted() { if let entry = damageByTower[id] { sum[entry.kind, default: 0] += entry.dealt } }
        let total = sum.values.reduce(0, +)
        guard total > 0 else { return [:] }
        return sum.filter { $0.value > 0 }.mapValues { $0 / total }
    }

    /// Gold in den Türmen, die am Ende stehen, je Bauinsel (A-6, D-234). Leer bei
    /// Missionen ohne Inseln; Türme außerhalb einer Insel gibt es dann nicht.
    public func zoneGold(on map: MissionMap) -> [String: Int] {
        var gold: [String: Int] = [:]
        for tower in state.towers {
            guard let zone = map.zone(of: tower.cell) else { continue }
            gold[zone.id, default: 0] += tower.spent
        }
        return gold
    }

    /// Je Weg, ob am Ende ein Turm ihn in Reichweite hat (A-9). Ein Weg, den in keinem
    /// Sieg ein Turm sieht, verlangt keine Verteidigung und ist damit kein Weg.
    public func routeCover(with sim: Simulation) -> [Bool] {
        sim.map.routes.enumerated().map { index, route in
            state.towers.contains { tower in
                guard tower.kind != .bank, let stats = sim.stats(of: tower) else { return false }
                // Eine Fluglinie sieht nur ein Turm, der Flieger trifft (D-362).
                if sim.map.isAirRoute(index), stats.hitsAir != true { return false }
                // Auf der Klippe reicht der Turm in der Luft weiter (D-384).
                let air = sim.map.isAirRoute(index) ? sim.airRange(of: tower) : nil
                return route.coverage(around: tower.cell.center, radius: air ?? stats.range) > 0
            }
        }
    }
}

extension Simulation {
    /// Spielt eine Mission mit dem gierigen Bot zu Ende. Gedeckelt, damit ein
    /// Fehler den Test rot macht statt ihn hängen zu lassen.
    public func play(_ order: [StrategyStep], seed: UInt64 = 1, until stopTick: Int = 200_000,
                     castsAbility: Bool = false, untilWave: Int? = nil, lab: LabConfig = .standard) -> BotRun {
        var bot = LabBot(sim: self, order: order, profile: .greedy(castsAbility: castsAbility), weights: lab.greedy)
        return play(&bot, seed: seed, until: stopTick, untilWave: untilWave)
    }

    /// Spielt mit einem beliebigen Bot und prüft nach jedem Tick die Invarianten.
    /// `untilWave`: hört auf, sobald diese Welle (ab 0 gezählt) beginnt; für die Frühreserve (T-5).
    public func play(_ bot: inout LabBot, seed: UInt64 = 1, until stopTick: Int = 200_000,
                     untilWave: Int? = nil) -> BotRun {
        var run = BotRun(state: newGame(seed: seed))
        var ended = 0
        var streak = 0
        while !run.state.isOver && run.state.tick < stopTick {
            if let untilWave, run.state.waveIndex >= untilWave { break }
            let commands = bot.commands(for: run.state)
            if !commands.isEmpty { run.log.append((run.state.tick, commands)) }
            let wave = max(0, run.state.waveIndex)
            for event in step(&run.state, commands: commands) {
                switch event {
                case .enemyLeaked(_, let damage):
                    run.leaks += 1
                    while run.leaksPerWave.count <= wave { run.leaksPerWave.append(0) }
                    run.leaksPerWave[wave] += 1
                    while run.livesLostPerWave.count <= wave { run.livesLostPerWave.append(0) }
                    run.livesLostPerWave[wave] += damage
                case .towerBuilt(let id):
                    if let kind = run.state.towers.first(where: { $0.id == id })?.kind { run.built[kind, default: 0] += 1 }
                case .missionEnded:
                    ended += 1
                default: break
                }
            }
            let alive = run.state.enemies.reduce(0) { $0 + ($1.hp > 0 ? 1 : 0) }
            run.maxAlive = max(run.maxAlive, alive)
            if run.state.waveIndex >= 0 && !run.state.isOver {
                run.activeTicks += 1
                if alive == 0 {
                    run.idleTicks += 1
                    streak += 1
                    run.longestIdle = max(run.longestIdle, streak)
                } else { streak = 0 }
            }
            for tower in run.state.towers where tower.damageDealt > 0 {
                run.damageByTower[tower.id] = (tower.kind, tower.damageDealt)
                if run.firstHitTick == nil { run.firstHitTick = run.state.tick }
            }
            run.violations += Self.invariantViolations(in: run.state)
            if !run.violations.isEmpty { break }
        }
        if run.state.isOver && ended != 1 { run.violations.append("Mission endete \(ended)-mal") }
        return run
    }

    /// Was in keinem Zustand vorkommen darf (K11, Stresstests).
    static func invariantViolations(in state: GameState) -> [String] {
        var found: [String] = []
        if state.gold < 0 { found.append("Tick \(state.tick): Gold \(state.gold)") }
        if state.fortressLives < 0 { found.append("Tick \(state.tick): Leben \(state.fortressLives)") }
        let cells = state.towers.map(\.cell)
        for (index, cell) in cells.enumerated() where cells[..<index].contains(cell) {
            found.append("Tick \(state.tick): zwei Türme auf \(cell.x),\(cell.y)")
        }
        return found
    }

    /// Größter Faktor auf das Leben aller Gegner, bei dem die Bauweise noch
    /// gewinnt. Gleiche Suche wie im Prüfskript, Grenzen aus `labor.json`.
    public func reserve(_ order: [StrategyStep], castsAbility: Bool = false, lab: LabConfig = .standard) -> Double {
        func wins(_ factor: Double) -> Bool {
            var scaled = config
            for kind in EnemyKind.allCases { scaled.enemies[kind]?.hp *= factor }
            return Simulation(config: scaled).play(order, castsAbility: castsAbility, lab: lab).state.outcome == .won
        }
        var lo = lab.reserve.low, hi = lab.reserve.high
        guard wins(lo) else { return 0 }
        for _ in 0..<lab.reserve.halvings {
            let mid = (lo + hi) / 2
            if wins(mid) { lo = mid } else { hi = mid }
        }
        return lo
    }

    /// Frühreserve (T-5, D-461): größter Faktor auf das Leben aller Gegner, bei
    /// dem die ersten `waves` Wellen ohne einen Durchbruch bleiben. Misst, ob der
    /// Anfang einer Mission fordert; die Reserve der ganzen Mission sieht das nicht.
    public func earlyReserve(_ order: [StrategyStep], waves: Int, castsAbility: Bool = false,
                             lab: LabConfig = .standard) -> Double {
        func holds(_ factor: Double) -> Bool {
            var scaled = config
            for kind in EnemyKind.allCases { scaled.enemies[kind]?.hp *= factor }
            let run = Simulation(config: scaled).play(order, castsAbility: castsAbility, untilWave: waves, lab: lab)
            return run.state.outcome != .lost && run.leaksPerWave.prefix(waves).reduce(0, +) == 0
        }
        var lo = lab.reserve.low, hi = lab.reserve.high
        guard holds(lo) else { return 0 }
        guard !holds(hi) else { return hi }
        for _ in 0..<lab.reserve.halvings {
            let mid = (lo + hi) / 2
            if holds(mid) { lo = mid } else { hi = mid }
        }
        return lo
    }
}
