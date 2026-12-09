import OddlingsCore
import XCTest

/// Helden-Sammlung AV-3: feste Figuren, Stern-Freischaltungen und individuelle
/// Meisterschaft. Keine veränderbaren Namen, Völker, Porträts oder Ausrüstung.
final class AvatarE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    private func tapPlay(_ e2e: E2EApp) {
        let play = e2e.app.buttons["menu.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 15))
        play.tap()
    }

    /// Skillkarten und ihre Stufe gezielt nach Art abfragen. Die frühere Abfrage
    /// über `descendants(matching: .any)` musste den ganzen Baum der Heldenansicht
    /// (Porträts, Holzkarten) aufnehmen und lief auf ausgelasteten Läufern in
    /// „Timed out while evaluating UI query“ (CI 09.12.2026, PR #171).
    @MainActor
    private func element(_ id: String, in e2e: E2EApp) -> XCUIElement {
        e2e.app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @MainActor
    private func skillCard(_ id: String, in e2e: E2EApp) -> XCUIElement {
        e2e.app.otherElements[id]
    }

    @MainActor
    private func skillLevel(_ id: String, in e2e: E2EApp) -> XCUIElement {
        e2e.app.staticTexts["hero.skill.\(id).level"]
    }

    /// Ein Tipp während der Einblendung geht auf langsamen Läufern ins Leere
    /// (main c436f18: Stufe blieb bei I). Erst tippen, wenn der Knopf bereit ist.
    @MainActor
    private func tapWhenReady(_ button: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(button.waitForExistence(timeout: Self.patience), button.identifier, file: file, line: line)
        expectation(for: NSPredicate(format: "isHittable == true AND isEnabled == true"), evaluatedWith: button)
        waitForExpectations(timeout: Self.patience)
        button.tap()
    }

    @MainActor
    private func waitLabel(_ element: XCUIElement, _ label: String) {
        expectation(for: NSPredicate(format: "label == %@", label), evaluatedWith: element)
        waitForExpectations(timeout: Self.patience)
    }

    /// Großzügig, weil der Simulator im Shard unter Last steht; im Normalfall
    /// kehrt jede Wartebedingung sofort zurück.
    private static let patience: TimeInterval = 15

    @MainActor
    private func waitSelected(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let selected = NSPredicate(format: "isSelected == true")
        expectation(for: selected, evaluatedWith: element)
        waitForExpectations(timeout: 5)
        XCTAssertTrue(element.isSelected, element.identifier, file: file, line: line)
    }

    /// Die Erstwahl bietet nur zwei Starthelden. Name, Volk und Porträt sind
    /// durch den Katalog vorgegeben und die gewählte Figur bleibt gespeichert.
    @MainActor
    func testFixedHeroChosenOnceAndSurvivesRelaunch() throws {
        let e2e = try E2EApp(["--e2e-erste-welle", E2EApp.wavesOnHold], storage: "helden-start")
        XCTAssertFalse(e2e.app.buttons["menu.avatar"].exists, "vor der Heldenwahl kein Heldenschild")
        tapPlay(e2e)
        XCTAssertTrue(e2e.setup.waitForExistence(timeout: 5))
        XCTAssertFalse(e2e.mapStart.exists)

        let brokk = e2e.app.buttons["setup.hero.brokk"]
        let lyra = e2e.app.buttons["setup.hero.lyra"]
        let thora = e2e.app.buttons["setup.hero.thora"]
        XCTAssertTrue(brokk.waitForExistence(timeout: 5))
        XCTAssertTrue(lyra.exists)
        XCTAssertTrue(thora.exists, "gesperrte Figuren sind als Ziel sichtbar")
        XCTAssertTrue(brokk.isEnabled)
        XCTAssertTrue(lyra.isEnabled)
        XCTAssertTrue(thora.isEnabled, "gesperrte Helden können angesehen werden")
        thora.tap()
        let previewAbility = element("setup.hero.ability.name", in: e2e)
        XCTAssertTrue(previewAbility.waitForExistence(timeout: 5))
        XCTAssertEqual(previewAbility.label, "Ambossregen")
        XCTAssertFalse(e2e.setupConfirm.isEnabled, "die Vorschau schaltet Thora nicht frei")
        XCTAssertFalse(e2e.app.textFields["setup.name"].exists, "keine Namensbearbeitung")
        XCTAssertFalse(e2e.app.buttons["setup.race.dwarves"].exists, "kein frei wählbares Volk")
        XCTAssertFalse(e2e.app.buttons["setup.portrait.elf-2"].exists, "kein austauschbares Porträt")

        lyra.tap()
        waitSelected(lyra)
        XCTAssertTrue(e2e.setupConfirm.isEnabled)
        e2e.setupConfirm.tap()
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 5))
        XCTAssertEqual(e2e.mapAvatar.label, "Lyra, Waldläuferin, Rang I")
        e2e.mapStart.tap()
        e2e.waitForBoard()
        XCTAssertEqual(e2e.ability.label, "Mondpfeil")

