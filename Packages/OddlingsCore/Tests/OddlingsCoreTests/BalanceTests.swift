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

    @Test("Jede Mischung gewinnt, jede Monokultur außer Wachtürmen verliert")
    func outcomes() throws {
        for name in ["Mix", "Wach + Blitz", "Wach + Sporen", "Blitz + Sporen", "Nur Wachtürme"] {
            #expect(sim.play(try order(name)).state.outcome == .won, "\(name)")
        }
        for name in ["Nur Blitztürme", "Nur Sporentürme"] {
            #expect(sim.play(try order(name)).state.outcome == .lost, "\(name)")
        }
    }

    @Test("Die Kernsynergie trägt: Blitz mit Sporen weit vor Blitz allein, Mischung vor Monokultur")
    func synergy() throws {
        let lightningSpore = sim.reserve(try order("Blitz + Sporen"))
        let lightningOnly = sim.reserve(try order("Nur Blitztürme"))
        let mix = sim.reserve(try order("Mix"))
        let watchOnly = sim.reserve(try order("Nur Wachtürme"))
        #expect(lightningSpore > lightningOnly + 0.3)
        #expect(mix > watchOnly + 0.1)
        // Mission 1 soll leicht bleiben: Selbst Monokultur hat etwas Luft.
        #expect(watchOnly > 1.0)
    }

    @Test("Die zweite Welle macht den Sporenfunken am Vorposten sichtbar")
    func earlyWaveShowsTheCombo() throws {
        var config = sim.config
        let wave = config.waves[1]
        config.waves = [wave]
        let lesson = Simulation(config: config)
        let lightning = try #require(config.towers[.lightning])
        let spores = try #require(config.towers[.spore])
        let chainRadius = try #require(lightning.chainRadius)
        #expect(wave.groups.count == 2)
        for group in wave.groups {
            let speed = try #require(config.enemies[group.enemy]?.speed)
            #expect(group.interval * speed > chainRadius)
        }
        let first = try #require(lesson.map.bestCell(radius: lightning.range, excluding: [], in: .outpost))
        let neighbor = try #require(lesson.map.bestCell(radius: spores.range, excluding: [first], in: .outpost))

        func chainAttacks(withSpores: Bool) throws -> Int {
            var state = lesson.newGame(seed: 1)
            var commands: [Command] = [.build(.lightning, first)]
            if withSpores { commands.append(.build(.spore, neighbor)) }
            lesson.step(&state, commands: commands + [.callNextWave])
            let tower = try #require(state.towers.first { $0.kind == .lightning })
            var chains = 0
            while !state.isOver && state.tick < lesson.ticks(90) {
                for event in lesson.step(&state) {
                    if case let .towerFired(id, targets) = event, id == tower.id, targets.count > 1 { chains += 1 }
                }
            }
            #expect(state.isOver)
            return chains
        }
        let alone = try chainAttacks(withSpores: false)
        let combined = try chainAttacks(withSpores: true)
        #expect(combined > alone * 2)
    }

    /// 03: Die Fähigkeit hilft, ersetzt aber keine Türme. Gemessen an der
    /// Mischung, der Bauweise, die ein Spieler am ehesten wählt.
    @Test("Steinregen hebt die Reserve, aber um höchstens 0,1")
    func abilityBounded() throws {
        let mix = try order("Mix")
        let without = sim.reserve(mix)
        let with = sim.reserve(mix, castsAbility: true)
        #expect(with > without)
        #expect(with <= without + 0.1)
    }

    /// 03: Völker verändern den Spielstil, sind aber nie Voraussetzung. Je Volk
    /// gilt dieselbe Grenze wie für den Steinregen, gemessen gegen dieselbe
    /// Mission ohne Fähigkeit; und keins darf dem anderen davonlaufen.
    @Test("Jedes Volk hebt die Reserve um höchstens 0,1, Zwerge und Elfen liegen nah beieinander")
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
            #expect(with <= without + 0.1, "\(race) ersetzt keine Türme")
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

    /// D-071 für die ganze Region (P2-11): Vor jeder Mission hat der Spieler Rang,
    /// Talente und Ausrüstung aus drei Sternen in allen Missionen davor. Auch damit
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
