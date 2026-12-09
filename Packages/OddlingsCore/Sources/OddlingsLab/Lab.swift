import Foundation
import OddlingsCore

/// Eine Mission der Kampagne, wie ein Spieler sie zum ersten Mal spielt (D-071):
/// mit Rang, Talenten und Ausrüstung aus drei Sternen in allen Missionen davor.
public struct FirstPlay: Sendable {
    public var node: String
    public var mission: BalanceConfig
    public var race: Race
    public var raceConfig: RaceConfig
    public var unlockedRows: Int
    public var progress: CampaignProgress
    public var equipment: EquipmentTable
    /// Heldenliste für die Kampfkonfiguration wie in der App (T-5, D-456).
    public var heroes: HeroTable

    /// Alle Knoten der Welt mit Missionsdatei, Region für Region in Kartenreihenfolge
    /// (D-371): Vor der ersten Mission von Region 2 sind alle Hauptmissionen von
    /// Region 1 mit drei Sternen gewonnen.
    /// Eine Nebenmission spielt das Labor zum frühesten Zeitpunkt: mit den
    /// Hauptmissionen in Kartenreihenfolge, bis ihre Sternzahl erreicht ist (D-325).
    public static func all(races: [Race]) throws -> [FirstPlay] {
        let campaigns = try CampaignConfig.world()
        let table = try RaceTable.bundled()
        let equipment = try EquipmentTable.bundled(campaigns: campaigns)
        let heroes = try HeroTable.bundled(campaigns: campaigns)
        var result: [FirstPlay] = []
        var progress = CampaignProgress()
        for campaign in campaigns {
            let before = progress
            for node in campaign.nodes {
                guard let file = node.mission else { continue }
                let mission = try BalanceConfig.bundledMission(named: file)
                let played = node.kind == .side ? earliest(for: node, in: campaign, after: before) : progress
                for race in races {
                    guard let raceConfig = table.races[race] else { throw LabError.config("Volk \(race.rawValue) fehlt") }
                    let rank = table.rank(stars: played.totalStars)
                    result.append(FirstPlay(node: node.id, mission: mission, race: race, raceConfig: raceConfig,
                                            unlockedRows: min(AvatarRank.unlockedRows(rank: rank), raceConfig.talents?.count ?? 0),
                                            progress: played, equipment: equipment, heroes: heroes))
                }
                if node.kind != .side { progress = progress.recording(stars: StarRating.maximum, for: node.id) }
            }
        }
        return result
    }

    /// Dieselbe Mission ohne jeden Fortschritt: kein Rang, keine Talente, keine
    /// Ausrüstung. Für die erste Mission einer Region gilt damit eine Untergrenze (D-371).
    public var withoutProgress: FirstPlay {
        var bare = self
        bare.progress = CampaignProgress()
        bare.unlockedRows = 0
        return bare
    }

    /// Kleinster Fortschritt aus Hauptmissionen mit drei Sternen, der die Nebenmission öffnet.
    static func earliest(for node: CampaignNode, in campaign: CampaignConfig,
                         after before: CampaignProgress = CampaignProgress()) -> CampaignProgress {
        var progress = before
        for main in campaign.nodes where main.kind != .side && main.mission != nil {
            if progress.unlockStars >= node.stars ?? 0 { break }
            progress = progress.recording(stars: StarRating.maximum, for: main.id)
        }
        return progress
    }

    /// Ohne Generator: Seite A in jeder freien Reihe und das erste erhaltene Stück
    /// je Platz. Mit Generator wählt er wie ein Spieler, der sich nicht festlegt.
    public func config(choosing rng: inout SplitMix64?) -> BalanceConfig {
        let sides = (0..<unlockedRows).map { _ -> TalentSide in
            guard rng != nil else { return .a }
            return rng!.next() % 2 == 0 ? .a : .b
        }
        let pieces = EquipmentSlot.allCases.compactMap { slot -> EquipmentPiece? in
            let owned = equipment.pieces(in: slot).filter { equipment.owns($0.id, progress: progress) }
            guard !owned.isEmpty else { return nil }
            guard rng != nil else { return owned[0] }
            return owned[Int(rng!.next() % UInt64(owned.count))]
        }
        return mission.applying(raceConfig, talents: sides, equipment: pieces)
    }

