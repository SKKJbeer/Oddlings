import XCTest
@testable import OddlingsCore

final class SaveGameTests: XCTestCase {
    private let campaign = CampaignConfig(id: "test", nodes: [
        CampaignNode(id: "a", kind: .main, mission: "m", position: Point(x: 0.1, y: 0.5)),
        CampaignNode(id: "b", kind: .main, position: Point(x: 0.3, y: 0.5), requires: ["a"]),
    ])

    private func decode(_ json: String) throws -> SaveGameCodec.Decoded {
        try SaveGameCodec.decode(Data(json.utf8), campaign: campaign)
    }

    private func avatar(_ race: Race = .elves, name: String = "Lyra", portrait: String = "elf-1") throws -> Avatar {
        try XCTUnwrap(Avatar(race: race, name: name, portrait: portrait))
    }

    func testRoundTrip() throws {
        let save = SaveGame(progress: CampaignProgress(records: [MissionRecord(mission: "a", bestStars: 2)]),
                            avatar: try avatar())
        let decoded = try SaveGameCodec.decode(try SaveGameCodec.encode(save), campaign: campaign)
        XCTAssertEqual(decoded.save, save)
        XCTAssertEqual(decoded.dropped, [])
    }

    /// R-6: Die Talentwahl übersteht Speichern und Laden; eine kaputte Wahl
    /// kostet nur die Wahl, nicht den Avatar.
    func testTalentChoiceSurvivesTheSaveFile() throws {
        var lyra = try avatar()
        lyra.talents = [.b, .a]
        let save = SaveGame(progress: CampaignProgress(), avatar: lyra)
        XCTAssertEqual(try SaveGameCodec.decode(try SaveGameCodec.encode(save), campaign: campaign).save.avatar?.talents,
                       [.b, .a])
        for broken in [#"["b","c"]"#, #""b""#, #"[1]"#] {
            let decoded = try decode(#"{"schemaVersion":2,"avatar":{"race":"elves","name":"Lyra","portrait":"elf-1","talents":"#
                                     + broken + "}}")
            XCTAssertEqual(decoded.save.avatar?.name, "Lyra", broken)
            XCTAssertEqual(decoded.save.avatar?.talents, [], broken)
        }
    }

