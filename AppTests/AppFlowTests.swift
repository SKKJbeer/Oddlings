import OddlingsCore
import XCTest
@testable import Oddlings

/// Schirmfolge und Speichern beim Ergebnis (Konzept r-spielrahmen.md).
final class AppFlowTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("AppFlowTests-\(UUID().uuidString)")
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
    }

    @MainActor
    private func makeFlow() throws -> AppFlow {
        AppFlow(campaign: try CampaignConfig.regionOne(), store: SaveStore(directory: directory))
    }

    @MainActor
    private func fullLives() throws -> Int { try BalanceConfig.missionOne().mission.fortressLives }

    @MainActor
    func testWinIsSavedAndReadBackByANewFlow() throws {
        let flow = try makeFlow()
        let result = flow.finish("m1", outcome: .won, livesLeft: try fullLives())
        XCTAssertEqual(result.stars, 3)
        XCTAssertEqual(result.firstVictory?.nextMission?.id, "m2")
        XCTAssertEqual(flow.progress.stars(for: "m1"), 3)
        XCTAssertEqual(flow.justImproved, "m1")
        flow.leaveBattle(suggestedMission: result.firstVictory?.nextMission)
        XCTAssertEqual(flow.selectedNode, "m2", "die Karte zeigt die neu freigeschaltete Mission")
        let reopened = try makeFlow()
        XCTAssertEqual(reopened.progress.stars(for: "m1"), 3, "der Sieg steht in der Datei")
    }

    /// Ein alter Spielstand darf seinen bisherigen Charakter behalten, auch
    /// wenn dessen neue Freischaltungsschwelle noch nicht erreicht ist.
    @MainActor
    func testPreviouslyOwnedLegacyHeroStaysUnlockedAndUpgradeable() throws {
        let thora = Avatar(heroID: .thora)
        try SaveStore(directory: directory).save(SaveGame(avatar: thora), allowed: true)
        let flow = try makeFlow()
        XCTAssertEqual(flow.progress.totalStars, 0)
        XCTAssertTrue(flow.isHeroUnlocked(.thora), "der bisherige Charakter wird nicht nachträglich gesperrt")
        XCTAssertTrue(flow.chooseHero(.thora))
        flow.seedOreForTests(12)
        XCTAssertTrue(flow.upgradeHeroSkill("thora-impact", for: .thora))
        XCTAssertEqual(flow.heroSkillLevel("thora-impact", for: .thora), 2)
        XCTAssertEqual(flow.masteryPoints, 0)
        let reopened = try makeFlow()
        XCTAssertTrue(reopened.isHeroUnlocked(.thora))
        XCTAssertEqual(reopened.heroSkillLevel("thora-impact", for: .thora), 2)
        reopened.finish("m1", outcome: .won, livesLeft: try fullLives())
        XCTAssertFalse(reopened.newHeroWaiting, "Thora war bereits besessen und wird nicht erneut als neu gemeldet")
    }

    /// Der erste Held wird als feste Figur angelegt. Seine Identität und
    /// Signaturfähigkeit kommen aus dem Heldenkatalog und bleiben unveränderlich.
    @MainActor
    func testAvatarIsBuiltOnceAndShapesTheBattle() throws {
        let flow = try makeFlow()
        XCTAssertNil(flow.avatar)
        flow.showMap()
        XCTAssertEqual(flow.screen, .setup)
        flow.start("m1")
        XCTAssertEqual(flow.screen, .setup)

        XCTAssertTrue(flow.createAvatar(heroID: .lyra))
        XCTAssertEqual(flow.screen, .battle(node: "m1"))
        XCTAssertEqual(flow.avatar?.heroID, .lyra)
        XCTAssertEqual(flow.avatar?.name, "Lyra")
        XCTAssertEqual(flow.avatar?.portrait, "elf-1")
        XCTAssertEqual(flow.avatar?.race, .elves)
        XCTAssertEqual(flow.battleMission(for: "m1")?.ability?.kind, .moonMark)
        XCTAssertEqual(flow.battleMission(for: "m1")?.ability?.displayName, "Mondpfeil")
        XCTAssertFalse(flow.createAvatar(heroID: .brokk), "die Erstwahl lässt sich nicht überschreiben")

        let reopened = try makeFlow()
        XCTAssertEqual(reopened.avatar?.heroID, .lyra)
        XCTAssertEqual(reopened.avatar?.name, "Lyra")
        reopened.showMap()
        XCTAssertEqual(reopened.screen, .map, "kein zweiter Aufbau")
    }

    /// Helden sind feste Figuren: Sperren verhindern die Auswahl, Sterne öffnen
    /// neue Charaktere, und Wechsel speichert den gewählten Helden.
    @MainActor
    func testOnlyUnlockedFixedHeroesCanBeSelectedAndPersisted() throws {
        let flow = try makeFlow()
        flow.showMap()
        XCTAssertTrue(flow.createAvatar(heroID: .brokk))
        XCTAssertFalse(flow.isHeroUnlocked(.thora))
        XCTAssertFalse(flow.chooseHero(.thora), "Thora benötigt drei Sterne")
        XCTAssertEqual(flow.avatar?.heroID, .brokk)

        flow.seedStarsForTests(3, on: "m2")
        XCTAssertTrue(flow.isHeroUnlocked(.thora))
        XCTAssertTrue(flow.chooseHero(.thora))
        XCTAssertEqual(flow.avatar?.name, "Thora")
        XCTAssertEqual(flow.avatar?.portrait, "dwarf-2")
        XCTAssertEqual(flow.avatar?.race, .dwarves)
        XCTAssertTrue(flow.chooseHero(.lyra), "Lyra ist ein Startheld")
        XCTAssertTrue(flow.chooseHero(.thora), "Thoras Identität bleibt in der Sammlung")

        let reopened = try makeFlow()
        XCTAssertEqual(reopened.avatar?.heroID, .thora)
        XCTAssertEqual(reopened.avatar?.name, "Thora")
        XCTAssertTrue(reopened.isHeroUnlocked(.thora))
    }

    /// Skills gehören dem jeweiligen Helden. Ein Upgrade verändert die
    /// echte Fähigkeit und bleibt auch nach Heldenwechsel und Neustart erhalten.
    @MainActor
    func testMasteryUpgradesOnlyTheChosenHeroAndPersists() throws {
        let flow = try makeFlow()
        flow.showMap()
        XCTAssertTrue(flow.createAvatar(heroID: .brokk))
        flow.seedStarsForTests(3, on: "m2")
        flow.seedOreForTests(50)
        XCTAssertTrue(flow.chooseHero(.thora))

        let base = try XCTUnwrap(flow.battleMission(for: "m1")?.ability)
        XCTAssertEqual(base.displayName, "Ambossregen")
        XCTAssertEqual(base.damage, 40)
        XCTAssertEqual(flow.heroSkillLevel("thora-impact", for: .thora), 1)
        XCTAssertEqual(flow.heroSkillCost("thora-impact", for: .thora), 12)

        XCTAssertTrue(flow.upgradeHeroSkill("thora-impact", for: .thora))
        XCTAssertEqual(flow.masteryPoints, 38)
        XCTAssertEqual(flow.heroSkillLevel("thora-impact", for: .thora), 2)
        XCTAssertEqual(flow.battleMission(for: "m1")?.ability?.damage, 44)
        XCTAssertEqual(flow.heroSkillLevel("thora-impact", for: .brokk), 1,
                       "die Stufe wird nicht auf einen anderen Helden übertragen")

        XCTAssertTrue(flow.chooseHero(.brokk))
        XCTAssertEqual(flow.battleMission(for: "m1")?.ability?.displayName, "Bollwerk der Ahnen")
        XCTAssertTrue(flow.chooseHero(.thora))
        XCTAssertEqual(flow.heroSkillLevel("thora-impact", for: .thora), 2)

        let reopened = try makeFlow()
        XCTAssertEqual(reopened.avatar?.heroID, .thora)
        XCTAssertEqual(reopened.masteryPoints, 38)
        XCTAssertEqual(reopened.heroSkillLevel("thora-impact", for: .thora), 2)
    }

    @MainActor
    func testWithoutAvatarTheMissionFileDecides() throws {
        let flow = try makeFlow()
        XCTAssertEqual(flow.battleMission(for: "m1"), try XCTUnwrap(flow.mission(for: "m1")))
    }

    @MainActor
    func testLossAndWeakerWinChangeNothing() throws {
        let flow = try makeFlow()
        flow.finish("m1", outcome: .won, livesLeft: try fullLives())
        flow.showMap()
        let loss = flow.finish("m1", outcome: .lost, livesLeft: 0)
        XCTAssertEqual(loss.stars, 0)
        XCTAssertNil(loss.firstVictory)
        let replay = flow.finish("m1", outcome: .won, livesLeft: 1)
        XCTAssertEqual(replay.stars, 1)
        XCTAssertNil(replay.firstVictory)
        XCTAssertEqual(flow.progress.stars(for: "m1"), 3)
        XCTAssertNil(flow.justImproved, "nichts wurde besser")
    }

    @MainActor
    func testStartOnlyOpensPlayableMissions() throws {
        let flow = try makeFlow()
        flow.createAvatar(race: .dwarves, name: "Brokk", portrait: "dwarf-1")
        flow.showMap()
        flow.start("m2")
        XCTAssertEqual(flow.screen, .map, "gesperrt: kein Start")
        flow.finish("m1", outcome: .won, livesLeft: 1)
        flow.finish("m2", outcome: .won, livesLeft: 1)
        flow.finish("m3", outcome: .won, livesLeft: 1)
        flow.finish("m4", outcome: .won, livesLeft: 1)
        flow.start("m6a")
        XCTAssertEqual(flow.screen, .map, "gesperrt: kein Start")
        flow.start("m5b")
        XCTAssertEqual(flow.screen, .battle(node: "m5b"), "die Ruinen haben eine Karte (P3-2)")
        flow.showMap()
        flow.start("m5a")
        XCTAssertEqual(flow.screen, .battle(node: "m5a"), "der Sumpfpfad hat eine Karte (P3-1)")
        flow.showMap()
        flow.finish("m5a", outcome: .won, livesLeft: 1)
        flow.start("m6a")
        XCTAssertEqual(flow.screen, .battle(node: "m6a"), "Sumpfpfad II hat eine Karte (P3-3)")
    }

    /// Weiter führt zur nächsten spielbaren Mission und bleibt auf der letzten,
    /// solange danach nichts gebaut ist; nach dem Boss zur offenen Nebenmission.
    @MainActor
    func testContinueStopsAtTheLastBuiltMission() throws {
        let flow = try makeFlow()
        XCTAssertEqual(flow.continueNode?.id, "m1")
        flow.finish("m1", outcome: .won, livesLeft: 1)
        XCTAssertEqual(flow.continueNode?.id, "m2")
        flow.finish("m2", outcome: .won, livesLeft: 1)
        XCTAssertEqual(flow.continueNode?.id, "m3", "Mission 3 ist gebaut (P2-6)")
        flow.finish("m3", outcome: .won, livesLeft: 1)
        XCTAssertEqual(flow.continueNode?.id, "m4", "Mission 4 ist gebaut (P2-10)")
        flow.finish("m4", outcome: .won, livesLeft: 1)
        XCTAssertEqual(flow.continueNode?.id, "m5a", "der Sumpfpfad ist gebaut (P3-1)")
        flow.finish("m5a", outcome: .won, livesLeft: 1)
        XCTAssertEqual(flow.continueNode?.id, "m6a", "Mission 6a ist gebaut (P3-3)")
        flow.finish("m6a", outcome: .won, livesLeft: 1)
        XCTAssertEqual(flow.continueNode?.id, "m5b", "die Ruinen sind gebaut (P3-2)")
        flow.finish("m5b", outcome: .won, livesLeft: 1)
        XCTAssertEqual(flow.continueNode?.id, "m6b", "Mission 6b ist gebaut (P3-3)")
        flow.finish("m6b", outcome: .won, livesLeft: 1)
        XCTAssertEqual(flow.continueNode?.id, "m7", "der Moorkönig ist gebaut (P3-4)")
        flow.finish("m7", outcome: .won, livesLeft: 1)
        XCTAssertEqual(flow.continueNode?.id, "n1", "Region 1 geschafft: Weiter führt zur ersten Nebenmission (P3-5)")
    }

    /// Siege geben Meisterschaftsfunken. Neue Sterne öffnen weitere Helden;
    /// die Sammlung zeigt den neuen Helden und der Hinweis verschwindet nach Ansicht.
    @MainActor
    func testFirstVictoryRewardsMasteryAndUnlocksHeroes() throws {
        try SaveStore(directory: directory).save(
            SaveGame(progress: CampaignProgress(records: [MissionRecord(mission: "m2", bestStars: 3)])), allowed: true)
        let flow = try makeFlow()
        flow.showMap()
        XCTAssertTrue(flow.createAvatar(heroID: .brokk))
        XCTAssertEqual(flow.masteryPoints, 0)
        XCTAssertNil(flow.avatarNews)

        let result = flow.finish("m1", outcome: .won, livesLeft: try fullLives())
        XCTAssertEqual(result.firstVictory?.newHeroes, ["Durin"], "Thora war vor diesem Sieg bereits freigeschaltet")
        XCTAssertNil(result.firstVictory?.nextMission, "Mission 2 war in diesem Spielstand schon gewonnen")
        XCTAssertEqual(flow.masteryPoints, 25, "vier Funken für den Sieg und 21 für neue Sterne")
        XCTAssertTrue(flow.newHeroWaiting)
        XCTAssertEqual(flow.avatarNews, AvatarTexts.newHero)
        XCTAssertTrue(flow.isHeroUnlocked(.thora))
        XCTAssertTrue(flow.isHeroUnlocked(.durin))
        XCTAssertFalse(flow.isHeroUnlocked(.faelan))
        XCTAssertEqual(Set(flow.avatar?.unlockedHeroes ?? []), Set([.brokk, .lyra, .thora, .durin]),
                       "alle bis zu diesem Sternestand verdienten Helden stehen dauerhaft im Besitz")

        flow.leaveBattle()
        flow.openAvatar()
        XCTAssertEqual(flow.avatarSection, .heroes, "ein neuer Held führt direkt zur Sammlung")
        XCTAssertNil(flow.avatarNews, "der Hinweis wird beim Öffnen gelesen")
        XCTAssertTrue(flow.chooseHero(.durin))
        XCTAssertEqual(flow.selectedHero?.ability.displayName, "Runenmal")
        flow.closeAvatar()

        let reopened = try makeFlow()
        XCTAssertEqual(reopened.progress.totalStars, 6)
        XCTAssertEqual(reopened.masteryPoints, 25)
        XCTAssertEqual(reopened.avatar?.heroID, .durin)
        XCTAssertTrue(reopened.isHeroUnlocked(.durin))
    }

    /// Helden nutzen weiterhin die passiven Boni ihres Volkes, tragen aber
    /// ihre individuelle aktive Fähigkeit in die Mission.
    @MainActor
    func testSelectedHeroProvidesItsSignatureAbilityAndRacePassive() throws {
        let flow = try makeFlow()
        flow.showMap()
        XCTAssertTrue(flow.createAvatar(heroID: .brokk))
        let base = try XCTUnwrap(flow.mission(for: "m1"))
        let dwarves = try XCTUnwrap(try RaceTable.bundled()[.dwarves])
        let passive = base.applying(dwarves)
        XCTAssertLessThan(try XCTUnwrap(passive.cost(of: .watch)), try XCTUnwrap(base.cost(of: .watch)))
        XCTAssertEqual(flow.battleMission(for: "m1")?.ability?.displayName, "Bollwerk der Ahnen")
        XCTAssertEqual(flow.battleMission(for: "m1")?.cost(of: .watch), passive.cost(of: .watch),
                       "der Zwergenbonus bleibt beim Heldenwechsel erhalten")

        flow.seedStarsForTests(3, on: "m2")
        XCTAssertTrue(flow.chooseHero(.thora))
        XCTAssertEqual(flow.battleMission(for: "m1")?.ability?.kind, .stoneRain)
        XCTAssertEqual(flow.battleMission(for: "m1")?.ability?.displayName, "Ambossregen")
        XCTAssertEqual(flow.battleMission(for: "m1")?.cost(of: .watch), passive.cost(of: .watch))

        XCTAssertTrue(flow.chooseHero(.lyra))
        XCTAssertEqual(flow.race, .elves)
        XCTAssertEqual(flow.battleMission(for: "m1")?.ability?.displayName, "Mondpfeil")
    }

    /// Die fünf Stufen haben feste Kosten und erhöhen tatsächlich die Kraft.
    /// Maximalstufe und Nullguthaben blockieren weitere Verbesserungen.
    @MainActor
    func testSkillMasteryHasFiveLevelsAndRealStrengthGains() throws {
        let flow = try makeFlow()
        flow.showMap()
        XCTAssertTrue(flow.createAvatar(heroID: .brokk))
        flow.seedStarsForTests(3, on: "m2")
        flow.seedOreForTests(112)
        XCTAssertTrue(flow.chooseHero(.thora))
        let base = try XCTUnwrap(flow.battleMission(for: "m1")?.ability?.damage)
        XCTAssertEqual(base, 40)

        for expectedLevel in 2...5 {
            XCTAssertTrue(flow.upgradeHeroSkill("thora-impact", for: .thora))
            XCTAssertEqual(flow.heroSkillLevel("thora-impact", for: .thora), expectedLevel)
        }
        XCTAssertEqual(flow.masteryPoints, 0)
        XCTAssertNil(flow.heroSkillCost("thora-impact", for: .thora), "Stufe V ist die Meisterstufe")
        XCTAssertFalse(flow.upgradeHeroSkill("thora-impact", for: .thora))
        XCTAssertEqual(flow.battleMission(for: "m1")?.ability?.damage, 56,
                       "Stufe V erhöht den realen Schaden um 40 Prozent")
    }

    /// Die Fähigkeitseffekte werden als konkrete Zahlen verständlich angezeigt;
    /// Abklingzeit sinkt, alle anderen positiven Werte steigen.
    @MainActor
    func testHeroAbilityLabelsAndSkillEffectsArePlayerFacing() throws {
        let table = try HeroTable.bundled(campaign: try CampaignConfig.regionOne())
        for hero in table.heroes {
            for skill in hero.skills {
                XCTAssertFalse(AvatarTexts.skillField(skill.field).isEmpty)
                XCTAssertFalse(AvatarTexts.skillEffect(skill, level: 1).isEmpty)
                XCTAssertFalse(AvatarTexts.skillEffect(skill, level: skill.maxLevel).isEmpty)
                XCTAssertNotEqual(AvatarTexts.skillEffect(skill, level: 1),
                                  AvatarTexts.skillEffect(skill, level: skill.maxLevel),
                                  "\\(hero.name): \\(skill.name) zeigt einen echten Fortschritt")
            }
        }
        let thora = try XCTUnwrap(table.hero(.thora))
        let impact = try XCTUnwrap(thora.skills.first { $0.id == "thora-impact" })
        XCTAssertEqual(AvatarTexts.skillEffect(impact, level: 1), "Schaden +0 %")
        XCTAssertEqual(AvatarTexts.skillEffect(impact, level: 5), "Schaden +40 %")
        let cooldown = try XCTUnwrap(table.hero(.brokk)?.skills.first { $0.id == "brokk-rhythm" })
        XCTAssertEqual(AvatarTexts.skillEffect(cooldown, level: 5), "Abklingzeit −20 %")
    }

    // MARK: Fortsetzen (P2-2)

    /// Mission 1 mit Avatar, ein paar Sekunden gespielt, mit einem Turm.
    @MainActor
    private func runningBattle(_ flow: AppFlow) throws -> GameState {
        if flow.avatar == nil { XCTAssertTrue(flow.createAvatar(race: .dwarves, name: "Brokk", portrait: "dwarf-1")) }
        flow.start("m1")
        let sim = Simulation(config: try XCTUnwrap(flow.battleMission(for: "m1")))
        var state = sim.newGame(seed: 1)
        let cell = try XCTUnwrap(sim.map.buildableCells.first)
        sim.step(&state, commands: [.build(.watch, cell)])
        for _ in 0..<90 { sim.step(&state) }
        XCTAssertEqual(state.towers.count, 1)
        return state
    }

    @MainActor
    func testSuspendedBattleOpensPausedAfterRestart() throws {
        let flow = try makeFlow()
        let state = try runningBattle(flow)
        flow.suspend("m1", seed: 1, state: state)

        let reopened = try makeFlow()
        XCTAssertEqual(reopened.screen, .battle(node: "m1"), "direkt in die Mission (S12)")
        XCTAssertEqual(reopened.resume?.state, state)
        XCTAssertEqual(reopened.resume?.notice, BattleTexts.resumed)

        let model = BattleModel(config: try XCTUnwrap(reopened.battleMission(for: "m1")), seed: 1, autoplay: false,
                                resume: reopened.resume?.state)
        let controller = BattleController(model: model, interactive: true)
        controller.startPaused(notice: BattleTexts.resumed)
        XCTAssertTrue(controller.paused)
        XCTAssertEqual(model.advance(by: 1), [], "angehalten läuft nichts")
        XCTAssertEqual(controller.gold, state.gold)
        controller.togglePause()
        XCTAssertNil(controller.notice, "der Hinweis geht mit dem ersten Weiter")
    }

    @MainActor
    func testChangedRulesRestartTheMissionWithANotice() throws {
        let flow = try makeFlow()
        let state = try runningBattle(flow)
        flow.suspend("m1", seed: 1, state: state)
        // Ein Update ändert die Mission: Der gesicherte Abdruck passt nicht mehr.
        var save = SaveStore(directory: directory).load(campaign: flow.campaign).save
        save.battle?.rules = "0000000000000000"
        try SaveStore(directory: directory).save(save)

        let reopened = try makeFlow()
        XCTAssertEqual(reopened.screen, .battle(node: "m1"))
        XCTAssertNil(reopened.resume?.state, "neu, nicht unter fremden Regeln")
        XCTAssertEqual(reopened.resume?.notice, BattleTexts.restartedAfterUpdate)
        XCTAssertNil(SaveStore(directory: directory).load(campaign: flow.campaign).save.battle, "verworfen")
    }

    @MainActor
    func testDamagedStateRestartsAndKeepsProgress() throws {
        let flow = try makeFlow()
        flow.finish("m1", outcome: .won, livesLeft: try fullLives())
        var state = try runningBattle(flow)
        state.gold = -5
        flow.suspend("m1", seed: 1, state: state)

        let reopened = try makeFlow()
        XCTAssertNil(reopened.resume?.state)
        XCTAssertEqual(reopened.resume?.notice, BattleTexts.restartedAfterDamage)
        XCTAssertEqual(reopened.progress.stars(for: "m1"), 3, "der Fortschritt bleibt")
    }

    @MainActor
    func testFinishingOrLeavingDiscardsTheSuspendedBattle() throws {
        let flow = try makeFlow()
        let state = try runningBattle(flow)
        flow.suspend("m1", seed: 1, state: state)
        flow.finish("m1", outcome: .lost, livesLeft: 0)
        XCTAssertEqual(try makeFlow().screen, .menu, "nach dem Ergebnis gibt es nichts fortzusetzen")

        flow.suspend("m1", seed: 1, state: state)
        flow.leaveBattle()
        XCTAssertEqual(flow.screen, .map)
        XCTAssertEqual(try makeFlow().screen, .menu, "Zurück beendet die Mission")
    }

    @MainActor
    func testFinishedStateIsNeverSuspended() throws {
        let flow = try makeFlow()
        var state = try runningBattle(flow)
        state.outcome = .won
        flow.suspend("m1", seed: 1, state: state)
        XCTAssertEqual(try makeFlow().screen, .menu)
    }

    /// A-10 (D-148, D-261): Veteran erst nach dem Sieg auf Normal; die Stufe prägt
    /// die Mission, ihre Sterne zählen für sich, und eine gesicherte Mission kehrt
    /// auf ihrer Stufe zurück.
    @MainActor
    func testVeteranStageOpensAfterWinAndKeepsItsOwnStars() throws {
        let flow = try makeFlow()
        flow.showMap()
        XCTAssertTrue(flow.createAvatar(race: .dwarves, name: "Brokk", portrait: "dwarf-1"))
        XCTAssertFalse(flow.veteranOpen("m1"), "vor dem ersten Sieg keine Stufenwahl")
        flow.start("m1", stage: .veteran)
        XCTAssertEqual(flow.stage, .normal, "gesperrte Stufe startet nicht")

        flow.finish("m1", outcome: .won, livesLeft: 1)
        XCTAssertTrue(flow.veteranOpen("m1"))
        let normal = try XCTUnwrap(flow.battleMission(for: "m1"))
        flow.start("m1", stage: .veteran)
        XCTAssertEqual(flow.screen, .battle(node: "m1"))
        let veteran = try XCTUnwrap(flow.battleMission(for: "m1"))
        XCTAssertNotEqual(veteran, normal)
        XCTAssertGreaterThan(veteran.waves[0].hpScale, normal.waves[0].hpScale)

        let masteryBefore = flow.masteryPoints
        let result = flow.finish("m1", outcome: .won, livesLeft: try fullLives())
        XCTAssertEqual(result.stars, 3)
        XCTAssertNil(result.firstVictory)
        XCTAssertEqual(flow.progress.veteranStars(for: "m1"), 3)
        XCTAssertEqual(flow.progress.stars(for: "m1"), 1, "Normal bleibt, wie es war")
        XCTAssertEqual(flow.progress.totalStars, 1, "Veteran-Sterne heben Heldenfreischaltungen nicht an")
        XCTAssertEqual(flow.rank, 1)
        XCTAssertEqual(flow.progress.unlockStars, 4, "für die Nebenmissionen zählen sie mit (S45)")
        XCTAssertEqual(CampaignTexts.status(.locked(.stars(6)), totalStars: flow.progress.unlockStars), "Ab 6 Sternen, du hast 4")
        let table = try HeroTable.bundled(campaign: flow.campaign)
        XCTAssertEqual(flow.masteryPoints, masteryBefore + table.winPoints,
                       "Veteran gibt Funken wie ein wiederholter Sieg, aber keine neuen Stern-Funken")
        XCTAssertEqual(try makeFlow().progress.veteranStars(for: "m1"), 3, "steht in der Datei")


        flow.start("m1")
        XCTAssertEqual(flow.stage, .normal, "Starten ohne Wahl ist Normal")
    }

    /// P3-5 (D-323, D-324): Der erste Sieg einer Nebenmission bringt ihr Banner,
    /// die Ergebnistafel nennt es einmal, und der Wimpel kommt aus dem Fortschritt.
    @MainActor
    func testSideMissionWinBringsBannerOnce() throws {
        let flow = try makeFlow()
        XCTAssertEqual(flow.banners, [])
        let lives = try XCTUnwrap(flow.mission(for: "n1")).mission.fortressLives
        let first = flow.finish("n1", outcome: .won, livesLeft: lives)
        XCTAssertEqual(flow.banners, ["banner-n1"])
        XCTAssertEqual(first.reward, "Neues Banner: „Zwei Türme“")
        let replay = flow.finish("n1", outcome: .won, livesLeft: lives)
        XCTAssertNil(replay.reward, "ein zweiter Sieg bringt kein neues Banner")
        XCTAssertEqual(try makeFlow().banners, ["banner-n1"], "das Banner hängt am gespeicherten Fortschritt")
    }

    /// Die Tafel nennt die Sonderregel der Missionsdatei, nicht die des Knotens.
    @MainActor
    func testSideMissionPanelNamesItsRule() throws {
        let flow = try makeFlow()
        XCTAssertEqual(CampaignTexts.rule(flow.mission(for: "n1")?.mission.specialRule), "Nur Wachturm und Sporenturm")
        XCTAssertEqual(CampaignTexts.rule(flow.mission(for: "n2")?.mission.specialRule), "Gegner bringen kein Gold")
        XCTAssertNil(CampaignTexts.rule(flow.mission(for: "m1")?.mission.specialRule))
    }
}