    /// Die Konfiguration, mit der die Kerntests spielen: seit 0.84.2 dieselbe wie
    /// in der App beim ersten Spielen (Startheld, Meisterschaft I), nicht mehr
    /// Talente und Ausrüstung, die im Kampf nicht wirken (D-456, D-467).
    public var greedyConfig: BalanceConfig { firstConfig }

    /// Wer im Labor spielt (T-5, D-456). Beide Profile rechnen wie die App
    /// (`BattleSetup`): Volksbonus und Heldenfähigkeit, keine Talente, keine Ausrüstung.
    public enum Profile: Sendable {
        /// Startheld des Volks, Meisterschaft I: ein neuer Spieler.
        case first
        /// Ein freigeschalteter Held des Volks mit allen Fertigkeiten auf V.
        case veteran
    }

    /// Helden des Profils; der erfahrene Spieler nimmt reihum jeden, den er schon hat.
    public func heroChoices(_ profile: Profile) -> [HeroDefinition] {
        let starters = heroes.unlocked(race: race, stars: 0)
        switch profile {
        case .first: return Array(starters.prefix(1))
        case .veteran: return heroes.unlocked(race: race, stars: progress.totalStars)
        }
    }

    /// Die Kampfkonfiguration wie in der App für einen Helden des Profils.
    public func battleConfig(_ profile: Profile, hero: HeroDefinition?) -> BalanceConfig {
        let progress = profile == .veteran ? hero.map { [$0.mastered] } ?? [] : []
        return BattleSetup.config(mission: mission, race: raceConfig, hero: hero, progress: progress) ?? mission
    }

    /// Erstspieler wie in der App.
    public var firstConfig: BalanceConfig { battleConfig(.first, hero: heroChoices(.first).first) }
}

/// Ein Lauf des Labors als Zeile im Bericht.
public struct LabRecord: Equatable, Sendable {
    public enum Bot: String, Sendable { case greedy = "gierig", monoculture = "monokultur", human = "mensch", random = "zufall", mass = "masse", veteran = "erfahren" }

    public var node: String
    public var race: Race
    public var bot: Bot
    /// Bauweise beim gierigen Bot und der Monokultur, Startwert sonst.
    public var variant: String
    public var won: Bool
    public var livesLeft: Int
    public var leaks: Int
    public var ticks: Int
    public var goldLeft: Int
    /// Nur beim gierigen Bot: Reserve der Bauweise.
    public var reserve: Double?
    /// Beim gierigen Bot und der Masse: Frühreserve der ersten Wellen (T-5, D-461).
    public var earlyReserve: Double?
    public var built: [TowerKind: Int]
    public var violations: [String]
    /// Gold je Bauinsel in den Türmen am Ende (A-6, D-234).
    public var zoneGold: [String: Int] = [:]
    /// Verlorene Leben je Welle, ab Welle 1.
    public var livesLostPerWave: [Int] = []
    /// Je Weg, ob am Ende ein Turm ihn sieht (A-9); ein Eintrag bei einem Weg.
    public var routeCover: [Bool] = []
    /// Höchstens gleichzeitig lebende Gegner (Konzept T, D-444).
    public var maxAlive = 0
    /// Anteil am Turmschaden je Turmart (Konzept T, D-444).
    public var damageShare: [TowerKind: Double] = [:]
    /// Tempo (T-5, 0.84.2): Anteil der Kampfzeit ohne Gegner, längste Strecke ohne
    /// Gegner und Tick des ersten Treffers.
    public var idleShare = 0.0
    public var longestIdle = 0
    public var firstHitTick: Int?

    /// Feste Reihenfolge, unabhängig davon, welcher Kern zuerst fertig war.
    public var sortKey: String {
        [node, race.rawValue, bot.rawValue, variant.count < 4 ? String(repeating: "0", count: 4 - variant.count) + variant : variant]
            .joined(separator: "|")
    }
}

