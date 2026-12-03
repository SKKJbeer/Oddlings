import OddlingsCore
import XCTest

/// Avatar-Aufbau (R-5, r-5-avatar.md): beim ersten „Spielen“ Volk, Porträt und
/// Name wählen, danach ist das Volk gesetzt, prägt jede Mission und übersteht
/// den Neustart der App.
final class AvatarE2ETests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    private func tapPlay(_ e2e: E2EApp) {
        let play = e2e.app.buttons["menu.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 15))
        play.tap()
    }

    @MainActor
    func testAvatarIsBuiltOnceAndSurvivesRelaunch() throws {
        let e2e = try E2EApp(["--e2e-erste-welle", E2EApp.wavesOnHold], storage: "avatar")
        XCTAssertFalse(e2e.app.buttons["menu.avatar"].exists, "vor dem Aufbau kein Avatarschild")
        tapPlay(e2e)
        XCTAssertTrue(e2e.setup.waitForExistence(timeout: 5), "ohne Avatar erst der Aufbau")
        XCTAssertFalse(e2e.mapStart.exists)
        XCTAssertFalse(e2e.setupConfirm.isEnabled, "erst ein Volk wählen")

        e2e.setupRace(.elves).tap()
        XCTAssertTrue(e2e.setupRace(.elves).isSelected)
        XCTAssertFalse(e2e.setupRace(.dwarves).isSelected)
        let suggested = e2e.setupName.placeholderValue ?? ""
        XCTAssertNotNil(Avatar.validName(suggested), "ein Vorschlag steht schon im Feld: \(suggested)")
        XCTAssertTrue(e2e.setupPortrait("elf-1").isSelected, "das erste Porträt des Volks ist vorgewählt")
        XCTAssertFalse(e2e.setupPortrait("dwarf-1").exists, "nur Porträts des gewählten Volks")
        XCTAssertTrue(e2e.setupConfirm.isEnabled)
        e2e.setupPortrait("elf-2").tap()
        XCTAssertTrue(e2e.setupPortrait("elf-2").isSelected)
        XCTAssertFalse(e2e.setupPortrait("elf-1").isSelected)

        // Nur Leerzeichen sind kein Name; Tippen ersetzt den Vorschlag ganz.
        e2e.setupName.tap()
        e2e.setupName.typeText("   ")
        XCTAssertFalse(e2e.setupConfirm.isEnabled, "nur Leerzeichen sind kein Name")
        e2e.setupName.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3) + "Lyra\n")
        XCTAssertEqual(e2e.setupName.value as? String, "Lyra")
        e2e.screenshot("6-avatar", in: self)
        e2e.setupConfirm.tap()

        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 5), "nach dem Aufbau die Karte")
        XCTAssertEqual(e2e.mapAvatar.label, "Lyra, Elfen, Rang I")
        XCTAssertTrue(e2e.raceDetail.contains("Mondmal"), e2e.raceDetail)
        XCTAssertFalse(e2e.app.buttons["map.race.dwarves"].exists, "auf der Tafel gibt es keine Volkswahl mehr")
        e2e.mapBack.tap()
        XCTAssertTrue(e2e.app.buttons["menu.avatar"].waitForExistence(timeout: 5),
                      "das Schild steht sofort im Hauptmenü")
        tapPlay(e2e)
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 5), "kein zweiter Aufbau")
        e2e.mapStart.tap()
        e2e.waitForBoard()
        XCTAssertTrue(e2e.ability.waitForExistence(timeout: 5))
        XCTAssertEqual(e2e.ability.label, "Mondmal")

        e2e.app.terminate()
        let again = try E2EApp(storage: "avatar", fresh: false)
        let badge = again.app.buttons["menu.avatar"]
        XCTAssertTrue(again.app.buttons["menu.play"].waitForExistence(timeout: 15))
        again.screenshot("7-hauptmenue-avatar", in: self)
        if !badge.waitForExistence(timeout: 5) { print(again.app.debugDescription) }
        XCTAssertTrue(badge.exists, "Avatarschild im Hauptmenü")
        XCTAssertEqual(badge.label, "Lyra, Elfen, Rang I")
        tapPlay(again)
        XCTAssertTrue(again.mapStart.waitForExistence(timeout: 5), "kein zweiter Aufbau")
        XCTAssertFalse(again.setup.exists)
        XCTAssertEqual(again.mapAvatar.label, "Lyra, Elfen, Rang I", "Name und Volk stehen im Spielstand")
    }

    /// D-062: Ein Zwerg zahlt für den Wachturm weniger, sichtbar im Ring und
    /// an der Kasse, und wirkt das Bollwerk.
    @MainActor
    func testDwarfAvatarGetsItsPriceAndAbility() throws {
        let e2e = try E2EApp(["--play", "--e2e-erste-welle", E2EApp.wavesOnHold, "--e2e-abklingzeit", E2EApp.abilityOnHold],
                             avatar: .dwarves)
        e2e.waitForBoard()
        let dwarves = e2e.config.applying(try XCTUnwrap(try RaceTable.bundled()[.dwarves]))
        let price = try XCTUnwrap(dwarves.towers[.watch]?.cost)
        XCTAssertLessThan(price, e2e.cost(.watch))
        let cell = try XCTUnwrap(e2e.map.buildableCells.first)
        let gold = e2e.gold
        e2e.tap(cell)
        XCTAssertTrue(e2e.build(.watch).waitForExistence(timeout: 5))
        XCTAssertTrue(e2e.build(.watch).label.contains("\(price)"), e2e.build(.watch).label)
        e2e.build(.watch).tap()
        // Vorschau abwarten wie in `E2EApp.build(_:at:)`, sonst geht das zweite Tippen verloren.
        XCTAssertTrue(e2e.app.staticTexts["panel.title"].waitForExistence(timeout: 5), "Vorschau erscheint")
        e2e.build(.watch).tap()
        e2e.waitFor(e2e.gold, toBe: gold - price, "der Zwergenpreis wird abgebucht")
        XCTAssertTrue(e2e.ability.waitForExistence(timeout: 5))
        XCTAssertEqual(e2e.ability.label, "Bollwerk")
        XCTAssertEqual(e2e.abilityState, "bereit")
        e2e.ability.tap()
        e2e.tap(e2e.map.path.position(at: e2e.map.path.length / 3))
        let charging = NSPredicate(format: "value BEGINSWITH %@", "lädt")
        expectation(for: charging, evaluatedWith: e2e.ability)
        waitForExpectations(timeout: 5)
    }

    /// R-6: Drei Sterne liegen schon (Testschalter), ein Sieg mit drei weiteren
    /// hebt auf Rang II. Das Schild meldet das neue Talent, das Avatar-Menü zeigt
    /// die freie und die gesperrten Reihen, die Wahl übersteht den Neustart, und
    /// nichts im Menü liegt übereinander.
    @MainActor
    func testRankUnlocksATalentThatSurvivesRelaunch() throws {
        let e2e = try E2EApp(["--e2e-zeitraffer", E2EApp.fastForward, "--e2e-mitspieler", "--e2e-volle-sterne", "m2"],
                             storage: "rang", avatar: .elves)
        let resume = e2e.app.buttons["menu.continue"]
        XCTAssertTrue(resume.waitForExistence(timeout: 15))
        XCTAssertEqual(e2e.app.buttons["menu.avatar"].label, "Test, Elfen, Rang I")
        resume.tap()
        e2e.waitForBoard()
        XCTAssertTrue(e2e.result.waitForExistence(timeout: 180), "Mission endet")
        XCTAssertEqual(e2e.result.label, "Sieg")
        e2e.app.buttons["result.back"].tap()
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 5))
        guard e2e.nodeState("m1").hasPrefix("gewonnen, 3") else {
            // Der Mitspieler gewinnt Mission 1 bisher immer ohne Verlust; ohne
            // drei Sterne gäbe es hier keinen neuen Rang zu prüfen.
            return XCTFail("drei Sterne erwartet: \(e2e.nodeState("m1"))")
        }
        XCTAssertEqual(e2e.mapAvatar.label, "Test, Elfen, Rang II")
        XCTAssertEqual(e2e.mapAvatar.value as? String, "Neues Talent")

        e2e.mapAvatar.tap()
        let screen = e2e.app.otherElements["avatar.screen"]
        XCTAssertTrue(screen.waitForExistence(timeout: 5))
        XCTAssertEqual(e2e.app.staticTexts["avatar.rank"].label, "Elfen · Rang II")
        XCTAssertEqual(e2e.app.staticTexts["avatar.progress"].label, "6 von 12 Sternen bis Rang III")
        let first = e2e.app.buttons["talent.0.a"], second = e2e.app.buttons["talent.0.b"]
        XCTAssertTrue(first.isSelected, "eine neue Reihe steht auf A")
        XCTAssertFalse(second.isSelected)
        for row in 1...3 {
            XCTAssertTrue(e2e.app.descendants(matching: .any)["talent.\(row).locked"].exists, "Reihe \(row + 1) ist gesperrt")
        }
        XCTAssertFalse(e2e.app.buttons["talent.1.a"].isEnabled)
        e2e.screenshot("8-avatarmenue", in: self)
        assertFits([e2e.app.buttons["avatar.back"], e2e.app.staticTexts["avatar.rank"],
                    e2e.app.staticTexts["avatar.progress"], first, second,
                    e2e.app.buttons["talent.1.a"], e2e.app.buttons["talent.1.b"]],
                   in: e2e, hittable: false)
        second.tap()
        // Die Auswahl kommt einen Lauf der Oberfläche nach dem Tippen an; sofort
        // gelesen, stand sie in einem CI-Lauf noch auf A (0.53.0).
        expectation(for: NSPredicate(format: "isSelected == true"), evaluatedWith: second)
        waitForExpectations(timeout: 5)
        XCTAssertFalse(first.isSelected)
        e2e.app.buttons["avatar.back"].tap()
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 5), "zurück zur Karte")
        XCTAssertNotEqual(e2e.mapAvatar.value as? String, "Neues Talent", "einmal angesehen, kein Hinweis mehr")

        e2e.app.terminate()
        let again = try E2EApp(storage: "rang", fresh: false)
        let badge = again.app.buttons["menu.avatar"]
        XCTAssertTrue(badge.waitForExistence(timeout: 15))
        XCTAssertEqual(badge.label, "Test, Elfen, Rang II")
        badge.tap()
        XCTAssertTrue(again.app.otherElements["avatar.screen"].waitForExistence(timeout: 5))
        XCTAssertTrue(again.app.buttons["talent.0.b"].isSelected, "die Wahl steht im Spielstand")
        again.app.buttons["avatar.back"].tap()
        XCTAssertTrue(badge.waitForExistence(timeout: 5), "zurück ins Hauptmenü")
    }

    /// R-7a: Drei Sterne in Mission 1 (Testschalter) geben drei Stücke. Der
    /// Reiter „Ausrüstung“ zeigt alle Plätze, gesperrte Stücke mit ihrer Herkunft,
    /// Anlegen und Ablegen per Tippen, und die Belegung übersteht den Neustart.
    @MainActor
    func testEquipmentIsChosenInTheAvatarMenuAndSurvivesRelaunch() throws {
        let e2e = try E2EApp(["--e2e-volle-sterne", "m1"], storage: "ausruestung", avatar: .dwarves)
        let badge = e2e.app.buttons["menu.avatar"]
        XCTAssertTrue(badge.waitForExistence(timeout: 15))
        badge.tap()
        XCTAssertTrue(e2e.app.otherElements["avatar.screen"].waitForExistence(timeout: 5))
        let tab = e2e.app.buttons["avatar.tab.equipment"]
        XCTAssertFalse(tab.isSelected, "die Talente liegen vorn")
        tab.tap()
        XCTAssertTrue(tab.isSelected)
        let watch = e2e.app.buttons["equip.watch-banner"], storm = e2e.app.buttons["equip.storm-banner"]
        let amulet = e2e.app.buttons["equip.swift-amulet"], seal = e2e.app.buttons["equip.purse-seal"]
        XCTAssertTrue(watch.waitForExistence(timeout: 5))
        XCTAssertTrue(watch.isEnabled, "drei Sterne in Mission 1 geben das Wachbanner")
        XCTAssertFalse(watch.isSelected, "angelegt wird von Hand")
        XCTAssertTrue(watch.label.contains("Reichweite"), watch.label)
        XCTAssertFalse(storm.isEnabled, "das Sturmbanner braucht mehr Sterne")
        XCTAssertTrue(amulet.isEnabled, "drei Sterne geben auch das Amulett")
        XCTAssertTrue(storm.label.contains("9 ★"), storm.label)
        watch.tap()
        XCTAssertTrue(watch.isSelected)
        seal.tap()
        XCTAssertTrue(seal.isSelected)
        seal.tap()
        XCTAssertFalse(seal.isSelected, "nochmal tippen legt ab")
        e2e.screenshot("9-ausruestung", in: self)
        assertFits([e2e.app.buttons["avatar.back"], e2e.app.buttons["avatar.tab.talents"], tab,
                    e2e.app.staticTexts["equip.slot.banner"], watch, storm],
                   in: e2e, hittable: false)
        e2e.app.buttons["avatar.back"].tap()

        e2e.app.terminate()
        let again = try E2EApp(storage: "ausruestung", fresh: false)
        let againBadge = again.app.buttons["menu.avatar"]
        XCTAssertTrue(againBadge.waitForExistence(timeout: 15))
        againBadge.tap()
        again.app.buttons["avatar.tab.equipment"].tap()
        XCTAssertTrue(again.app.buttons["equip.watch-banner"].waitForExistence(timeout: 5))
        XCTAssertTrue(again.app.buttons["equip.watch-banner"].isSelected, "die Belegung steht im Spielstand")
        XCTAssertFalse(again.app.buttons["equip.purse-seal"].isSelected)
    }

    /// R-7b: Mit Erz aus dem Testschalter verbessert der Reiter „Schmiede“ ein
    /// Stück. Der Knopf nennt den Preis, ist ohne genug Erz gesperrt, und Stufe
    /// und Bestand überstehen den Neustart.
    @MainActor
    func testForgeUpgradesAPieceThatSurvivesRelaunch() throws {
        let e2e = try E2EApp(["--e2e-volle-sterne", "m1", "--e2e-erz", "30"], storage: "schmiede", avatar: .dwarves)
        let badge = e2e.app.buttons["menu.avatar"]
        XCTAssertTrue(badge.waitForExistence(timeout: 15))
        badge.tap()
        let tab = e2e.app.buttons["avatar.tab.forge"]
        XCTAssertTrue(tab.waitForExistence(timeout: 5))
        tab.tap()
        XCTAssertTrue(tab.isSelected)
        let ore = element("forge.ore", in: e2e)
        XCTAssertTrue(ore.waitForExistence(timeout: 5))
        XCTAssertTrue(ore.label.contains("30 Erz"), ore.label)
        let watch = e2e.app.buttons["forge.watch-banner"]
        XCTAssertTrue(watch.waitForExistence(timeout: 5))
        XCTAssertFalse(e2e.app.buttons["forge.storm-banner"].exists, "nur erhaltene Stücke stehen in der Schmiede")
        XCTAssertTrue(watch.label.contains("Stufe II"), watch.label)
        XCTAssertTrue(watch.label.contains("20 Erz"), watch.label)
        XCTAssertTrue(watch.isEnabled)
        let level = element("forge.watch-banner.level", in: e2e)
        XCTAssertEqual(level.label, "Stufe I")
        watch.tap()
        XCTAssertTrue(ore.label.contains("10 Erz"), ore.label)
        XCTAssertEqual(level.label, "Stufe II")
        XCTAssertTrue(watch.label.contains("Stufe III"), watch.label)
        XCTAssertFalse(watch.isEnabled, "für Stufe III reicht das Erz nicht")
        e2e.screenshot("10-schmiede", in: self)
        assertFits([e2e.app.buttons["avatar.back"], e2e.app.buttons["avatar.tab.talents"], tab, ore, watch],
                   in: e2e, hittable: false)

        e2e.app.terminate()
        let again = try E2EApp(storage: "schmiede", fresh: false)
        let againBadge = again.app.buttons["menu.avatar"]
        XCTAssertTrue(againBadge.waitForExistence(timeout: 15))
        againBadge.tap()
        again.app.buttons["avatar.tab.forge"].tap()
        let againLevel = element("forge.watch-banner.level", in: again)
        XCTAssertTrue(againLevel.waitForExistence(timeout: 5))
        XCTAssertEqual(againLevel.label, "Stufe II", "die Stufe steht im Spielstand")
        XCTAssertTrue(element("forge.ore", in: again).label.contains("10 Erz"), "der Bestand auch")
        again.app.buttons["avatar.tab.equipment"].tap()
        let banner = again.app.buttons["equip.watch-banner"]
        XCTAssertTrue(banner.waitForExistence(timeout: 5))
        XCTAssertTrue(banner.label.contains("+3"), "die Ausrüstung zeigt den Bonus der Stufe: \(banner.label)")
    }

    /// Die Garderobe wechselt nur das Porträt des gewählten Volks und speichert es.
    @MainActor
    func testAppearanceChangesPortraitAndSurvivesRelaunch() throws {
        let e2e = try E2EApp(storage: "erscheinung", avatar: .dwarves)
        let badge = e2e.app.buttons["menu.avatar"]
        XCTAssertTrue(badge.waitForExistence(timeout: 15))
        badge.tap()
        XCTAssertTrue(e2e.app.otherElements["avatar.screen"].waitForExistence(timeout: 5))
        let appearance = e2e.app.buttons["avatar.tab.appearance"]
        XCTAssertTrue(appearance.waitForExistence(timeout: 5))
        appearance.tap()
        let first = e2e.app.buttons["appearance.portrait.dwarf-1"]
        let second = e2e.app.buttons["appearance.portrait.dwarf-2"]
        let third = e2e.app.buttons["appearance.portrait.dwarf-3"]
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        XCTAssertTrue(first.isSelected)
        XCTAssertTrue(second.exists)
        XCTAssertTrue(third.exists)
        XCTAssertFalse(e2e.app.buttons["appearance.portrait.elf-1"].exists, "nur Porträts des gewählten Volks")
        second.tap()
        XCTAssertTrue(second.isSelected)
        XCTAssertFalse(first.isSelected)

        let starterHair = e2e.app.buttons["appearance.cosmetic.copper-braid"]
        let lockedCirclet = e2e.app.buttons["appearance.cosmetic.iron-circlet"]
        XCTAssertTrue(starterHair.waitForExistence(timeout: 5))
        XCTAssertTrue(lockedCirclet.exists)
        XCTAssertFalse(lockedCirclet.isEnabled, "gesperrte Kosmetik ist nicht anlegbar")
        starterHair.tap()
        XCTAssertTrue(starterHair.isSelected, "die gewählte Frisur wird hervorgehoben")
        e2e.screenshot("11-avatar-erscheinung", in: self)
        e2e.app.buttons["avatar.back"].tap()

        e2e.app.terminate()
        let again = try E2EApp(storage: "erscheinung", fresh: false)
        let againBadge = again.app.buttons["menu.avatar"]
        XCTAssertTrue(againBadge.waitForExistence(timeout: 15))
        againBadge.tap()
        again.app.buttons["avatar.tab.appearance"].tap()
        XCTAssertTrue(again.app.buttons["appearance.portrait.dwarf-2"].waitForExistence(timeout: 5))
        XCTAssertTrue(again.app.buttons["appearance.portrait.dwarf-2"].isSelected,
                      "die Porträtwahl steht im Spielstand")
    }

    /// Ein Text kann je nach Gestaltung als Text oder als Gruppe ankommen.
    private func element(_ id: String, in e2e: E2EApp) -> XCUIElement {
        e2e.app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Im Querformat ist wenig Platz: Im Aufbau und auf der Tafel mit Avatar darf
    /// nichts übereinander liegen oder aus dem Bild ragen.
    @MainActor
    func testSetupAndPanelFitTheScreen() throws {
        let e2e = try E2EApp(storage: "passt")
        tapPlay(e2e)
        XCTAssertTrue(e2e.setup.waitForExistence(timeout: 5))
        e2e.setupRace(.dwarves).tap()
        assertFits([e2e.setupRace(.dwarves), e2e.setupRace(.elves), e2e.setupPortrait("dwarf-1"),
                    e2e.setupPortrait("dwarf-2"), e2e.setupPortrait("dwarf-3"), e2e.setupName,
                    e2e.app.buttons["setup.name.suggest"], e2e.setupConfirm], in: e2e)
        e2e.setupConfirm.tap()
        XCTAssertTrue(e2e.mapStart.waitForExistence(timeout: 5))
        assertFits([e2e.app.staticTexts["map.panel.kind"], e2e.app.staticTexts["map.panel.title"], e2e.mapAvatar, e2e.app.staticTexts["map.race.detail"],
                    e2e.app.staticTexts["map.panel.status"], e2e.mapStart], in: e2e)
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