    func testEquipmentSurvivesTheSaveFile() throws {
        var lyra = try avatar()
        lyra.equipment = EquipmentLoadout(banner: "watch-banner", seal: "purse-seal")
        let save = SaveGame(progress: CampaignProgress(), avatar: lyra)
        XCTAssertEqual(try SaveGameCodec.decode(try SaveGameCodec.encode(save), campaign: campaign).save.avatar?.equipment,
                       lyra.equipment)
        for broken in [#""watch-banner""#, #"{"banner":"Ein Banner","seal":"purse-seal"}"#, #"[1]"#] {
            let decoded = try decode(#"{"schemaVersion":2,"avatar":{"race":"elves","name":"Lyra","portrait":"elf-1","equipment":"#
                                     + broken + "}}")
            XCTAssertEqual(decoded.save.avatar?.name, "Lyra", broken)
            XCTAssertNil(decoded.save.avatar?.equipment.banner, broken)
        }
        let kept = try decode(#"{"schemaVersion":2,"avatar":{"race":"elves","name":"Lyra","portrait":"elf-1","equipment":{"banner":"Ein Banner","seal":"purse-seal"}}}"#)
        XCTAssertEqual(kept.save.avatar?.equipment, EquipmentLoadout(seal: "purse-seal"))
    }

    /// R-7b: Erz und Stufen stehen im Avatar; ein kaputter Schmiedeteil kostet nur sich.
    func testForgeSurvivesTheSaveFile() throws {
        var lyra = try avatar()
        lyra.forge = ForgeState(ore: 12, levels: [EquipmentLevel(piece: "watch-banner", level: 2)])
        let save = SaveGame(progress: CampaignProgress(), avatar: lyra)
        XCTAssertEqual(try SaveGameCodec.decode(try SaveGameCodec.encode(save), campaign: campaign).save.avatar?.forge,
                       lyra.forge)
        let broken = try decode(#"{"schemaVersion":2,"avatar":{"race":"elves","name":"Lyra","portrait":"elf-1","forge":7}}"#)
        XCTAssertEqual(broken.save.avatar?.name, "Lyra")
        XCTAssertEqual(broken.save.avatar?.forge, ForgeState())
        let old = try decode(#"{"schemaVersion":2,"avatar":{"race":"elves","name":"Lyra","portrait":"elf-1"}}"#)
        XCTAssertEqual(old.save.avatar?.forge, ForgeState(), "Spielstände vor R-7b")
    }

    /// AV-3: Die feste Helden-ID und die Meisterschaft jedes Helden überstehen
    /// Speichern und Laden unabhängig davon, welcher Held gerade aktiv ist.
    func testHeroMasterySurvivesTheSaveFile() throws {
        var lyra = try avatar()
        lyra.masteryPoints = 38
        lyra.unlockedHeroes = [.lyra, .thora, .durin]
        lyra.heroProgress = [
            HeroProgress(heroID: .thora, levels: ["thora-impact": 3, "thora-radius": 2]),
            HeroProgress(heroID: .brokk, levels: ["brokk-wall": 4])
        ]
        let save = SaveGame(progress: CampaignProgress(), avatar: lyra)
        let decoded = try SaveGameCodec.decode(try SaveGameCodec.encode(save), campaign: campaign)
        XCTAssertEqual(decoded.save.avatar?.heroID, .lyra)
        XCTAssertEqual(decoded.save.avatar?.masteryPoints, 38)
        XCTAssertEqual(decoded.save.avatar?.heroProgress, lyra.heroProgress)
        XCTAssertEqual(Set(decoded.save.avatar?.unlockedHeroes ?? []), Set(lyra.unlockedHeroes))
    }

    /// Schema 5: Das alte Portrait wird zur festen Figur. Kampagnensterne
    /// bleiben erhalten; bisheriges Schmiede-Erz wird Meisterschaftswährung.
    func testSchemaFiveMigratesPortraitAndOldOreToHero() throws {
        let decoded = try decode(#"""
        {
          "schemaVersion": 5,
          "progress": {"records":[{"mission":"a","bestStars":1}]},
          "avatar": {
            "race":"dwarves", "name":"Thora", "portrait":"dwarf-2",
            "forge":{"ore":17,"levels":[]}
          }
        }
        """#)
        let hero = try XCTUnwrap(decoded.save.avatar)
        XCTAssertEqual(hero.heroID, .thora)
        XCTAssertEqual(hero.name, "Thora")
        XCTAssertEqual(hero.portrait, "dwarf-2")
        XCTAssertEqual(hero.masteryPoints, 17)
        XCTAssertTrue(hero.unlockedHeroes.contains(.thora), "das alte Porträt bleibt auch unter drei Sternen frei")
        XCTAssertEqual(decoded.save.progress.stars(for: "a"), 1)
        XCTAssertEqual(decoded.save.schemaVersion, SaveGame.currentSchema)
    }

    func testDropsUnknownEntriesOneByOne() throws {
        let decoded = try decode("""
        {"schemaVersion":2,"avatar":{"race":"goblins","name":"Grok","portrait":"elf-1"},"progress":{"records":[
          {"mission":"a","bestStars":2},{"mission":"zz","bestStars":3},
          {"mission":"b","bestStars":9},{"mission":"a","bestStars":3}]}}
        """)
        XCTAssertEqual(decoded.save.progress.records, [MissionRecord(mission: "a", bestStars: 2)])
        XCTAssertNil(decoded.save.avatar)
        XCTAssertEqual(decoded.dropped, [.unknownMission("zz"), .starsOutOfRange(mission: "b", stars: 9),
                                         .duplicateMission("a"), .unknownRace("goblins")])
    }

    func testSchemaOutsideThisAppIsRefused() {
        XCTAssertThrowsError(try decode(#"{"schemaVersion":8}"#)) {
            XCTAssertEqual($0 as? SaveGameCodec.Failure, .newerSchema(8))
        }
        XCTAssertThrowsError(try decode(#"{"schemaVersion":0}"#)) {
            XCTAssertEqual($0 as? SaveGameCodec.Failure, .unknownSchema(0))
        }
        XCTAssertThrowsError(try decode("{kaputt")) {
            guard case .unreadable = $0 as? SaveGameCodec.Failure else { return XCTFail("\($0)") }
        }
    }

    func testMissingProgressIsAnEmptyStart() throws {
        XCTAssertEqual(try decode(#"{"schemaVersion":2}"#).save, SaveGame())
    }

    /// R-5: Schema 1 kannte nur das Volk. Der Fortschritt bleibt, der Avatar
    /// wird einmal neu aufgebaut, und geschrieben wird das aktuelle Schema.
    func testSchemaOneKeepsProgressAndAsksForAnAvatar() throws {
        for race in [#","race":"elves""#, #","race":"goblins""#, ""] {
            let decoded = try decode("""
            {"schemaVersion":1\(race),"progress":{"records":[{"mission":"a","bestStars":3}]}}
            """)
            XCTAssertEqual(decoded.save.progress.records, [MissionRecord(mission: "a", bestStars: 3)], race)
            XCTAssertNil(decoded.save.avatar, race)
            XCTAssertEqual(decoded.save.schemaVersion, SaveGame.currentSchema)
            XCTAssertEqual(decoded.dropped, [], "das alte Volk ist kein Fehler: \(race)")
            let written = String(decoding: try SaveGameCodec.encode(decoded.save), as: UTF8.self)
            XCTAssertTrue(written.contains(#""schemaVersion" : \#(SaveGame.currentSchema)"#), written)
        }
    }

    /// Was von außen kommt, wird geprüft: Ein kaputter Avatar kostet den Avatar,
    /// nie den Fortschritt.
    func testInvalidAvatarIsDroppedButProgressStays() throws {
        let bad = [#"{"race":"elves","name":"   ","portrait":"elf-1"}"#,
                   #"{"race":"elves","name":"Ein viel zu langer Name","portrait":"elf-1"}"#,
                   #"{"race":"elves","name":"Ly\u0007ra","portrait":"elf-1"}"#,
                   #"{"race":"elves","name":"Lyra","portrait":"../../geheim"}"#,
                   #"{"race":"elves","name":"Lyra"}"#,
                   #"{"name":"Lyra","portrait":"elf-1"}"#]
        for avatar in bad {
            let decoded = try decode("""
            {"schemaVersion":2,"avatar":\(avatar),"progress":{"records":[{"mission":"a","bestStars":1}]}}
            """)
            XCTAssertNil(decoded.save.avatar, avatar)
            XCTAssertEqual(decoded.dropped, [.invalidAvatar], avatar)
            XCTAssertEqual(decoded.save.progress.records, [MissionRecord(mission: "a", bestStars: 1)], avatar)
        }
    }

    func testNameIsTrimmedAndChecked() throws {
        XCTAssertEqual(Avatar.validName("  Grimbold  "), "Grimbold")
        XCTAssertEqual(Avatar.validName(String(repeating: "ä", count: Avatar.maxNameLength))?.count, Avatar.maxNameLength)
        XCTAssertNil(Avatar.validName(String(repeating: "a", count: Avatar.maxNameLength + 1)))
        XCTAssertNil(Avatar.validName(""))
        XCTAssertNil(Avatar.validName("Grim\nbold"))
        XCTAssertNil(Avatar.validName("Grim\u{0}bold"))
        XCTAssertEqual(try avatar(name: " Lyra ").name, "Lyra")
        XCTAssertTrue(Avatar.isValidPortrait("dwarf-3"))
        XCTAssertFalse(Avatar.isValidPortrait("Dwarf-3"))
        XCTAssertFalse(Avatar.isValidPortrait(""))
        XCTAssertFalse(Avatar.isValidPortrait("dwarf/3"))
        XCTAssertNil(Avatar(race: .dwarves, name: "Grim", portrait: "a b"))
    }
}