/// Ein Zielwert und ob er hält.
public struct LabFinding: Equatable, Sendable {
    /// `known`: verletzt, aber in `labor.json` als bekannt eingetragen. Er bleibt im
    /// Bericht sichtbar, hält die CI aber nicht auf; neue Verletzungen schon.
    public enum Level: String, Sendable { case ok, warning = "Warnung", known = "bekannt", failure = "rot" }
    public var level: Level
    /// Feste Kennung des Ziels, damit ein bekannter Befund eingetragen werden kann.
    public var id: String
    public var text: String
}

public struct LabResult: Sendable {
    public var stage: String
    public var records: [LabRecord]
    public var findings: [LabFinding]
    public var failed: Bool { findings.contains { $0.level == .failure } }
}

/// Spielt eine Stufe des Labors (K11, P2-6b) über alle Kerne.
public enum Lab {
    public static func run(stage name: String, nodes: [String]? = nil, races: [Race]? = nil,
                           lab: LabConfig = .standard) async throws -> LabResult {
        guard let stage = lab.stages[name] else { throw LabError.unknownStage(name) }
        let plays = try FirstPlay.all(races: races ?? stage.races).filter { nodes?.contains($0.node) ?? true }
        let records = await withTaskGroup(of: [LabRecord].self) { group in
            for play in plays {
                for (strategy, order) in Strategies.of(play.mission) {
                    group.addTask { [greedy(play, strategy, order, lab)] }
                }
                // Seit T-5 auch die Wache (D-457).
                for kind in TowerKind.combat where play.mission.towers[kind] != nil {
                    group.addTask { [monoculture(play, kind, lab)] }
                }
                group.addTask { [mass(play, lab)] }
                for seed in 0..<stage.seeds {
                    group.addTask { [human(play, seed, lab), random(play, seed, lab), veteran(play, seed, lab)] }
                }
            }
            var all: [LabRecord] = []
            for await part in group { all += part }
            return all.sorted { $0.sortKey < $1.sortKey }
        }
        return LabResult(stage: name, records: records, findings: evaluate(records, plays: plays, lab: lab))
    }

    static func record(_ play: FirstPlay, _ bot: LabRecord.Bot, _ variant: String, _ run: BotRun,
                       reserve: Double? = nil, earlyReserve: Double? = nil) -> LabRecord {
        LabRecord(node: play.node, race: play.race, bot: bot, variant: variant, won: run.state.outcome == .won,
                  livesLeft: run.state.fortressLives, leaks: run.leaks, ticks: run.state.tick, goldLeft: run.state.gold,
                  reserve: reserve, earlyReserve: earlyReserve, built: run.built, violations: run.violations,
                  zoneGold: run.zoneGold(on: MissionMap(config: play.mission.map)), livesLostPerWave: run.livesLostPerWave,
                  routeCover: run.routeCover(with: Simulation(config: play.mission)),
                  maxAlive: run.maxAlive, damageShare: run.damageShare,
                  idleShare: run.activeTicks > 0 ? Double(run.idleTicks) / Double(run.activeTicks) : 0,
                  longestIdle: run.longestIdle, firstHitTick: run.firstHitTick)
    }

    static func greedy(_ play: FirstPlay, _ strategy: String, _ order: [StrategyStep], _ lab: LabConfig) -> LabRecord {
        let sim = Simulation(config: play.firstConfig)
        let run = sim.play(order, castsAbility: true, lab: lab)
        return record(play, .greedy, strategy, run, reserve: sim.reserve(order, castsAbility: true, lab: lab),
                      earlyReserve: sim.earlyReserve(order, waves: lab.targets.tactics.earlyWaves, castsAbility: true, lab: lab))
    }

    /// Von allem etwas (T-5, D-457): jeder Kampfturm reihum, billigster zuerst,
    /// ohne Blick auf die Gegner und ohne Aufwerten.
    static func massOrder(_ config: BalanceConfig, steps: Int) -> [StrategyStep] {
        let kinds = TowerKind.combat.filter { config.cost(of: $0) != nil }
            .sorted { (config.cost(of: $0) ?? 0, TowerKind.combat.firstIndex(of: $0) ?? 0) < (config.cost(of: $1) ?? 0, TowerKind.combat.firstIndex(of: $1) ?? 0) }
        guard !kinds.isEmpty else { return [] }
        return (0..<steps).map { .build(kinds[$0 % kinds.count]) }
    }

