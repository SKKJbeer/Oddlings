import Foundation
import Testing
@testable import OddlingsCore

/// Veteran-Stufe (A-10, D-148, D-260): dieselbe Mission mit Faktoren aus der
/// Missionsdatei; die Simulation sieht nur eine gewöhnliche Konfiguration.
@Suite("Veteran-Stufe")
struct VeteranTests {
    let base: BalanceConfig

    init() throws {
        var config = try BalanceConfig.missionOne()
        config.veteran = VeteranConfig(hpScale: 1.5, countScale: 1.2, startGold: 0.8)
        base = config
    }

    @Test("Ohne Veteran-Block keine Veteran-Stufe, Normal ist die Mission selbst")
    func absentWithoutBlock() throws {
        var plain = base
        plain.veteran = nil
        #expect(plain.veteranStage() == nil)
        #expect(plain.stage(.veteran) == nil)
        #expect(plain.stage(.normal) == plain)
    }

    @Test("Leben, Anzahl und Startgold folgen den Faktoren, Anzahl gerundet")
    func factorsApplied() throws {
        let veteran = try #require(base.veteranStage())
        #expect(veteran.veteran == nil, "die Stufe trägt keinen eigenen Block")
        #expect(veteran.mission.startGold == Int((Double(base.mission.startGold) * 0.8).rounded()))
        for (old, new) in zip(base.waves, veteran.waves) {
            #expect(abs(new.hpScale - old.hpScale * 1.5) < 1e-9)
            for (a, b) in zip(old.groups, new.groups) {
                #expect(b.count == Int((Double(a.count) * 1.2).rounded()))
                #expect(b.count >= a.count)
                #expect(b.enemy == a.enemy && b.path == a.path && b.interval == a.interval)
            }
        }
        #expect(veteran.map == base.map && veteran.towers == base.towers)
        try veteran.validate()
    }

    @Test("Ein Boss bleibt einer, auch wenn die Anzahl wächst")
    func bossStaysSingle() throws {
        var config = try BalanceConfig.bundledMission(named: "mission-07")
        config.veteran = VeteranConfig(hpScale: 1, countScale: 2, startGold: 1)
        let veteran = try #require(config.veteranStage())
        let kings = veteran.waves.map { $0.groups.filter { $0.enemy == .moorKing }.reduce(0) { $0 + $1.count } }
        #expect(kings.last == 1)
        try veteran.validate()
    }

    @Test("Die Veteran-Stufe ist eine andere Mission für Fortsetzen und Prüfsumme")
    func differentFingerprint() throws {
        let veteran = try #require(base.veteranStage())
        #expect(veteran != base)
    }

