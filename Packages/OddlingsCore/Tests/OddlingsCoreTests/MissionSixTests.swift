import Foundation
import Testing
@testable import OddlingsCore
import OddlingsLab

/// Mission 6a „Sumpfpfad II“ und 6b „Ruinen II“ (P3-3, D-079): Ab hier bietet
/// jede Mission je Turm beide Spezialisierungen. Werte sind Hypothese bis nach
/// dem Spieltest; die Tests halten Beziehungen fest, keine genauen Zahlen.
@Suite("Mission 6")
struct MissionSixTests {
    static let files = ["mission-06a", "mission-06b"]

    private func setup(_ file: String) throws -> (Simulation, [(name: String, order: [StrategyStep])]) {
        let config = try BalanceConfig.bundledMission(named: file)
        return (Simulation(config: config), Strategies.of(config))
    }

    private func order(_ name: String, in strategies: [(name: String, order: [StrategyStep])]) throws -> [StrategyStep] {
        try #require(strategies.first { $0.name == name }, "\(name)").order
    }

    @Test("Jeder Turm bietet zwei Spezialisierungen zur Wahl, die Sumpfpfad-Form zuerst (S14)", arguments: MissionSixTests.files)
    func twoChoicesPerTower(file: String) throws {
        let (sim, _) = try setup(file)
        #expect(sim.config.mission.id == file)
        #expect(sim.config.specializations(for: .watch) == [.volley, .falconHold])
        #expect(sim.config.specializations(for: .lightning) == [.stormCrown, .sparkColumn])
        #expect(sim.config.specializations(for: .spore) == [.bogHeart, .rot])
    }

    /// S16: Die Gewitterkrone verliert ihren Vorteil auf gebremste Ziele; mit
    /// ihm schlug Gewitterkrone plus Sporen in Mission 6 jede andere Bauweise.
    @Test("Die Gewitterkrone schwächt sich an gebremsten Zielen ab wie jeder Blitz (S16)", arguments: MissionSixTests.files)
    func crownWithoutSlowBonus(file: String) throws {
        let (sim, _) = try setup(file)
        #expect(sim.config.specializations?[.stormCrown]?.keepsDamageOnSlowed != true)
        let five = try BalanceConfig.bundledMission(named: "mission-05a")
        #expect(five.specializations?[.stormCrown]?.keepsDamageOnSlowed != true)
    }

    @Test("Der Weg ist der Vorschlag des Grafik-Threads", arguments: MissionSixTests.files)
    func pathMatchesProposal(file: String) throws {
        let (sim, _) = try setup(file)
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("art/karten/wegvorschlaege/\(file).json")
        struct Proposal: Decodable { var map: MapConfig }
        let proposal = try JSONDecoder().decode(Proposal.self, from: Data(contentsOf: url))
        // Der Weg bleibt der Vorschlag; Bauinseln kamen mit Review 2 dazu (R2-2, D-210).
        var expected = proposal.map
        expected.zones = sim.config.map.zones
        #expect(sim.config.map == expected)
    }

    /// Seit T-2 (D-441) ist die Panzerbestie gegen Blitz immun und die Hexe gegen
    /// Wache und Blitz schwach: Es gewinnt, wer nach Kontern baut. Die alten Mischungen
    /// stellen zu wenige Wachtürme und dürfen verlieren.
    @Test("Bauweisen nach Kontern gewinnen, jede Monokultur verliert, auch spezialisiert", arguments: MissionSixTests.files)
    func outcomes(file: String) throws {
        let (sim, strategies) = try setup(file)
        // D-454 (S53): In M6b tragen Plünderer-Trupps statt Panzerbestien die Wellen;
        // die wachlastige Kombination darf dort verlieren, gewinnen muss, wer Blitz vorn stellt.
        let combo = file == "mission-06b" ? "Mix nach Kontern, Blitz vorn" : "Fäulnis mit Falkenhorsten"
        for name in ["Mix nach Kontern", "Mix nach Kontern mit Funkensäule", combo] {
            #expect(sim.play(try order(name, in: strategies)).state.outcome == .won, "\(file) \(name)")
        }
        for name in ["Nur Wachtürme", "Salven", "Falkenhorste", "Nur Blitz", "Nur Blitz, Gewitterkronen", "Nur Blitz, Funkensäulen"] {
            #expect(sim.play(try order(name, in: strategies)).state.outcome == .lost, "\(file) \(name)")
        }
    }

    /// Kern der Mission: Die Wahl lohnt. Wer auf dem Sumpfpfad die Formen des
    /// Sumpfpfads nimmt und in den Ruinen die der Ruinen, liegt vorn; wer
    /// immer dieselbe Form nimmt, verliert Reserve.
    @Test("Die passende Wahl schlägt die unpassende; in M6a lohnt die Reichweite (D-247)", arguments: MissionSixTests.files)
    func choiceMatters(file: String) throws {
        let (sim, strategies) = try setup(file)
        let swamp = sim.reserve(try order("Mix mit Sumpf-Spezialisierungen", in: strategies))
        let ruins = sim.reserve(try order("Mix mit Ruinen-Spezialisierungen", in: strategies))
        let free = sim.reserve(try order("Mix mit freier Wahl", in: strategies))
        let upgraded = sim.reserve(try order("Mix mit Aufwertung", in: strategies))
        guard file == "mission-06b" else {
            // D-247 (Karte S42): Mit dem zweiten Eingang fragt M6a „teilen oder bündeln“;
            // die Reichweite der Ruinenformen liegt vorn. Spezialisieren lohnt weiter.
            #expect(ruins >= swamp, "\(file): Ruinen \(ruins), Sumpf \(swamp)")
            #expect(free >= swamp - reserveNoise, "\(file): frei \(free), Sumpf \(swamp)")
            #expect(min(swamp, ruins) >= upgraded + 0.05, "\(file): spezialisiert \(min(swamp, ruins)), nur Stufe 2 \(upgraded)")
            return
        }
        let (fitting, other) = (ruins, swamp)
        #expect(fitting >= other + 0.05, "\(file): passend \(fitting), unpassend \(other)")
        #expect(free >= other, "\(file): frei \(free), unpassend \(other)")
        #expect(fitting >= upgraded + 0.05, "\(file): passend \(fitting), nur Stufe 2 \(upgraded)")
    }