    static func mass(_ play: FirstPlay, _ lab: LabConfig) -> LabRecord {
        let sim = Simulation(config: play.firstConfig)
        let order = massOrder(play.firstConfig, steps: lab.monocultureSteps)
        return record(play, .mass, "von allem", sim.play(order, castsAbility: true, lab: lab),
                      reserve: sim.reserve(order, castsAbility: true, lab: lab),
                      earlyReserve: sim.earlyReserve(order, waves: lab.targets.tactics.earlyWaves, castsAbility: true, lab: lab))
    }

    static func monoculture(_ play: FirstPlay, _ kind: TowerKind, _ lab: LabConfig) -> LabRecord {
        let sim = Simulation(config: play.firstConfig)
        let order = Array(repeating: StrategyStep.build(kind), count: lab.monocultureSteps)
        return record(play, .monoculture, kind.rawValue, sim.play(order, castsAbility: true, lab: lab))
    }

    /// Der Menschenbot nimmt eine der Mischungen seiner Mission, wählt Talente
    /// und Ausrüstung selbst, zögert und streut; manchmal vergisst er die Fähigkeit.
    static func human(_ play: FirstPlay, _ seed: Int, _ lab: LabConfig) -> LabRecord {
        var rng: SplitMix64? = SplitMix64(seed: botSeed(play, "mensch", seed))
        return humanRecord(play, .human, seed, config: play.firstConfig, rng: &rng!, lab)
    }

    /// Derselbe Mensch mit einem Helden, dessen Fertigkeiten alle auf V stehen
    /// (T-5, D-460): reihum jeder freigeschaltete Held seines Volks.
    static func veteran(_ play: FirstPlay, _ seed: Int, _ lab: LabConfig) -> LabRecord {
        var rng = SplitMix64(seed: botSeed(play, "erfahren", seed))
        let heroes = play.heroChoices(.veteran)
        let hero = heroes.isEmpty ? nil : heroes[seed % heroes.count]
        return humanRecord(play, .veteran, seed, config: play.battleConfig(.veteran, hero: hero), rng: &rng, lab)
    }

    static func humanRecord(_ play: FirstPlay, _ kind: LabRecord.Bot, _ seed: Int, config: BalanceConfig,
                            rng: inout SplitMix64, _ lab: LabConfig) -> LabRecord {
        var rng: SplitMix64? = rng
        let mixes = Strategies.of(play.mission).filter { Set($0.order.map(\.kind)).count > 1 }
        let pool = mixes.isEmpty ? Strategies.of(play.mission) : mixes
        let order = pool.isEmpty ? [] : pool[Int(rng!.next() % UInt64(pool.count))].order
        let casts = Double(rng!.next() % 1000) / 1000 >= lab.human.abilitySkipShare
        let sim = Simulation(config: config)
        var bot = LabBot(sim: sim, order: order, profile: .human(lab.human, castsAbility: casts), weights: lab.greedy,
                         seed: rng!.next())
        return record(play, kind, String(seed), sim.play(&bot))
    }

    /// Zufällige gültige Bauweise mit dem gierigen Platzierer: findet Türme,
    /// die nie zum Sieg beitragen.
    static func random(_ play: FirstPlay, _ seed: Int, _ lab: LabConfig) -> LabRecord {
        var rng = SplitMix64(seed: botSeed(play, "zufall", seed))
        let config = play.firstConfig
        let kinds = TowerKind.allCases.filter { config.cost(of: $0) != nil }
        let span = UInt64(lab.random.maxSteps - lab.random.minSteps + 1)
        let length = lab.random.minSteps + Int(rng.next() % span)
        let order = (0..<length).map { _ -> StrategyStep in
            let kind = kinds[Int(rng.next() % UInt64(kinds.count))]
            let upgrade = config.upgradeCost(of: kind) != nil
                && Double(rng.next() % 1000) / 1000 < lab.random.upgradeShare
            guard upgrade else { return .build(kind) }
            // Ein Teil der Aufwertungen geht weiter auf Stufe 3, wo die Mission sie anbietet (P3-1).
            let offered = config.specializations(for: kind)
            if !offered.isEmpty, Double(rng.next() % 1000) / 1000 < lab.random.upgradeShare {
                return .specialize(offered[Int(rng.next() % UInt64(offered.count))])
            }
            return .upgrade(kind)
        }
        let sim = Simulation(config: config)
        return record(play, .random, String(seed), sim.play(order, castsAbility: true, lab: lab))
    }

