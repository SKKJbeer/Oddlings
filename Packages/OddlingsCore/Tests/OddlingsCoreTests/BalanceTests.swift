import Testing
@testable import OddlingsCore
import OddlingsLab

/// Balancetests (testing-strategy.md, Regel 3): Beziehungen zwischen Bauweisen,
/// keine genauen Zahlen. Grundlage sind die Bauweisen aus `simStrategies`.
@Suite("Balance Mission 1")
struct BalanceTests {
    let sim: Simulation
    let strategies: [(name: String, order: [StrategyStep])]

    init() throws {
        sim = Simulation(config: try BalanceConfig.missionOne())
        strategies = try Strategies.missionOne()
    }

    private func order(_ prefix: String) throws -> [StrategyStep] {
        try #require(strategies.first { $0.name.hasPrefix(prefix) }).order
    }

    /// T-2 (D-440, D-441): Ohne Wachturm fehlt der Konter gegen den Flitzer, ohne Blitz
    /// der gegen die dichten Plünderer-Trupps. Wache mit Sporen allein hält nur mit dem
    /// Steinregen; jede Monokultur hat einen Gegner, gegen den sie schwach ist. Bis
    /// 0.80.0 gewannen auch reine Wachtürme und Blitz mit Sporen.
    @Test("Wache mit Blitz gewinnt, mit Sporen nur mit Steinregen; jede Monokultur verliert")
    func outcomes() throws {
        for name in ["Mix", "Wach + Blitz"] {
            #expect(sim.play(try order(name)).state.outcome == .won, "\(name)")
        }
        #expect(sim.play(try order("Wach + Sporen")).state.outcome == .lost)
        #expect(sim.play(try order("Wach + Sporen"), castsAbility: true).state.outcome == .won)
        for name in ["Blitz + Sporen", "Nur Wachtürme", "Nur Blitztürme", "Nur Sporentürme"] {
            #expect(sim.play(try order(name)).state.outcome == .lost, "\(name)")
        }
    }

    /// Die Kernsynergie (Sporen halten, Blitz springt) zeigt sich seit T-2 in der
    /// Mischung: Sporen heben Wache mit Blitz, Blitz hebt Wache mit Sporen weit.
    @Test("Die Kernsynergie trägt: Sporen und Blitz heben die Wache, die Mischung weit vor jeder Monokultur")
    func synergy() throws {
        let mix = sim.reserve(try order("Mix"))
        let watchLightning = sim.reserve(try order("Wach + Blitz"))
        let watchSpore = sim.reserve(try order("Wach + Sporen"))
        let watchOnly = sim.reserve(try order("Nur Wachtürme"))
        let lightningSpore = sim.reserve(try order("Blitz + Sporen"))
        #expect(mix > watchLightning, "Sporen helfen: \(mix) gegen \(watchLightning)")
        #expect(mix > watchSpore + 0.3, "Blitz hilft: \(mix) gegen \(watchSpore)")
        #expect(mix > watchOnly + 0.3)
        #expect(mix > lightningSpore + 0.3)
        // D-071 gilt seit T-2 auch für den Wachturm: Allein verliert er schon Mission 1.
        #expect(watchOnly < 1.0)
    }

    /// 03: Die Fähigkeit hilft, ersetzt aber keine Türme. Gemessen an der
    /// Mischung, der Bauweise, die ein Spieler am ehesten wählt. Seit T-2 (D-447)
    /// höchstens 0,2: Ein Wurf in einen dichten Trupp trifft mehr Leben als früher
    /// in der langen Kette, und genau das soll sich lohnen.
    @Test("Steinregen hebt die Reserve, aber um höchstens 0,2")
    func abilityBounded() throws {
        let mix = try order("Mix")
        let without = sim.reserve(mix)
        let with = sim.reserve(mix, castsAbility: true)
        #expect(with > without)
        #expect(with <= without + raceAndAbilityBound)
    }