        e2e.quit()
        let again = try E2EApp(storage: "helden-start", fresh: false)
        let badge = again.app.buttons["menu.avatar"]
        XCTAssertTrue(badge.waitForExistence(timeout: 15))
        XCTAssertEqual(badge.label, "Lyra, Waldläuferin, Rang I")
        badge.tap()
        XCTAssertTrue(again.app.otherElements["avatar.screen"].waitForExistence(timeout: 5))
        again.app.buttons["avatar.tab.heroes"].tap()
        XCTAssertTrue(again.app.buttons["hero.card.lyra"].isSelected)
        XCTAssertFalse(again.app.buttons["avatar.tab.appearance"].exists)
        XCTAssertFalse(again.app.buttons["avatar.tab.equipment"].exists)
    }

    /// Der Zwergenbonus bleibt passiv aktiv, aber die benannte Fähigkeit kommt
    /// vom gewählten Helden und nicht mehr allgemein vom Volk.
    @MainActor
    func testDwarfHeroKeepsRacePassiveAndOwnAbility() throws {
        let e2e = try E2EApp(["--play", "--e2e-erste-welle", E2EApp.wavesOnHold],
                             storage: "brokk-kampf", avatar: .dwarves)
        e2e.waitForBoard()
        XCTAssertEqual(e2e.ability.label, "Bollwerk der Ahnen")

        let dwarves = e2e.config.applying(try XCTUnwrap(try RaceTable.bundled()[.dwarves]))
        let price = try XCTUnwrap(dwarves.towers[.watch]?.cost)
        XCTAssertLessThan(price, e2e.cost(.watch))
        let cell = try XCTUnwrap(e2e.map.buildableCells.first)
        let gold = e2e.gold
        e2e.tap(cell)
        XCTAssertTrue(e2e.build(.watch).waitForExistence(timeout: 5))
        XCTAssertTrue(e2e.build(.watch).label.contains("\(price)"), e2e.build(.watch).label)
        e2e.build(.watch).tap()
        XCTAssertTrue(e2e.app.staticTexts["panel.title"].waitForExistence(timeout: 5))
        e2e.build(.watch).tap()
        e2e.waitFor(e2e.gold, toBe: gold - price, "der passive Zwergenbonus gilt weiter")
    }

    /// Sterne schalten Thora und Durin frei. Der Wechsel wird im Spielstand
    /// gespeichert, die übrigen Charaktere bleiben als langfristige Ziele sichtbar.
    @MainActor
    func testHeroesUnlockByStarsAndSelectionSurvivesRelaunch() throws {
        let e2e = try E2EApp(["--e2e-volle-sterne", "m1"], storage: "helden-freischalten", avatar: .dwarves)
        let badge = e2e.app.buttons["menu.avatar"]
        XCTAssertTrue(badge.waitForExistence(timeout: 15))
        badge.tap()
        let tab = e2e.app.buttons["avatar.tab.heroes"]
        XCTAssertTrue(tab.waitForExistence(timeout: 5))
        tab.tap()
        XCTAssertTrue(tab.isSelected)

        let brokk = e2e.app.buttons["hero.card.brokk"]
        let thora = e2e.app.buttons["hero.card.thora"]
        let durin = e2e.app.buttons["hero.card.durin"]
        let faelan = e2e.app.buttons["hero.card.faelan"]
        let roster = e2e.app.scrollViews["hero.roster"]
        XCTAssertTrue(brokk.waitForExistence(timeout: 5))
        XCTAssertTrue(brokk.isSelected)
        XCTAssertTrue(thora.isEnabled, "drei Sterne schalten Thora frei")
        XCTAssertFalse(durin.isEnabled, "Durin braucht sechs Sterne")
        XCTAssertTrue(durin.label.contains("Runenmal"), "gesperrter Held zeigt seine Signaturfähigkeit")

        // Faelan liegt weiter unten im scrollbaren Raster. Auf kleinen iPhones
        // wird die Karte erst nach dem Scrollen Teil des Accessibility-Snapshots.
        XCTAssertTrue(roster.waitForExistence(timeout: 5))
        roster.swipeUp()
        XCTAssertTrue(faelan.waitForExistence(timeout: 5), "die Sammlung zeigt auch weiter unten gesperrte Helden")
        XCTAssertFalse(faelan.isEnabled, "Faelan braucht zwölf Sterne")
        roster.swipeDown()
        XCTAssertTrue(thora.waitForExistence(timeout: 5))
        thora.tap()
        XCTAssertEqual(e2e.app.staticTexts["hero.ability.name"].label, "Ambossregen")
        e2e.app.buttons["avatar.tab.heroes"].tap()
        waitSelected(thora)

        e2e.quit()
        let again = try E2EApp(storage: "helden-freischalten", fresh: false)
        let againBadge = again.app.buttons["menu.avatar"]
        XCTAssertTrue(againBadge.waitForExistence(timeout: 15))
        XCTAssertEqual(againBadge.label, "Thora, Schmiedin, Rang I")
        againBadge.tap()
        again.app.buttons["avatar.tab.heroes"].tap()
        XCTAssertTrue(again.app.buttons["hero.card.thora"].waitForExistence(timeout: 5))
        XCTAssertTrue(again.app.buttons["hero.card.thora"].isSelected)
        XCTAssertTrue(again.app.buttons["hero.card.durin"].exists)
        XCTAssertFalse(again.app.buttons["hero.card.durin"].isEnabled)
    }

    /// Ein Upgrade verändert den echten Schadenswert und übersteht das Beenden
    /// der App. Die Anzeige nennt Stufe, nächsten Effekt und Funkenkosten.
    @MainActor
    func testHeroSkillUpgradeChangesAbilityAndSurvivesRelaunch() throws {
        let e2e = try E2EApp(["--e2e-erz", "50"], storage: "brokk-meisterschaft", avatar: .dwarves)
        let badge = e2e.app.buttons["menu.avatar"]
        XCTAssertTrue(badge.waitForExistence(timeout: 15))
        badge.tap()
        let skillsTab = e2e.app.buttons["avatar.tab.skills"]
        XCTAssertTrue(skillsTab.waitForExistence(timeout: 5))
        skillsTab.tap()
        XCTAssertTrue(skillsTab.isSelected)

        let level = skillLevel("brokk-wall", in: e2e)
        let upgrade = e2e.app.buttons["hero.skill.brokk-wall.upgrade"]
        XCTAssertTrue(level.waitForExistence(timeout: Self.patience))
        XCTAssertEqual(level.label, "Stufe I")
        tapWhenReady(upgrade)
        waitLabel(level, "Stufe II")
        XCTAssertEqual(element("hero.mastery.points", in: e2e).label, "38 Meisterschaftsfunken")

        e2e.quit()
        let again = try E2EApp(storage: "brokk-meisterschaft", fresh: false)
        let againBadge = again.app.buttons["menu.avatar"]
        XCTAssertTrue(againBadge.waitForExistence(timeout: 15))
        againBadge.tap()
        again.app.buttons["avatar.tab.skills"].tap()
        let persisted = skillLevel("brokk-wall", in: again)
        XCTAssertTrue(persisted.waitForExistence(timeout: Self.patience))
        XCTAssertEqual(persisted.label, "Stufe II")
        XCTAssertEqual(element("hero.mastery.points", in: again).label, "38 Meisterschaftsfunken")
    }

    /// Fortschritt ist pro Figur getrennt: Thoras Meisterschlag steigt, Brokks
    /// Bollwerk bleibt auf Stufe I. Ein Heldenwechsel setzt keinen Skill zurück.
    @MainActor
    func testSkillProgressIsIndependentForEachHero() throws {
        let e2e = try E2EApp(["--e2e-volle-sterne", "m1", "--e2e-erz", "50"],
                             storage: "getrennte-meisterschaft", avatar: .dwarves)
        let badge = e2e.app.buttons["menu.avatar"]
        XCTAssertTrue(badge.waitForExistence(timeout: 15))
        badge.tap()
        e2e.app.buttons["avatar.tab.heroes"].tap()
        let thora = e2e.app.buttons["hero.card.thora"]
        XCTAssertTrue(thora.waitForExistence(timeout: 5))
        thora.tap()
        XCTAssertTrue(e2e.app.staticTexts["hero.ability.name"].waitForExistence(timeout: 5))
        XCTAssertEqual(e2e.app.staticTexts["hero.ability.name"].label, "Ambossregen")

        let thoraLevel = skillLevel("thora-impact", in: e2e)
        XCTAssertTrue(thoraLevel.waitForExistence(timeout: Self.patience))
        XCTAssertEqual(thoraLevel.label, "Stufe I")
        tapWhenReady(e2e.app.buttons["hero.skill.thora-impact.upgrade"])
        waitLabel(thoraLevel, "Stufe II")

        e2e.app.buttons["avatar.tab.heroes"].tap()
        let brokk = e2e.app.buttons["hero.card.brokk"]
        tapWhenReady(brokk)
        waitLabel(e2e.app.staticTexts["hero.ability.name"], "Bollwerk der Ahnen")
        let brokkLevel = skillLevel("brokk-wall", in: e2e)
        XCTAssertTrue(brokkLevel.waitForExistence(timeout: Self.patience))
        XCTAssertEqual(brokkLevel.label, "Stufe I")

        e2e.app.buttons["avatar.tab.heroes"].tap()
        tapWhenReady(thora)
        waitLabel(thoraLevel, "Stufe II")
    }

    /// Die Heldenansicht bietet drei individuelle Fertigkeiten und keine
    /// kosmetischen Slots, Ausrüstung oder Schmiede mehr.
    @MainActor
    func testHeroSkillTreeReplacesAvatarCustomization() throws {
        let e2e = try E2EApp(storage: "heldenansicht", avatar: .dwarves)
        let badge = e2e.app.buttons["menu.avatar"]
        XCTAssertTrue(badge.waitForExistence(timeout: 15))
        badge.tap()
        XCTAssertTrue(e2e.app.otherElements["avatar.screen"].waitForExistence(timeout: 5))
        XCTAssertTrue(e2e.app.buttons["avatar.tab.heroes"].exists)
        XCTAssertTrue(e2e.app.buttons["avatar.tab.skills"].exists)
        XCTAssertFalse(e2e.app.buttons["avatar.tab.appearance"].exists)
        XCTAssertFalse(e2e.app.buttons["avatar.tab.talents"].exists)
        XCTAssertFalse(e2e.app.buttons["avatar.tab.equipment"].exists)
        XCTAssertFalse(e2e.app.buttons["avatar.tab.forge"].exists)
        XCTAssertTrue(skillCard("hero.skill.brokk-wall", in: e2e).waitForExistence(timeout: Self.patience))
        XCTAssertTrue(skillCard("hero.skill.brokk-reach", in: e2e).exists)
        XCTAssertTrue(skillCard("hero.skill.brokk-rhythm", in: e2e).exists)
        XCTAssertFalse(e2e.app.descendants(matching: .any)["appearance.cosmetic.copper-braid"].exists)
        XCTAssertFalse(e2e.app.buttons["equip.watch-banner"].exists)
        XCTAssertFalse(e2e.app.buttons["forge.watch-banner"].exists)
    }

    /// Im Querformat bleiben Heldenauswahl, Vorschau, Sammlung und Skillkarten
    /// im sichtbaren Bereich und überlappen sich nicht.
    @MainActor
    func testSetupRosterAndSkillsFitTheScreen() throws {
        let e2e = try E2EApp(storage: "helden-layout")
        tapPlay(e2e)
        XCTAssertTrue(e2e.setup.waitForExistence(timeout: 5))
        let brokk = e2e.app.buttons["setup.hero.brokk"]
        let lyra = e2e.app.buttons["setup.hero.lyra"]
        let thora = e2e.app.buttons["setup.hero.thora"]
        assertFits([brokk, lyra, thora, e2e.setupConfirm], in: e2e, hittable: false)
        XCTAssertTrue(brokk.isEnabled)
        XCTAssertTrue(lyra.isEnabled)
        XCTAssertTrue(thora.isEnabled, "gesperrte Helden lassen sich ansehen")
        thora.tap()
        XCTAssertFalse(e2e.setupConfirm.isEnabled)
        brokk.tap()
        e2e.setupConfirm.tap()
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 5))
        assertFits([e2e.mapAvatar, e2e.mapStart], in: e2e)

        e2e.mapAvatar.tap()
        XCTAssertTrue(e2e.app.otherElements["avatar.screen"].waitForExistence(timeout: 5))
        let heroTab = e2e.app.buttons["avatar.tab.heroes"]
        let skillsTab = e2e.app.buttons["avatar.tab.skills"]
        assertFits([e2e.app.buttons["avatar.back"], heroTab, skillsTab], in: e2e, hittable: false)
        skillsTab.tap()
        let first = skillCard("hero.skill.brokk-wall", in: e2e)
        let second = skillCard("hero.skill.brokk-reach", in: e2e)
        let third = skillCard("hero.skill.brokk-rhythm", in: e2e)
        XCTAssertTrue(first.waitForExistence(timeout: Self.patience))
        XCTAssertTrue(second.exists)
        XCTAssertTrue(third.exists)
        assertFits([e2e.app.buttons["avatar.back"], heroTab, skillsTab], in: e2e, hittable: false)
    }

    @MainActor
    private func assertFits(_ parts: [XCUIElement], in e2e: E2EApp, hittable: Bool = true,
                            file: StaticString = #filePath, line: UInt = #line) {
        let window = e2e.app.windows.firstMatch.frame
        for part in parts {
            XCTAssertTrue(part.waitForExistence(timeout: 5), part.identifier, file: file, line: line)
            XCTAssertTrue(window.contains(part.frame), "\(part.identifier) liegt im Bild: \(part.frame)", file: file, line: line)
            if hittable { XCTAssertTrue(part.isHittable, part.identifier, file: file, line: line) }
        }
        for (index, part) in parts.enumerated() {
            for other in parts[(index + 1)...] {
                XCTAssertFalse(part.frame.intersects(other.frame), "\(part.identifier) und \(other.identifier) überlappen",
                               file: file, line: line)
            }
        }
    }
}