    /// Startwert je Bot und Kombination. FNV-1a statt `hashValue`, das Swift je
    /// Prozess neu würfelt: Zwei Läufe sollen dieselben Spieler sehen.
    static func botSeed(_ play: FirstPlay, _ bot: String, _ seed: Int) -> UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in "\(play.node)|\(play.race.rawValue)|\(bot)|\(seed)".utf8 {
            hash ^= UInt64(byte)
            hash &*= 0x100_0000_01b3
        }
        return hash
    }

    static func evaluate(_ records: [LabRecord], plays: [FirstPlay], lab: LabConfig) -> [LabFinding] {
        var findings: [LabFinding] = []
        let targets = lab.targets
        for record in records where !record.violations.isEmpty {
            findings.append(.init(level: .failure, id: "invariante|\(record.node)|\(record.race.rawValue)|\(record.bot.rawValue)|\(record.variant)", text: "\(record.node) \(record.race.rawValue) \(record.bot.rawValue) \(record.variant): \(record.violations.joined(separator: "; "))"))
        }
        var seen: [String] = []
        for play in plays {
            let label = "\(play.node) \(play.race.rawValue)"
            let mine = records.filter { $0.node == play.node && $0.race == play.race }
            let reserves = mine.filter { $0.bot == .greedy }.compactMap { r in r.reserve.map { (r.variant, $0) } }
                .sorted { $0.1 > $1.1 }
            if reserves.count >= 2 {
                let gap = reserves[0].1 - reserves[1].1
                findings.append(.init(level: gap > targets.dominanceMargin ? .failure : .ok, id: "dominanz|\(play.node)|\(play.race.rawValue)",
                                      text: "\(label): „\(reserves[0].0)“ \(format(reserves[0].1)) vor „\(reserves[1].0)“ \(format(reserves[1].1)), Abstand \(format(gap)), erlaubt \(format(targets.dominanceMargin))"))
            }
            for mono in mine where mono.bot == .monoculture {
                findings.append(.init(level: mono.won ? .failure : .ok, id: "monokultur|\(play.node)|\(play.race.rawValue)|\(mono.variant)",
                                      text: "\(label): Monokultur \(mono.variant) \(mono.won ? "gewinnt beim ersten Spielen" : "verliert beim ersten Spielen")"))
            }
            // Masse und Schadensanteil der besten Bauweise (Konzept T, D-444, D-450).
            if let best = mine.filter({ $0.bot == .greedy && $0.reserve != nil }).max(by: { $0.reserve! < $1.reserve! }) {
                if let limit = targets.crowdLimit?[play.node] {
                    findings.append(.init(level: best.maxAlive > limit ? (targets.tactics.crowdIsRed ? .failure : .warning) : .ok, id: "masse|\(play.node)|\(play.race.rawValue)",
                                          text: "\(label): „\(best.variant)“ hat höchstens \(best.maxAlive) Gegner gleichzeitig, Grenze \(limit)"))
                }
                if let cap = targets.maxDamageShare,
                   let top = TowerKind.combat.compactMap({ kind in best.damageShare[kind].map { (kind, $0) } }).max(by: { $0.1 < $1.1 }) {
                    findings.append(.init(level: top.1 > cap + 1e-9 ? .warning : .ok, id: "schaden|\(play.node)|\(play.race.rawValue)",
                                          text: "\(label): \(top.0.rawValue) macht in „\(best.variant)“ \(percent(top.1)) des Schadens, Grenze \(percent(cap))"))
                }
            }
            findings += tactics(play, label: label, mine: mine, lab: lab)
            guard !seen.contains(play.node) else { continue }
            seen.append(play.node)
            let node = records.filter { $0.node == play.node }
            let humans = node.filter { $0.bot == .human }
            if let target = targets.humanWinRate[play.node], !humans.isEmpty {
                let rate = Double(humans.filter(\.won).count) / Double(humans.count)
                // Seit T-5 ein Band: zu leicht warnt genauso wie zu schwer (D-460).
                let band = targets.tactics.humanBand
                let off = rate + 1e-9 < target || rate > target + band + 1e-9
                findings.append(.init(level: off ? .warning : .ok, id: "mensch|\(play.node)",
                                      text: "\(play.node): Menschenbot gewinnt \(percent(rate)) beim ersten Spielen, Ziel \(percent(target)) bis \(percent(min(1, target + band)))"))
                let veterans = node.filter { $0.bot == .veteran }
                if !veterans.isEmpty {
                    let vrate = Double(veterans.filter(\.won).count) / Double(veterans.count)
                    let cap = min(targets.tactics.veteranMax, target + targets.tactics.veteranMargin)
                    findings.append(.init(level: vrate > cap + 1e-9 ? .warning : .ok, id: "erfahren|\(play.node)",
                                          text: "\(play.node): mit vollem Helden gewinnt der Menschenbot \(percent(vrate)), höchstens \(percent(cap))"))
                }
            }
            // Tempo (T-5, 0.84.2): weniger Gegner darf nicht leer wirken. Gemessen am Menschenbot.
            if let tempo = targets.tactics.tempo, !humans.isEmpty {
                let rate = play.mission.simulation.ticksPerSecond
                let idle = humans.map(\.idleShare).reduce(0, +) / Double(humans.count)
                let longest = humans.map(\.longestIdle).max() ?? 0
                let hits = humans.compactMap(\.firstHitTick)
                let first = hits.isEmpty ? 0 : hits.reduce(0, +) / hits.count
                findings.append(.init(level: idle > tempo.idleShareMax + 1e-9 ? .warning : .ok, id: "leerlauf|\(play.node)",
                                      text: "\(play.node): \(percent(idle)) der Kampfzeit ohne Gegner auf dem Feld, höchstens \(percent(tempo.idleShareMax))"))
                findings.append(.init(level: longest > tempo.longestIdleTicks ? .warning : .ok, id: "pause|\(play.node)",
                                      text: "\(play.node): längste Pause ohne Gegner \(seconds(longest, rate)), höchstens \(seconds(tempo.longestIdleTicks, rate))"))
                findings.append(.init(level: first > tempo.firstHitTicks ? .warning : .ok, id: "erster-treffer|\(play.node)",
                                      text: "\(play.node): erster Treffer nach \(seconds(first, rate)) im Mittel, höchstens \(seconds(tempo.firstHitTicks, rate))"))
            }
            if let cap = targets.tactics.randomWinMax[play.node] {
                let randoms = node.filter { $0.bot == .random }
                if !randoms.isEmpty {
                    let rate = Double(randoms.filter(\.won).count) / Double(randoms.count)
                    findings.append(.init(level: rate > cap + 1e-9 ? .warning : .ok, id: "zufall-sieg|\(play.node)",
                                          text: "\(play.node): planloses Bauen (Zufallsbot) gewinnt \(percent(rate)), höchstens \(percent(cap))"))
                }
            }
            if let target = targets.difficultyCurve[play.node] {
                let races = node.reduce(into: [Race]()) { if !$0.contains($1.race) { $0.append($1.race) } }
                let best = races.compactMap { race in node.filter { $0.bot == .greedy && $0.race == race }.compactMap(\.reserve).max() }
                if !best.isEmpty {
                    let mean = best.reduce(0, +) / Double(best.count)
                    let gap = mean - target
                    findings.append(.init(level: abs(gap) > targets.curveTolerance + 1e-9 ? .failure : .ok, id: "kurve|\(play.node)",
                                          text: "\(play.node): Reserve der besten Bauweise \(format(mean)) im Mittel der Völker, Kurve \(format(target)), Abstand \(format(gap)), erlaubt \(format(targets.curveTolerance))"))
                }
            }
            let wonRandom = node.filter { $0.bot == .random && $0.won }
            if wonRandom.isEmpty {
                findings.append(.init(level: .warning, id: "zufall|\(play.node)", text: "\(play.node): kein Zufallslauf gewonnen, Nutzung der Türme nicht messbar"))
            } else {
                for kind in TowerKind.allCases where play.mission.towers[kind] != nil {
                    let share = Double(wonRandom.filter { ($0.built[kind] ?? 0) > 0 }.count) / Double(wonRandom.count)
                    findings.append(.init(level: share + 1e-9 < targets.minBuildShare ? .failure : .ok, id: "nutzung|\(play.node)|\(kind.rawValue)",
                                          text: "\(play.node): \(kind.rawValue) steht in \(percent(share)) der gewonnenen Zufallsläufe, mindestens \(percent(targets.minBuildShare))"))
                }
            }
            findings += levelDesign(play.mission, node: node, lab: lab)
        }
        return applyingKnown(findings, lab.known)
    }

    /// Taktik statt Masse je Mission und Volk (T-5, D-457, D-458, D-461).
    static func tactics(_ play: FirstPlay, label: String, mine: [LabRecord], lab: LabConfig) -> [LabFinding] {
        let tactics = lab.targets.tactics
        var findings: [LabFinding] = []
        let key = "\(play.node)|\(play.race.rawValue)"
        let mass = mine.first { $0.bot == .mass }
        if let mass, tactics.massMustLose.contains(play.node) {
            findings.append(.init(level: mass.won ? .failure : .ok, id: "masse-bot|\(key)",
                                  text: "\(label): von allem etwas (Masse-Bot) \(mass.won ? "gewinnt beim ersten Spielen" : "verliert beim ersten Spielen")"))
        }
        let best = mine.filter { $0.bot == .greedy && $0.reserve != nil }.max { $0.reserve! < $1.reserve! }
        if let best, let reserve = best.reserve {
            if let premium = tactics.thinkingPremium[play.node], let massReserve = mass?.reserve {
                let gap = reserve - massReserve
                findings.append(.init(level: gap + 1e-9 < premium ? .warning : .ok, id: "denken|\(key)",
                                      text: "\(label): Denkprämie \(format(gap)) („\(best.variant)“ \(format(reserve)) gegen Masse \(format(massReserve))), mindestens \(format(premium))"))
            }
            if let cap = tactics.earlyReserveMax[play.node], let early = best.earlyReserve {
                findings.append(.init(level: early > cap + 1e-9 ? .warning : .ok, id: "frueh|\(key)",
                                      text: "\(label): Frühreserve der Wellen 1 bis \(tactics.earlyWaves) mit „\(best.variant)“ \(format(early)), höchstens \(format(cap))"))
            }
        }
        return findings
    }

    /// Leveldesign je Mission (A-6, D-234): Inselnutzung, Lösungsvielfalt, Spitze.
    /// Nur Warnungen, solange die Ziele Hypothesen bis zum Spieltest sind.
    static func levelDesign(_ mission: BalanceConfig, node records: [LabRecord], lab: LabConfig) -> [LabFinding] {
        guard let name = records.first?.node else { return [] }
        var findings: [LabFinding] = []
        let targets = lab.targets
        let wins = records.filter { ($0.bot == .random || $0.bot == .human) && $0.won }
        let zones = mission.map.zones ?? []
        if !zones.isEmpty, !wins.isEmpty {
            let used = zones.filter { zone in wins.contains { ($0.zoneGold[zone.id] ?? 0) > 0 } }
            let share = Double(used.count) / Double(zones.count)
            let idle = zones.filter { zone in !used.contains { $0.id == zone.id } }.map(\.id)
            findings.append(.init(level: share + 1e-9 < targets.zoneUse ? .warning : .ok, id: "inseln|\(name)",
                                  text: "\(name): \(used.count) von \(zones.count) Inseln in Siegen bebaut (\(percent(share)), Ziel \(percent(targets.zoneUse)))"
                                      + (idle.isEmpty ? "" : ", nie: \(idle.joined(separator: ", "))")))
            var focus: [String] = []
            for win in wins {
                // Schwerpunkt ist die Insel mit dem meisten Gold; bei Gleichstand die erste der Karte.
                guard let top = zones.max(by: { (win.zoneGold[$0.id] ?? 0) < (win.zoneGold[$1.id] ?? 0) }),
                      (win.zoneGold[top.id] ?? 0) > 0, !focus.contains(top.id) else { continue }
                focus.append(top.id)
            }
            findings.append(.init(level: focus.count < targets.focusZones ? .warning : .ok, id: "vielfalt|\(name)",
                                  text: "\(name): \(focus.count) Inseln tragen einen Sieg als Schwerpunkt (\(focus.joined(separator: ", "))), Ziel \(targets.focusZones)"))
        }
        // Mehrere Wege (A-9): Jeder Weg braucht in Siegen einen Turm in Reichweite.
        let routes = mission.map.allPaths.count
        if routes > 1, !wins.isEmpty {
            let idle = (0..<routes).filter { route in !wins.contains { route < $0.routeCover.count && $0.routeCover[route] } }
            findings.append(.init(level: idle.isEmpty ? .ok : .warning, id: "wege|\(name)",
                                  text: idle.isEmpty
                                      ? "\(name): jeder der \(routes) Wege hat in Siegen einen Turm in Reichweite"
                                      : "\(name): Weg \(idle.map(String.init).joined(separator: ", ")) hat in keinem Sieg einen Turm in Reichweite"))
        }
        if let peak = mission.waves.firstIndex(where: { $0.role == .peak }) {
            let humans = records.filter { $0.bot == .human }
            var danger = [Int](repeating: 0, count: mission.waves.count)
            for run in humans {
                for (wave, lost) in run.livesLostPerWave.enumerated() where wave < danger.count { danger[wave] += lost }
            }
            // Der Höhepunkt ist die Spitze oder, mit dem Boss, das Finale danach (A-8, D-241).
            let climax = (peak..<danger.count).max { danger[$0] < danger[$1] } ?? peak
            let harder = (0..<peak).filter { danger[$0] >= danger[climax] && danger[$0] > 0 }
            let text = harder.isEmpty
                ? "\(name): Höhepunkt Welle \(climax + 1) kostet \(danger[climax]) Leben, keine Welle vor der Spitze so viele"
                : "\(name): vor der Spitze kostet Welle \(harder.map { "\($0 + 1)" }.joined(separator: ", ")) so viele Leben wie der Höhepunkt (Welle \(climax + 1), \(danger[climax]) Leben) oder mehr"
            findings.append(.init(level: harder.isEmpty ? .ok : .warning, id: "spitze|\(name)", text: text))
        }
        return findings
    }

    /// Bekannte Befunde stehen mit Grund in `labor.json`. Ein Eintrag, dessen
    /// Ziel wieder hält, meldet sich, damit die Liste nur schrumpft.
    static func applyingKnown(_ findings: [LabFinding], _ known: [LabConfig.Known]) -> [LabFinding] {
        var result = findings.map { finding -> LabFinding in
            guard finding.level == .failure, let entry = known.first(where: { $0.id == finding.id }) else { return finding }
            var marked = finding
            marked.level = .known
            marked.text += " (bekannt: \(entry.reason))"
            return marked
        }
        for entry in known where !findings.contains(where: { $0.id == entry.id && $0.level == .failure }) {
            if findings.contains(where: { $0.id == entry.id }) {
                result.append(.init(level: .warning, id: entry.id, text: "Bekannter Befund \(entry.id) hält wieder; Eintrag aus labor.json entfernen"))
            }
        }
        return result
    }

    /// Ticks als Sekunden im Takt der Mission.
    static func seconds(_ ticks: Int, _ rate: Int) -> String { String(format: "%.0f s", Double(ticks) / Double(max(1, rate))) }
    static func format(_ value: Double) -> String { String(format: "%.2f", value) }
    static func percent(_ value: Double) -> String { "\(Int((value * 100).rounded())) %" }
}