    /// 03: Völker verändern den Spielstil, sind aber nie Voraussetzung. Je Volk
    /// gilt dieselbe Grenze wie für den Steinregen, gemessen gegen dieselbe
    /// Mission ohne Fähigkeit; und keins darf dem anderen davonlaufen.
    @Test("Jedes Volk hebt die Reserve um höchstens 0,2, Zwerge und Elfen liegen nah beieinander")
    func racesBounded() throws {
        let mix = try order("Mix")
        var plain = sim.config
        plain.ability = nil
        let without = Simulation(config: plain).reserve(mix)
        let table = try RaceTable.bundled()
        var reserves: [Race: Double] = [:]
        for race in Race.allCases {
            let config = sim.config.applying(try #require(table[race]))
            let with = Simulation(config: config).reserve(mix, castsAbility: true)
            #expect(with > without, "\(race) hilft")
            #expect(with <= without + raceAndAbilityBound, "\(race) ersetzt keine Türme")
            reserves[race] = with
        }
        let dwarves = try #require(reserves[.dwarves]), elves = try #require(reserves[.elves])
        #expect(abs(dwarves - elves) <= 0.05, "kein Volk ist Pflicht")
    }

    // Der billigere Wachturm der Zwerge (D-062) stärkt gerade die Monokultur;
    // die Säule „Kombination statt Masse" muss trotzdem für jedes Volk halten.
    @Test("Auch mit Volk liegt die Mischung vor der Monokultur aus Wachtürmen")
    func racesKeepMixAhead() throws {
        let mix = try order("Mix"), watchOnly = try order("Nur Wachtürme")
        let table = try RaceTable.bundled()
        for race in Race.allCases {
            let raced = Simulation(config: sim.config.applying(try #require(table[race])))
            #expect(raced.reserve(mix, castsAbility: true) > raced.reserve(watchOnly, castsAbility: true) + 0.05, "\(race)")
        }
    }

    /// R-6/D-065: Ein Rang macht den Avatar anders, nicht stärker. Ein Lauf
    /// springt schon, wenn ein Wurf eine Welle früher fällt (gemessen: ±0,05 über
    /// die Kombinationen eines Volks). Deshalb zählt der Schnitt über vier
    /// Mischungen, und verglichen wird mit der Mitte aller Kombinationen; die
    /// Mitte selbst darf nicht spürbar über der Grundform liegen.
    @Test("Jede Talentkombination liegt nah an der Mitte ihres Volks, und die Mitte nah an der Grundform",
          arguments: Race.allCases)
    func talentsStayEven(race: Race) throws {
        let mixes = try ["Mix", "Wach + Blitz", "Wach + Sporen", "Blitz + Sporen"].map(order)
        let mix = try order("Mix"), watchOnly = try order("Nur Wachtürme")
        func average(_ config: BalanceConfig, castsAbility: Bool) -> Double {
            let simulation = Simulation(config: config)
            return mixes.map { simulation.reserve($0, castsAbility: castsAbility) }.reduce(0, +) / Double(mixes.count)
        }
        var plain = sim.config
        plain.ability = nil
        let without = average(plain, castsAbility: false)
        let config = try #require(try RaceTable.bundled()[race])
        var results: [(name: String, reserve: Double)] = []
        for choice in config.allTalentChoices() {
            let talented = sim.config.applying(config, talents: choice)
            let name = "\(race) \(choice.map(\.rawValue).joined())"
            let with = average(talented, castsAbility: true)
            #expect(with > without, "\(name) hilft")
            let raced = Simulation(config: talented)
            #expect(raced.reserve(mix, castsAbility: true) > raced.reserve(watchOnly, castsAbility: true) + 0.05,
                    "\(name): Mischung vor Monokultur")
            results.append((name, with))
        }
        let base = results[0].reserve
        let center = results.map(\.reserve).reduce(0, +) / Double(results.count)
        #expect(abs(center - base) <= 0.05, "\(race): im Schnitt nicht stärker, \(center) gegen \(base)")
        for result in results {
            #expect(abs(result.reserve - center) <= 0.06, "\(result.name): \(result.reserve) gegen Mitte \(center)")
        }
    }

    /// D-066, D-069: Ausrüstung macht stärker, aber jede volle Belegung hebt die
    /// Reserve um höchstens 10 % gegenüber demselben Avatar ohne Ausrüstung,
    /// auch auf der höchsten Stufe der Schmiede.
    /// Gemessen am Schnitt über vier Mischungen, weil ein einzelner Lauf um
    /// ±0,05 springt (siehe Talente); dazu mit jeder Talentwahl des höchsten Rangs,
    /// denn eine Wahl kann zur Ausrüstung besser passen als die andere.
    @Test("Volle Ausrüstung hilft, höchstens +10 %, und die Mischung bleibt vorn", arguments: Race.allCases)
    func equipmentBounded(race: Race) throws {
        let mixes = try ["Mix", "Wach + Blitz", "Wach + Sporen", "Blitz + Sporen"].map(order)
        let mix = try order("Mix"), watchOnly = try order("Nur Wachtürme")
        func average(_ config: BalanceConfig) -> Double {
            let simulation = Simulation(config: config)
            return mixes.map { simulation.reserve($0, castsAbility: true) }.reduce(0, +) / Double(mixes.count)
        }
        let config = try #require(try RaceTable.bundled()[race])
        let table = try EquipmentTable.bundled()
        let bare = average(sim.config.applying(config, talents: []))
        var strongest: (reserve: Double, pieces: [EquipmentPiece]) = (0, [])
        // Stufe I aus den festen Belohnungen und die höchste Stufe aus der Schmiede (R-7b).
        for pieces in table.fullLoadouts() + table.fullLoadouts(atMaxLevel: true) {
            let name = "\(race) \(pieces.map { "\($0.id) \($0.bonus)" })"
            let with = average(sim.config.applying(config, talents: [], equipment: pieces))
            #expect(with > bare, "\(name) hilft")
            #expect(with <= bare * 1.10, "\(name): \(with) gegen \(bare)")
            if with > strongest.reserve { strongest = (with, pieces) }
        }
        let rows = (config.talents ?? []).count
        for choice in config.allTalentChoices() where choice.count == rows {
            let name = "\(race) \(choice.map(\.rawValue).joined()) \(strongest.pieces.map(\.id))"
            let geared = Simulation(config: sim.config.applying(config, talents: choice, equipment: strongest.pieces))
            let without = average(sim.config.applying(config, talents: choice))
            let with = average(sim.config.applying(config, talents: choice, equipment: strongest.pieces))
            #expect(with <= without * 1.10, "\(name): \(with) gegen \(without)")
            #expect(geared.reserve(mix, castsAbility: true) > geared.reserve(watchOnly, castsAbility: true) + 0.05,
                    "\(name): Mischung vor Monokultur")
        }
    }

    /// Säule 1 beim ersten Spielen: Wer eine Mission zum ersten Mal spielt, hat
    /// nur, was frühere Missionen gaben. Vor Mission 1 sind das weder Talente noch
    /// Ausrüstung; Monokulturen aus Blitz oder Sporen verlieren dann mit jedem Volk.
    @Test("Beim ersten Spielen verliert jede Monokultur außer Wachtürmen, mit jedem Volk", arguments: Race.allCases)
    func monocultureLosesOnFirstPlay(race: Race) throws {
        let config = try #require(try RaceTable.bundled()[race])
        let table = try EquipmentTable.bundled()
        let firstPlay = CampaignProgress()
        let pieces = table.effective(EquipmentLoadout(banner: table.pieces(in: .banner).first?.id,
                                                      amulet: table.pieces(in: .amulet).first?.id,
                                                      seal: table.pieces(in: .seal).first?.id), progress: firstPlay)
        #expect(pieces.isEmpty, "vor Mission 1 gibt es keine Ausrüstung")
        let raced = Simulation(config: sim.config.applying(config, talents: [], equipment: pieces))
        for name in ["Nur Blitztürme", "Nur Sporentürme"] {
            #expect(raced.play(try order(name), castsAbility: true).state.outcome == .lost, "\(race): \(name)")
        }
    }

    /// D-071 für die ganze Region (P2-11): Gespielt wird wie in der App beim ersten
    /// Versuch, mit Volk und Startheld (`BattleSetup`, seit 0.84.2, D-467). Auch damit
    /// verlieren Blitz allein und Sporen allein, mit jedem Volk; die beste Mischung
    /// der Mission gewinnt. Bis 0.22.0 gewann Blitz allein Mission 2 und 3.
    @Test("Beim ersten Spielen jeder Mission verlieren Blitz und Sporen allein, die Mischung gewinnt")
    func monocultureLosesOnEveryFirstPlay() throws {
        for play in try FirstPlay.all(races: Race.allCases) {
            let sim = Simulation(config: play.greedyConfig)
            for kind in [TowerKind.lightning, .spore] where sim.config.towers[kind] != nil {
                let order = Array(repeating: StrategyStep.build(kind), count: LabConfig.standard.monocultureSteps)
                #expect(sim.play(order, castsAbility: true).state.outcome == .lost, "\(play.node) \(play.race): nur \(kind)")
            }
            let mixes = (sim.config.simStrategies ?? [:]).keys.sorted().filter { $0.hasPrefix("Mix") }
            #expect(!mixes.isEmpty, "\(play.node)")
            let best = mixes.map { sim.reserve(sim.config.simStrategies![$0]!, castsAbility: true) }.max() ?? 0
            // D-240: Wo die Kurve von D-146 unter 1,2 sinkt (der Boss), reicht ein Sieg mit Abstand.
            let floor = min(1.1, (LabConfig.standard.targets.difficultyCurve[play.node] ?? 1.2) - 0.1)
            #expect(best > floor, "\(play.node) \(play.race): beste Mischung \(best), verlangt \(floor)")
        }
    }
}