    /// Gegen die Dominanz aus dem Labor (S16): Eine eingespielte Kombination
    /// darf vor der Mischung liegen (wie in M5a und M5b), aber unter der
    /// Dominanzgrenze des Labors. Mit dem Sporen-Vorteil der Krone lag
    /// Gewitterkronen mit Fäulnis bis 0,68 vorn.
    @Test("Gewitterkronen mit Fäulnis liegt höchstens 0,3 vor der besten Mischung (S16)", arguments: MissionSixTests.files)
    func noDominantCombo(file: String) throws {
        let (sim, strategies) = try setup(file)
        let mixes = try ["Mix mit freier Wahl", "Mix mit Sumpf-Spezialisierungen", "Mix mit Ruinen-Spezialisierungen",
                         "Mix nach Kontern", "Mix nach Kontern mit Funkensäule"]
            .map { sim.reserve(try order($0, in: strategies)) }
        let best = mixes.max() ?? 0
        for name in ["Gewitterkronen mit Fäulnis", "Salven mit Moorherz", "Fäulnis mit Falkenhorsten"] {
            let combo = sim.reserve(try order(name, in: strategies))
            #expect(combo <= best + 0.3, "\(file) \(name): \(combo) gegen beste Mischung \(best)")
        }
    }

    /// D-143, D-175: Die Moorhexe ist die Frage von M6a. Ihre Heilung frisst
    /// viele kleine Treffer (Salven, Sporen) und kaum große (Falkenhorst). Seit T-2
    /// heilt sie weniger Nachbarn, und Wache und Blitz treffen sie stark (D-441);
    /// der Abstand ist kleiner, die Richtung bleibt.
    @Test("M6a: Die Heilung trifft Salven härter als Falkenhorste")
    func healingPunishesSmallHits() throws {
        let (sim, strategies) = try setup("mission-06a")
        #expect(sim.config.waves[1].groups.contains { $0.enemy == .witch }, "Welle 2 stellt die Hexe vor")
        var calm = sim.config
        calm.enemies[.witch]?.heal = nil
        let without = Simulation(config: calm)
        func loss(_ name: String) throws -> Double {
            let order = try order(name, in: strategies)
            return without.reserve(order) - sim.reserve(order)
        }
        let volleys = try loss("Salven mit Moorherz"), falcons = try loss("Fäulnis mit Falkenhorsten")
        #expect(volleys >= falcons + 0.03, "Salven verlieren \(volleys), Falkenhorste \(falcons)")
        #expect(falcons >= 0, "geheilt wird immer, auch gegen große Treffer")
    }

    /// D-143, D-176: Der Pilzbalg ist die Frage von M6b; ohne Zerfall wäre er
    /// nur ein zäher Plünderer. Die Mischungen beantworten ihn (Blitz und Salve
    /// über den Sporlingen), darum kostet er sie wenig, aber nie nichts.
    @Test("M6b: Der Zerfall kostet die Mischungen im Schnitt Reserve")
    func splittingCostsReserve() throws {
        let (sim, strategies) = try setup("mission-06b")
        #expect(sim.config.waves[1].groups.contains { $0.enemy == .puffball }, "Welle 2 stellt den Balg vor")
        var whole = sim.config
        whole.enemies[.puffball]?.split = nil
        let without = Simulation(config: whole)
        // Seit T-2 sind Sporlinge Futter für Blitz und Sporen (D-449); eine einzelne
        // Mischung schwankt um ±0,03, im Schnitt kostet der Zerfall.
        let orders = try ["Mix nach Kontern", "Mix nach Kontern mit Funkensäule"].map { try order($0, in: strategies) }
        let intact = orders.map { without.reserve($0) }.reduce(0, +) / Double(orders.count)
        let split = orders.map { sim.reserve($0) }.reduce(0, +) / Double(orders.count)
        #expect(intact >= split + 0.01, "ohne Zerfall \(intact), mit \(split)")
    }

    @Test("Gleicher Seed, gleiche Befehle, gleicher Endzustand", arguments: MissionSixTests.files)
    func deterministic(file: String) throws {
        let (sim, strategies) = try setup(file)
        let mix = try order("Mix mit freier Wahl", in: strategies)
        #expect(sim.play(mix, seed: 7).state == sim.play(mix, seed: 7).state)
    }

    @Test("Jedes Volk hilft und hebt die Reserve um höchstens 0,3", arguments: MissionSixTests.files)
    func racesBounded(file: String) throws {
        let (sim, strategies) = try setup(file)
        let mix = try order(try #require(sim.config.demoStrategy), in: strategies)
        var plain = sim.config
        plain.ability = nil
        let without = Simulation(config: plain).reserve(mix)
        let table = try RaceTable.bundled()
        for race in Race.allCases {
            let with = Simulation(config: sim.config.applying(try #require(table[race]))).reserve(mix, castsAbility: true)
            #expect(with >= without - reserveNoise, "\(file) \(race) hilft")
            #expect(with <= without + 0.3, "\(file) \(race): \(with) gegen \(without)")
        }
    }
}