    @Test("Prüfung: Faktoren unter 1, Startgold außerhalb von (0, 1]")
    func validation() {
        func issues(_ v: VeteranConfig) -> [ConfigIssue] {
            var config = base
            config.veteran = v
            return config.issues()
        }
        #expect(issues(VeteranConfig(hpScale: 0.9, countScale: 1, startGold: 1))
                == [ConfigIssue(field: "veteran.hpScale", rule: .mustBeAtLeastOne)])
        #expect(issues(VeteranConfig(hpScale: 1, countScale: 0.5, startGold: 1))
                == [ConfigIssue(field: "veteran.countScale", rule: .mustBeAtLeastOne)])
        #expect(issues(VeteranConfig(hpScale: 1, countScale: 1, startGold: 0))
                == [ConfigIssue(field: "veteran.startGold", rule: .mustBeFraction)])
        #expect(issues(VeteranConfig(hpScale: 1, countScale: 1, startGold: 1.1))
                == [ConfigIssue(field: "veteran.startGold", rule: .mustBeFraction)])
        #expect(issues(VeteranConfig(hpScale: 1, countScale: 1, startGold: 1)).isEmpty)
    }

    @Test("Jede Hauptmission der Region hat eine gültige Veteran-Stufe")
    func everyMainMissionHasOne() throws {
        let campaign = try CampaignConfig.regionOne()
        for node in campaign.nodes where node.kind != .side {
            guard let file = node.mission else { continue }
            let mission = try BalanceConfig.bundledMission(named: file)
            let veteran = try #require(mission.veteranStage(), "\(node.id)")
            try veteran.validate()
        }
    }

    @Test("Veteran-Sterne erst nach dem Sieg auf Normal, beste Wertung bleibt, Normal bleibt unberührt")
    func veteranProgress() {
        let fresh = CampaignProgress()
        #expect(fresh.recording(veteranStars: 3, for: "m1") == fresh, "ohne Sieg keine Veteran-Stufe")
        let won = fresh.recording(stars: 2, for: "m1")
        let vet = won.recording(veteranStars: 1, for: "m1")
        #expect(vet.veteranStars(for: "m1") == 1)
        #expect(vet.stars(for: "m1") == 2 && vet.totalStars == 2, "Veteran zählt nicht in die Normal-Sterne")
        #expect(vet.totalVeteranStars == 1)
        #expect(vet.recording(veteranStars: 0, for: "m1") == vet, "Niederlage nimmt nichts")
        let better = vet.recording(stars: 3, for: "m1")
        #expect(better.veteranStars(for: "m1") == 1, "neuer Normal-Rekord behält die Veteran-Sterne")
        #expect(better.stars(for: "m1", stage: .veteran) == 1 && better.stars(for: "m1", stage: .normal) == 3)
        #expect(won.recording(stars: 3, for: "m1", stage: .veteran).veteranStars(for: "m1") == 3)
    }

    @Test("Veteran-Sterne zählen für die Nebenmissionen mit, nicht für den Rang (S45)")
    func veteranStarsOpenSideMissions() throws {
        let campaign = try CampaignConfig.regionOne()
        let n1 = try #require(campaign.nodes.first { $0.id == "n1" })
        let needed = try #require(n1.stars)
        // Ein Stern fehlt; erst ein Veteran-Stern bringt die Summe.
        try #require((4...6).contains(needed))
        let progress = CampaignProgress().recording(stars: 3, for: "m1").recording(stars: needed - 4, for: "m2")
        #expect(progress.unlockStars == needed - 1)
        #expect(campaign.state(of: n1, progress: progress) == .locked(.stars(needed)))
        let opened = progress.recording(veteranStars: 1, for: "m1")
        #expect(opened.unlockStars == needed && opened.totalStars == needed - 1)
        #expect(campaign.state(of: n1, progress: opened) != .locked(.stars(needed)))
    }

    @Test("Spielstand: Veteran-Sterne bleiben, falsche fallen weg, alte Stände laden unverändert")
    func saveGame() throws {
        let campaign = try CampaignConfig.regionOne()
        var save = SaveGame()
        save.progress = CampaignProgress().recording(stars: 3, for: "m1").recording(veteranStars: 2, for: "m1")
        let roundTrip = try SaveGameCodec.decode(SaveGameCodec.encode(save), campaign: campaign)
        #expect(roundTrip.save.progress.veteranStars(for: "m1") == 2)
        #expect(roundTrip.dropped.isEmpty)

        var plain = SaveGame()
        plain.progress = CampaignProgress().recording(stars: 3, for: "m1")
        let text = String(decoding: try SaveGameCodec.encode(plain), as: UTF8.self)
        #expect(!text.contains("veteranStars"), "ohne Veteran-Sieg sieht die Datei aus wie vorher")

        let broken = text.replacingOccurrences(of: "\"bestStars\" : 3", with: "\"bestStars\" : 3, \"veteranStars\" : 9")
        let decoded = try SaveGameCodec.decode(Data(broken.utf8), campaign: campaign)
        #expect(decoded.save.progress.stars(for: "m1") == 3)
        #expect(decoded.save.progress.veteranStars(for: "m1") == 0)
        #expect(decoded.dropped == [.starsOutOfRange(mission: "m1", stars: 9)])
    }

    @Test("Eine gesicherte Mission trägt ihre Stufe; Normal wird nicht geschrieben")
    func suspendedStage() throws {
        let sim = Simulation(config: base)
        let state = sim.newGame(seed: 1)
        let normal = SuspendedBattle(node: "m1", rules: "x", seed: 1, state: state, stage: .normal)
        #expect(normal.stage == nil)
        let veteran = SuspendedBattle(node: "m1", rules: "x", seed: 1, state: state, stage: .veteran)
        let back = try JSONDecoder().decode(SuspendedBattle.self, from: JSONEncoder().encode(veteran))
        #expect(back.stage == .veteran)
    }

    @Test("Schema 3 wird gelesen: Fortschritt bleibt, keine Veteran-Sterne, Mission auf Normal")
    func migratesSchemaThree() throws {
        let data = Data(#"{"schemaVersion":3,"progress":{"records":[{"mission":"m1","bestStars":2}]}}"#.utf8)
        let decoded = try SaveGameCodec.decode(data, campaign: try CampaignConfig.regionOne())
        #expect(decoded.save.schemaVersion == 6)
        #expect(decoded.save.progress.stars(for: "m1") == 2)
        #expect(decoded.save.progress.veteranStars(for: "m1") == 0)
        #expect(decoded.dropped.isEmpty)
    }
    @Test("Schema 4 wird mit unverändertem Avatar auf 6 migriert")
    func migratesSchemaFour() throws {
        let data = Data(#"{"schemaVersion":4,"progress":{"records":[{"mission":"m1","bestStars":2}]},"avatar":{"race":"elves","name":"Lyra","portrait":"elf-1","talents":[]}}"#.utf8)
        let decoded = try SaveGameCodec.decode(data, campaign: try CampaignConfig.regionOne())
        #expect(decoded.save.schemaVersion == 6)
        #expect(decoded.save.avatar?.name == "Lyra")
        #expect(decoded.save.avatar?.appearance == AvatarAppearance())
        #expect(decoded.save.progress.stars(for: "m1") == 2)
        #expect(decoded.dropped.isEmpty)
    }
}
