import Foundation

/// Eine verletzte Regel, mit dem Ort in der Datei. Der Ort ist der Sinn der
/// Sache: Wer Balancewerte ändert, soll nicht raten müssen, welche Zahl es war.
public struct ConfigIssue: Hashable, Sendable, CustomStringConvertible {
    public var field: String
    public var rule: Rule

    public enum Rule: Hashable, Sendable {
        case mustBePositive
        case wrongCount
        case missingHero
        case heroIdentityMismatch
        case wrongSkillCount
        case wrongLevelCount
        case mustNotBeNegative
        case mustBeFraction            // in (0, 1]
        case mustBeRate                // in [0, 1]
        case mustExceedOne             // > 1, ein Schadensfaktor, der etwas bewirkt
        case missingTower
        case missingEnemy
        case missingChainValues
        case missingSlowValues
        case pathTooShort
        case noWaves
        case emptyWave
        case starsOutOfOrder           // 0 < two ≤ three ≤ fortressLives
        case delayNotBelowCooldown
        case durationAboveCooldown
        case mustBeAboveOne
        case missingAbilityValue
        case missingRace
        case ranksOutOfOrder           // 0 < erste Schwelle < zweite < …
        case talentRowsDontMatchRanks  // eine Talentreihe je Rang über I
        case fieldNotInAbility         // Spielart skaliert ein Feld, das die Fähigkeit nicht hat
        case invalidID                 // Kleinbuchstaben, Ziffern, Bindestrich
        case duplicateID
        case unknownMission
        case starsAboveMaximum         // mehr Sterne, als eine Mission vergibt
        case fieldNotInSlot            // Stück verschiebt ein Feld eines anderen Platzes
        case noBonus
        case emptySlot
        case levelNotStronger          // höhere Stufe ist nicht besser als die vorige
        case levelFieldsDiffer         // Stufe verschiebt andere Felder als Stufe I
        case levelWithoutCost          // Stufe, für die die Schmiede keinen Preis kennt
        case bankNotATower             // Bank gehört in den Abschnitt `bank`, nicht in `towers`
        case strategyNeedsBank         // Bauweise nennt `bank`, die Mission hat keine
        case upgradeNeedsCombatTower   // Aufwertung nur für Kampftürme
        case emptyUpgrade              // Aufwertung ohne einen einzigen Faktor
        case statNotInTower            // Faktor auf einen Wert, den der Turm nicht hat
        case strategyNeedsUpgrades     // Bauweise wertet auf, die Mission bietet es nicht an
        case armorNeedsBothValues      // Rüstung braucht armor und armorMinShare zusammen
        case specializationNeedsUpgrade  // Stufe 3 ohne Stufe 2 für diesen Turm
        case emptySpecialization       // Spezialisierung ohne jede Wirkung
        case strategyNeedsSpecialization // Bauweise spezialisiert, die Mission bietet es nicht an
        case bossSummonsBoss           // ein Boss darf keinen Boss rufen
        case splitIntoInvalid          // Zerfall nur in eine Art der Mission, die selbst nicht zerfällt und kein Boss ist
        case bossSplits                // ein Boss zerfällt nicht
        case shieldArcOutOfRange       // Schildwinkel über 0° bis höchstens 180° (D-391)
        case flyerCannotCarryShield    // ein Flieger trägt keinen Schild (D-392)
        case tooManyBossesInWave       // höchstens ein Boss je Welle
        case noZones                   // `zones` vorhanden, aber leer: dann gäbe es keinen Bauplatz
        case zoneOutsideMap            // Rechteck ragt über den Kartenrand
        case zoneOnPath                // Zelle der Insel liegt näher am Weg als minDistanceFromPath
        case zonesOverlap              // eine Zelle gehört zu zwei Inseln
        case mustBeAtLeastOne          // Geländefaktor, der nie schwächer macht
        case terrainMissing            // Anhöhe oder Furt in der Karte ohne Werte in `terrain`
        case terrainUnused             // Werte in `terrain` ohne Anhöhe oder Furt in der Karte
        case heightTooLarge            // Anhöhe größer als `terrain.height.maxCells`
        case fordOffPath               // Furt berührt den Weg nicht, wirkt also nie
        case snowdriftOffPath          // Schneewehe berührt keinen Bodenweg (D-383)
        case cliffTooLarge             // Klippe größer als `terrain.cliff.maxCells`
        case airRangeBelowGround       // Klippe trifft Flieger schwächer als den Boden (D-384)
        case avalancheNeedsGround      // Lawine sperrt oder leitet auf einen Weg, der kein Bodenweg ist (D-410)
        case avalancheNoFork           // gesperrter Weg und Umweg beginnen nicht gleich (D-412)
        case avalancheOffFork          // Schneebrett liegt nicht gleich hinter der Gabel auf dem gesperrten Weg (D-412)
        case avalancheBlocksDetour     // Schneebrett berührt auch den Umweg (D-412)
        case avalancheWaveOutside      // Welle der Lawine gibt es nicht (D-411)
        case groupOnBlockedPath        // Gruppe nimmt ab der Lawine den gesperrten Weg (D-413)
        case tunnelNeedsGround         // Stollen auf einem Weg, der kein Bodenweg ist (D-422)
        case tunnelTooShort            // Stollen kürzer als terrain.tunnel.minLength (D-422)
        case tunnelOutside             // Stollen beginnt vor Feld 1 oder endet zu nah am Tor (D-422)
        case tunnelsOverlap            // zwei Stollen eines Wegs überlappen (D-422)
        case rolesIncomplete           // manche Wellen mit Rolle, manche ohne
        case roleOutOfPlace            // erste nicht Einführung, letzte nicht Finale, Einführung/Finale woanders
        case needsOnePeak              // nicht genau eine Spitze vor dem Finale
        case pathsEndApart             // ein weiterer Weg endet nicht an der Festung von Weg 0 (A-9)
        case unknownPath               // Gruppe nennt einen Weg, den die Karte nicht hat
        case pathNotFinite             // Wegpunkt ist keine endliche Zahl
        case pathUnused                // Weg, auf dem nie ein Gegner kommt
        case tooFewTowers              // weniger als zwei Kampftürme: keine Mischung möglich (Säule 1)
        case rewardNeedsRule           // kein Kopfgeld ohne `emptyPurse`, Kopfgeld trotz `emptyPurse`
        case emptyPurseNeedsBank       // ohne Kopfgeld und ohne Bank gäbe es nach dem Start kein Gold
        case flyerOnGround             // Flieger auf einem Bodenweg (D-361)
        case walkerInAir               // Bodengegner auf einer Fluglinie (D-361)
        case noAirDefense              // Flieger in der Mission, aber kein Turm mit hitsAir (D-362)
        case flyerCannotSplitOrLead    // Flieger zerfällt, ist Boss oder entsteht aus einem Zerfall (D-361)
        case badFortressSkin           // Gestalt der Torburg nicht aus Kleinbuchstaben (D-372)
        case unknownMatchup            // Konterfaktor für etwas, das weder Turm noch Spezialisierung ist (D-443)
        case matchupOutOfRange         // Konterfaktor außerhalb 0 bis 3 (D-441)
        case needsTwoAnswers           // weniger als zwei Kampftürme treffen diesen Bodengegner (D-441)
    }

    public init(field: String, rule: Rule) {
        self.field = field
        self.rule = rule
    }

    public var description: String {
        switch rule {
        case .mustBePositive: "\(field) muss größer als 0 sein"
        case .mustNotBeNegative: "\(field) darf nicht negativ sein"
        case .mustBeFraction: "\(field) muss größer als 0 und höchstens 1 sein"
        case .mustExceedOne: "\(field) muss größer als 1 sein"
        case .mustBeRate: "\(field) muss zwischen 0 und 1 liegen"
        case .missingTower: "\(field) fehlt"
        case .missingEnemy: "\(field) verweist auf einen Gegner ohne Werte"
        case .missingChainValues: "\(field) braucht chainJumps, chainRadius und chainFalloff"
        case .missingSlowValues: "\(field) braucht slowFactor und slowDuration"
        case .pathTooShort: "\(field) braucht mindestens zwei Punkte"
        case .noWaves: "\(field) braucht mindestens eine Welle"
        case .emptyWave: "\(field) braucht mindestens eine Gruppe"
        case .delayNotBelowCooldown: "\(field) muss kleiner als cooldown sein"
        case .durationAboveCooldown: "\(field) darf nicht länger als cooldown sein"
        case .mustBeAboveOne: "\(field) muss größer als 1 sein"
        case .missingAbilityValue: "\(field) fehlt, die Art der Fähigkeit braucht es"
        case .missingRace: "\(field) fehlt"
        case .ranksOutOfOrder: "\(field) braucht steigende Schwellen größer als 0"
        case .talentRowsDontMatchRanks: "\(field) braucht genau eine Reihe je Rang über I"
        case .fieldNotInAbility: "\(field) gibt es bei dieser Fähigkeit nicht"
        case .tooFewTowers: "\(field) braucht mindestens zwei Kampftürme"
        case .rewardNeedsRule: "\(field): Gegner ohne Gold nur mit specialRule emptyPurse, dann alle"
        case .emptyPurseNeedsBank: "\(field) emptyPurse braucht eine Bank"
        case .bankNotATower: "\(field) gehört in den Abschnitt bank"
        case .strategyNeedsBank: "\(field) nennt bank, die Mission hat keine"
        case .upgradeNeedsCombatTower: "\(field) gibt es nur für watch, lightning und spore"
        case .emptyUpgrade: "\(field) braucht mindestens einen Faktor in scale"
        case .statNotInTower: "\(field) gibt es bei diesem Turm nicht"
        case .strategyNeedsUpgrades: "\(field) wertet auf, die Mission hat dafür keine Werte"
        case .armorNeedsBothValues: "\(field) braucht armor und armorMinShare zusammen"
        case .specializationNeedsUpgrade: "\(field) braucht eine Aufwertung auf Stufe 2 für diesen Turm"
        case .emptySpecialization: "\(field) braucht scale, targets, extraJumps, keepsDamageOnSlowed, vulnerableFactor, hitsAir oder piercesArmor"
        case .strategyNeedsSpecialization: "\(field) spezialisiert, die Mission bietet es nicht an"
        case .bossSummonsBoss: "\(field) ruft einen Boss oder einen Gegner ohne Werte"
        case .splitIntoInvalid: "\(field) zerfällt in einen Gegner ohne Werte, einen Boss oder einen, der selbst zerfällt"
        case .bossSplits: "\(field) ist ein Boss und darf nicht zerfallen"
        case .shieldArcOutOfRange: "\(field) muss größer als 0 und höchstens 180 Grad sein"
        case .flyerCannotCarryShield: "\(field) fliegt und kann keinen Schild tragen"
        case .tooManyBossesInWave: "\(field) hat mehr als einen Boss"
        case .noZones: "\(field) braucht mindestens eine Insel, sonst gibt es keinen Bauplatz"
        case .zoneOutsideMap: "\(field) ragt über den Rand der Karte"
        case .zoneOnPath: "\(field) liegt zu nah am Weg"
        case .zonesOverlap: "\(field) überschneidet eine andere Insel"
        case .mustBeAtLeastOne: "\(field) muss mindestens 1 sein"
        case .terrainMissing: "\(field) braucht Werte in terrain"
        case .terrainUnused: "\(field) hat kein Gelände dieser Art in der Karte"
        case .heightTooLarge: "\(field) ist größer als terrain.height.maxCells"
        case .fordOffPath: "\(field) berührt den Weg nicht"
        case .snowdriftOffPath: "\(field) berührt keinen Bodenweg"
        case .cliffTooLarge: "\(field) ist größer als terrain.cliff.maxCells"
        case .airRangeBelowGround: "\(field) ist kleiner als terrain.cliff.rangeFactor"
        case .avalancheNeedsGround: "\(field) muss ein Bodenweg sein"
        case .avalancheNoFork: "\(field): gesperrter Weg und Umweg beginnen nicht gleich"
        case .avalancheOffFork: "\(field) liegt nicht gleich hinter der Gabel auf dem gesperrten Weg"
        case .avalancheBlocksDetour: "\(field) berührt auch den Umweg"
        case .avalancheWaveOutside: "\(field) nennt eine Welle, die es nicht gibt"
        case .groupOnBlockedPath: "\(field) nimmt nach der Lawine den verschütteten Weg"
        case .tunnelNeedsGround: "\(field) muss auf einem Bodenweg liegen"
        case .tunnelTooShort: "\(field) ist kürzer als die Mindestlänge eines Stollens"
        case .tunnelOutside: "\(field) muss hinter dem Eingang beginnen und genug Raum vor dem Tor lassen"
        case .tunnelsOverlap: "\(field) überlappt einen anderen Stollen desselben Wegs"
        case .rolesIncomplete: "\(field) braucht eine Rolle, wenn eine andere Welle eine hat"
        case .roleOutOfPlace: "\(field) hat eine Rolle, die hier nicht stehen darf (erste intro, letzte finale)"
        case .pathsEndApart: "\(field) endet nicht an der Festung wie map.path"
        case .unknownPath: "\(field) nennt einen Weg, den map.paths nicht hat"
        case .pathNotFinite: "\(field) hat einen Punkt, der keine endliche Zahl ist"
        case .pathUnused: "\(field): auf diesem Weg kommt kein Gegner"
        case .unknownMatchup: "\(field) ist weder ein Kampfturm noch eine Spezialisierung"
        case .matchupOutOfRange: "\(field) muss zwischen 0 und 3 liegen"
        case .needsTwoAnswers: "\(field) wird von weniger als zwei Kampftürmen getroffen"
        case .flyerOnGround: "\(field) schickt einen Flieger auf einen Bodenweg"
        case .walkerInAir: "\(field) schickt einen Bodengegner auf eine Fluglinie"
        case .noAirDefense: "\(field): Flieger kommen, aber kein Turm hat hitsAir"
        case .badFortressSkin: "\(field) darf nur Kleinbuchstaben enthalten, 1 bis 16"
        case .flyerCannotSplitOrLead: "\(field): ein Flieger zerfällt nicht, ist kein Boss und entsteht nicht aus einem Zerfall"
        case .needsOnePeak: "\(field) braucht genau eine Welle mit Rolle peak vor dem Finale"
        case .starsOutOfOrder: "\(field) braucht 0 < two ≤ three ≤ fortressLives"
        case .invalidID: "\(field) darf nur Kleinbuchstaben, Ziffern und Bindestriche enthalten"
        case .duplicateID: "\(field) ist doppelt vergeben"
        case .unknownMission: "\(field) nennt eine Mission, die es in der Region nicht gibt"
        case .starsAboveMaximum: "\(field) ist mehr, als eine Mission an Sternen vergibt"
        case .fieldNotInSlot: "\(field) gehört zu einem anderen Platz"
        case .noBonus: "\(field) braucht mindestens einen Bonus"
        case .emptySlot: "\(field) braucht mindestens ein Stück"
        case .levelNotStronger: "\(field) muss stärker sein als die Stufe davor"
        case .levelFieldsDiffer: "\(field) muss dieselben Felder verschieben wie Stufe I"
        case .levelWithoutCost: "\(field) hat mehr Stufen, als die Schmiede Preise kennt"
        case .wrongCount: "\(field) hat eine falsche Anzahl Einträge"
        case .missingHero: "\(field) fehlt oder ist doppelt"
        case .heroIdentityMismatch: "\(field) widerspricht der festen Heldenidentität"
        case .wrongSkillCount: "\(field) braucht genau drei Fertigkeiten"
        case .wrongLevelCount: "\(field) braucht genau vier Verbesserungsstufen"
        }
    }
}

extension AbilityConfig {
    /// Die Felder, die `kind` braucht, und keine Grenze mehr: Ein überzähliges
    /// Feld schadet nicht, ein fehlendes hielte die Simulation an einer Stelle an,
    /// die niemand sucht.
    public func issues(field prefix: String) -> [ConfigIssue] {
        var found: [ConfigIssue] = []
        func required(_ value: Double?, _ name: String, _ check: (Double) -> ConfigIssue.Rule?) {
            let field = "\(prefix).\(name)"
            guard let value else { return found.append(.init(field: field, rule: .missingAbilityValue)) }
            if let rule = check(value) { found.append(.init(field: field, rule: rule)) }
        }
        let positive: (Double) -> ConfigIssue.Rule? = { $0 > 0 ? nil : .mustBePositive }
        let nonNegative: (Double) -> ConfigIssue.Rule? = { $0 >= 0 ? nil : .mustNotBeNegative }
        // Sonst läge die Wirkung nach der nächsten Bereitschaft, und ein zweiter
        // Wurf überschriebe den ersten, bevor er trifft.
        let beforeCooldown: (Double) -> ConfigIssue.Rule? = { [cooldown] value in
            !(value >= 0) ? .mustNotBeNegative : (value < cooldown ? nil : .delayNotBelowCooldown)
        }

        if !(cooldown > 0) { found.append(.init(field: "\(prefix).cooldown", rule: .mustBePositive)) }
        if !(snapDistance >= 0) { found.append(.init(field: "\(prefix).snapDistance", rule: .mustNotBeNegative)) }
        switch kind {
        case .stoneRain:
            required(radius, "radius", positive)
            required(damage, "damage", nonNegative)
            required(delay, "delay", beforeCooldown)
            required(stunDuration, "stunDuration", nonNegative)
        case .bulwark:
            // Eine Mauer zur Zeit: Die nächste darf erst stehen, wenn die alte fällt.
            required(duration, "duration") { [cooldown] value in
                !(value > 0) ? .mustBePositive : (value <= cooldown ? nil : .durationAboveCooldown)
            }
        case .moonMark:
            required(radius, "radius", positive)
            required(delay, "delay", beforeCooldown)
            required(duration, "duration", positive)
            required(damageFactor, "damageFactor") { $0 > 1 ? nil : .mustBeAboveOne }
        }
        return found
    }
}

public enum ConfigError: Error, Equatable, CustomStringConvertible {
    case resourceMissing(String)
    case unreadable(String)
    case invalid([ConfigIssue])

    public var description: String {
        switch self {
        case .resourceMissing(let name): "Konfiguration \(name) nicht gefunden"
        case .unreadable(let reason): "Konfiguration nicht lesbar: \(reason)"
        case .invalid(let issues): issues.map(\.description).joined(separator: "\n")
        }
    }
}

extension BalanceConfig {
    /// Alle Verstöße auf einmal statt nur des ersten: Eine Balancerunde ändert
    /// oft mehrere Werte, und jeder Fehler einzeln wäre ein Lauf je Zahl.
    public func issues() -> [ConfigIssue] {
        var found: [ConfigIssue] = []
        func positive(_ value: Double, _ field: String) {
            if !(value > 0) { found.append(.init(field: field, rule: .mustBePositive)) }
        }
        func nonNegative(_ value: Double, _ field: String) {
            if !(value >= 0) { found.append(.init(field: field, rule: .mustNotBeNegative)) }
        }
        func fraction(_ value: Double, _ field: String) {
            if !(value > 0 && value <= 1) { found.append(.init(field: field, rule: .mustBeFraction)) }
        }

        positive(Double(simulation.ticksPerSecond), "simulation.ticksPerSecond")

        positive(Double(mission.fortressLives), "mission.fortressLives")
        nonNegative(Double(mission.startGold), "mission.startGold")
        nonNegative(mission.firstWaveDelay, "mission.firstWaveDelay")
        nonNegative(mission.timeBetweenWaves, "mission.timeBetweenWaves")
        if let bonus = mission.earlyCallBonus { nonNegative(bonus, "mission.earlyCallBonus") }
        if !(mission.sellRefundRate >= 0 && mission.sellRefundRate <= 1) {
            found.append(.init(field: "mission.sellRefundRate", rule: .mustBeRate))
        }
        // Ohne gültige Leben wäre jede Sterngrenze falsch; das meldet schon die
        // Zeile darüber, ein zweiter Fehler für dieselbe Zahl hülfe niemandem.
        if let stars = mission.stars, mission.fortressLives > 0,
           !(stars.two > 0 && stars.two <= stars.three && stars.three <= mission.fortressLives) {
            found.append(.init(field: "mission.stars", rule: .starsOutOfOrder))
        }

        positive(Double(map.width), "map.width")
        positive(Double(map.height), "map.height")
        nonNegative(map.minDistanceFromPath, "map.minDistanceFromPath")
        if map.path.count < 2 { found.append(.init(field: "map.path", rule: .pathTooShort)) }
        found += pathIssues()
        found += zoneIssues()
        found += terrainIssues()
        found += veteranIssues()
        found += waveRoleIssues()

        if towers[.bank] != nil { found.append(.init(field: "towers.bank", rule: .bankNotATower)) }
        // Ein Kampfturm darf nur fehlen, wenn die Sonderregel es sagt (D-320);
        // zwei bleiben immer, sonst gewinnt keine Mischung (Säule 1).
        let present = TowerKind.combat.filter { towers[$0] != nil }
        if present.count < 2 { found.append(.init(field: "towers", rule: .tooFewTowers)) }
        let rewards = EnemyKind.allCases.compactMap { enemies[$0]?.reward }
        let purse = mission.specialRule == .emptyPurse
        if !rewards.isEmpty, purse ? rewards.contains { $0 != 0 } : rewards.contains(0) {
            found.append(.init(field: "enemies.reward", rule: .rewardNeedsRule))
        }
        if purse, bank == nil { found.append(.init(field: "mission.specialRule", rule: .emptyPurseNeedsBank)) }
        for kind in TowerKind.combat {
            let field = "towers.\(kind.rawValue)"
            guard let tower = towers[kind] else {
                if mission.specialRule != .twoTowers { found.append(.init(field: field, rule: .missingTower)) }
                continue
            }
            positive(Double(tower.cost), "\(field).cost")
            positive(tower.range, "\(field).range")
            nonNegative(tower.damage, "\(field).damage")
            positive(tower.attackInterval, "\(field).attackInterval")
            if kind == .lightning {
                if let jumps = tower.chainJumps, let radius = tower.chainRadius, let falloff = tower.chainFalloff {
                    nonNegative(Double(jumps), "\(field).chainJumps")
                    positive(radius, "\(field).chainRadius")
                    fraction(falloff, "\(field).chainFalloff")
                } else {
                    found.append(.init(field: field, rule: .missingChainValues))
                }
            }
            if kind == .spore {
                if let factor = tower.slowFactor, let duration = tower.slowDuration {
                    fraction(factor, "\(field).slowFactor")
                    positive(duration, "\(field).slowDuration")
                } else {
                    found.append(.init(field: field, rule: .missingSlowValues))
                }
            }
        }

        for kind in EnemyKind.allCases {
            guard let enemy = enemies[kind] else { continue }
            let field = "enemies.\(kind.rawValue)"
            positive(enemy.hp, "\(field).hp")
            positive(enemy.speed, "\(field).speed")
            nonNegative(Double(enemy.reward), "\(field).reward")
            positive(Double(enemy.leakDamage), "\(field).leakDamage")
            switch (enemy.armor, enemy.armorMinShare) {
            case (nil, nil):
                break
            case let (armor?, share?):
                nonNegative(armor, "\(field).armor")
                fraction(share, "\(field).armorMinShare")
            default:
                found.append(.init(field: field, rule: .armorNeedsBothValues))
            }
            if let scale = enemy.slowScale { fraction(scale, "\(field).slowScale") }
            if let boss = enemy.boss {
                fraction(boss.shieldAt, "\(field).boss.shieldAt")
                if boss.shieldAt >= 1 { found.append(.init(field: "\(field).boss.shieldAt", rule: .mustBeFraction)) }
                positive(boss.shieldDuration, "\(field).boss.shieldDuration")
                positive(boss.summonEvery, "\(field).boss.summonEvery")
                positive(Double(boss.summonCount), "\(field).boss.summonCount")
                positive(boss.summonHPScale, "\(field).boss.summonHPScale")
                if enemies[boss.summon] == nil || enemies[boss.summon]?.boss != nil {
                    found.append(.init(field: "\(field).boss.summon", rule: .bossSummonsBoss))
                }
            }
            if let heal = enemy.heal {
                positive(heal.radius, "\(field).heal.radius")
                positive(heal.interval, "\(field).heal.interval")
                fraction(heal.share, "\(field).heal.share")
            }
            if let split = enemy.split {
                positive(Double(split.count), "\(field).split.count")
                nonNegative(split.spread, "\(field).split.spread")
                let child = enemies[split.into]
                if child == nil || child?.boss != nil || child?.split != nil {
                    found.append(.init(field: "\(field).split.into", rule: .splitIntoInvalid))
                }
                if enemy.boss != nil { found.append(.init(field: "\(field).split", rule: .bossSplits)) }
            }
            if enemy.isFlying, enemy.split != nil || enemy.boss != nil {
                found.append(.init(field: "\(field).flying", rule: .flyerCannotSplitOrLead))
            }
            if let into = enemy.split?.into, enemies[into]?.isFlying == true {
                found.append(.init(field: "\(field).split.into", rule: .flyerCannotSplitOrLead))
            }
            if let summon = enemy.boss?.summon, enemies[summon]?.isFlying == true {
                found.append(.init(field: "\(field).boss.summon", rule: .flyerCannotSplitOrLead))
            }
            if let shield = enemy.shield {
                // Ein halber Öffnungswinkel über 180° wäre ein Schild ohne Rückseite.
                if !(shield.frontArc > 0 && shield.frontArc <= 180) {
                    found.append(.init(field: "\(field).shield.frontArc", rule: .shieldArcOutOfRange))
                }
                // 0 heißt: von vorn ganz abgeprallt; erlaubt, anders als ein Bruchteil sonst.
                nonNegative(shield.frontScale, "\(field).shield.frontScale")
                if shield.frontScale > 1 {
                    found.append(.init(field: "\(field).shield.frontScale", rule: .mustBeFraction))
                }
                nonNegative(shield.coverRange, "\(field).shield.coverRange")
                if enemy.isFlying {
                    found.append(.init(field: "\(field).shield", rule: .flyerCannotCarryShield))
                }
            }
            // Sortiert, damit die Meldungen bei jedem Lauf gleich kommen.
            for key in (enemy.towerFactors ?? [:]).keys.sorted() {
                let matchupField = "\(field).towerFactors.\(key)"
                let known = TowerKind.combat.contains { $0.rawValue == key } || Specialization(rawValue: key) != nil
                if !known { found.append(.init(field: matchupField, rule: .unknownMatchup)) }
                if let value = enemy.towerFactors?[key], !(value >= 0 && value <= 3) {
                    found.append(.init(field: matchupField, rule: .matchupOutOfRange))
                }
            }
        }
        // Die Gestalt wird Teil eines Bildnamens; nur Kleinbuchstaben, damit aus der
        // Datei kein fremder Name oder Pfad entsteht (D-372).
        if let skin = map.fortressSkin,
           skin.isEmpty || skin.count > 16 || !skin.unicodeScalars.allSatisfy({ ("a"..."z").contains($0) }) {
            found.append(.init(field: "map.fortressSkin", rule: .badFortressSkin))
        }
        // Flieger ohne Turm, der sie trifft, wären ein sicherer Verlust (D-362).
        let flyers = waves.contains { $0.groups.contains { enemies[$0.enemy]?.isFlying == true } }
        if flyers, !TowerKind.combat.contains(where: { towers[$0]?.hitsAir == true }) {
            found.append(.init(field: "towers", rule: .noAirDefense))
        }
        // Immunität ist hart (D-441), aber nie ohne Ausweg: Jeder Bodengegner einer Welle
        // wird von mindestens zwei Kampftürmen getroffen, sonst wäre die Antwort Raten statt
        // Taktik. Flieger haben mit Absicht nur die Wachturm-Linie (D-442); für sie gilt
        // `noAirDefense`. Mit weniger als zwei Kampftürmen meldet schon `tooFewTowers`.
        let combat = TowerKind.combat.filter { towers[$0] != nil }
        if combat.count >= 2 {
            for kind in EnemyKind.allCases where waves.contains(where: { $0.groups.contains { $0.enemy == kind } }) {
                guard let enemy = enemies[kind], !enemy.isFlying else { continue }
                let answers = combat.filter { enemy.factor(against: $0) > 0 }.count
                if answers < 2 { found.append(.init(field: "enemies.\(kind.rawValue)", rule: .needsTwoAnswers)) }
            }
        }
        for (index, wave) in waves.enumerated() {
            let bosses = wave.groups.filter { enemies[$0.enemy]?.boss != nil }.reduce(0) { $0 + $1.count }
            if bosses > 1 { found.append(.init(field: "waves[\(index)]", rule: .tooManyBossesInWave)) }
        }

        if let ability { found += ability.issues(field: "ability") }

        if let bank {
            positive(Double(bank.cost), "bank.cost")
            nonNegative(bank.delay, "bank.delay")
            positive(bank.interval, "bank.interval")
            positive(Double(bank.payout), "bank.payout")
            positive(Double(bank.cap), "bank.cap")
            positive(Double(bank.limit), "bank.limit")
        }
        found += upgradeIssues()
        found += specializationIssues()
        // Nach Namen sortiert, damit die Meldungen bei gleicher Datei gleich sind.
        for name in (simStrategies ?? [:]).keys.sorted() {
            let steps = simStrategies?[name] ?? []
            if bank == nil && steps.contains(where: { $0.kind == .bank }) {
                found.append(.init(field: "simStrategies.\(name)", rule: .strategyNeedsBank))
            }
            // Fehlt ein Turm ohne Sonderregel, meldet das schon `towers.<art>`.
            if mission.specialRule == .twoTowers, steps.contains(where: { $0.kind != .bank && towers[$0.kind] == nil }) {
                found.append(.init(field: "simStrategies.\(name)", rule: .missingTower))
            }
            if steps.contains(where: { if case .upgrade(let kind) = $0 { upgrades?[kind] == nil } else { false } }) {
                found.append(.init(field: "simStrategies.\(name)", rule: .strategyNeedsUpgrades))
            }
            if steps.contains(where: { if case .specialize(let s) = $0 { specializations?[s] == nil } else { false } }) {
                found.append(.init(field: "simStrategies.\(name)", rule: .strategyNeedsSpecialization))
            }
        }

        if waves.isEmpty { found.append(.init(field: "waves", rule: .noWaves)) }
        for (w, wave) in waves.enumerated() {
            let field = "waves[\(w)]"
            positive(wave.hpScale, "\(field).hpScale")
            if wave.groups.isEmpty { found.append(.init(field: field, rule: .emptyWave)) }
            for (g, group) in wave.groups.enumerated() {
                let groupField = "\(field).groups[\(g)]"
                if enemies[group.enemy] == nil {
                    found.append(.init(field: "\(groupField).enemy", rule: .missingEnemy))
                }
                positive(Double(group.count), "\(groupField).count")
                positive(group.interval, "\(groupField).interval")
                if let delay = group.delay { nonNegative(delay, "\(groupField).delay") }
            }
        }
        return found
    }

    /// Mehrere Wege (A-9): Jeder Weg hat zwei Punkte, endliche Zahlen, endet an der
    /// einen Festung, und jede genannte Wegnummer gibt es. Ein Weg ohne Gegner wäre
    /// Bild ohne Regel.
    private func pathIssues() -> [ConfigIssue] {
        var found: [ConfigIssue] = []
        let all = map.allPaths
        let ground = map.groundPaths.count
        func name(_ index: Int) -> String {
            index == 0 ? "map.path" : index < ground ? "map.paths[\(index - 1)]" : "map.airPaths[\(index - ground)]"
        }
        for (index, points) in all.enumerated() {
            let field = name(index)
            if !points.allSatisfy({ $0.x.isFinite && $0.y.isFinite }) {
                found.append(.init(field: field, rule: .pathNotFinite))
            }
            guard index > 0 else { continue }
            if points.count < 2 {
                found.append(.init(field: field, rule: .pathTooShort))
            } else if let end = points.last, let fortress = map.path.last, end != fortress {
                found.append(.init(field: field, rule: .pathsEndApart))
            }
        }
        var used = [Bool](repeating: false, count: all.count)
        for (w, wave) in waves.enumerated() {
            for (g, group) in wave.groups.enumerated() {
                let route = group.path ?? 0
                let field = "waves[\(w)].groups[\(g)].path"
                if route < 0 || route >= all.count {
                    found.append(.init(field: field, rule: .unknownPath))
                } else {
                    used[route] = true
                    // Flieger nur auf Fluglinien, Bodengegner nur auf Wegen (D-361).
                    let flying = enemies[group.enemy]?.isFlying ?? false
                    if flying && route < ground { found.append(.init(field: field, rule: .flyerOnGround)) }
                    if !flying && route >= ground { found.append(.init(field: field, rule: .walkerInAir)) }
                }
            }
        }
        for index in all.indices.dropFirst() where !used[index] {
            found.append(.init(field: name(index), rule: .pathUnused))
        }
        return found
    }

    /// Bauinseln (D-141): Jede Zelle einer Insel muss ein echter Bauplatz sein.
    /// Sonst zeigte das Bild eine Insel, auf der man an einer Stelle nicht bauen
    /// kann, und niemand sähe warum.
    private func zoneIssues() -> [ConfigIssue] {
        var found: [ConfigIssue] = []
        // Ohne gültige Kartengröße meldet `map.width`/`map.height` schon den Fehler.
        guard let zones = map.zones, map.width > 0, map.height > 0 else { return found }
        if zones.isEmpty { return [.init(field: "map.zones", rule: .noZones)] }
        // Ohne gültigen Weg meldet `pathTooShort` schon den Fehler; der Abstand entfällt.
        // Nur Bodenwege sperren Bauplatz (D-360).
        let routes = map.groundPaths.filter { $0.count >= 2 }.map { PathGeometry(points: $0) }
        var seen: [Cell] = []
        var ids: [String] = []
        for (z, zone) in zones.enumerated() {
            let field = "map.zones[\(z)]"
            if !EquipmentTable.isValidID(zone.id) { found.append(.init(field: "\(field).id", rule: .invalidID)) }
            if ids.contains(zone.id) { found.append(.init(field: "\(field).id", rule: .duplicateID)) }
            ids.append(zone.id)
            if zone.rects.isEmpty { found.append(.init(field: "\(field).rects", rule: .noZones)) }
            for (r, rect) in zone.rects.enumerated() {
                let rectField = "\(field).rects[\(r)]"
                if rect.width < 1 || rect.height < 1 {
                    found.append(.init(field: rectField, rule: .mustBePositive))
                    continue
                }
                if rect.x < 0 || rect.y < 0 || rect.x + rect.width > map.width || rect.y + rect.height > map.height {
                    found.append(.init(field: rectField, rule: .zoneOutsideMap))
                }
                // Abstand zu jedem Weg (A-9), nicht nur zu Weg 0.
                if rect.cells.contains(where: { cell in
                    routes.contains { $0.distance(from: cell.center) < map.minDistanceFromPath }
                }) {
                    found.append(.init(field: rectField, rule: .zoneOnPath))
                }
            }
            let cells = zone.cells
            if cells.contains(where: { seen.contains($0) }) {
                found.append(.init(field: field, rule: .zonesOverlap))
            }
            seen += cells
        }
        return found
    }

    /// Gelände (A-6, D-230 bis D-232): Werte nur mit Ort, Ort nur mit Werten,
    /// Faktoren, die nie schwächer machen, und eine Furt, die der Weg berührt.
    private func terrainIssues() -> [ConfigIssue] {
        var found: [ConfigIssue] = []
        let heights = (map.zones ?? []).enumerated().filter { $0.element.kind == .height }
        let fords = map.fords ?? []
        if let height = terrain?.height {
            if !(height.rangeFactor >= 1 && height.rangeFactor.isFinite) {
                found.append(.init(field: "terrain.height.rangeFactor", rule: .mustBeAtLeastOne))
            }
            if height.maxCells < 1 { found.append(.init(field: "terrain.height.maxCells", rule: .mustBePositive)) }
            if heights.isEmpty { found.append(.init(field: "terrain.height", rule: .terrainUnused)) }
            for (z, zone) in heights where height.maxCells >= 1 && zone.cells.count > height.maxCells {
                found.append(.init(field: "map.zones[\(z)]", rule: .heightTooLarge))
            }
        } else {
            for (z, _) in heights { found.append(.init(field: "map.zones[\(z)]", rule: .terrainMissing)) }
        }
        if let ford = terrain?.ford {
            if !(ford.speedFactor > 0 && ford.speedFactor <= 1) {
                found.append(.init(field: "terrain.ford.speedFactor", rule: .mustBeFraction))
            }
            if !(ford.chainRadiusFactor >= 1 && ford.chainRadiusFactor.isFinite) {
                found.append(.init(field: "terrain.ford.chainRadiusFactor", rule: .mustBeAtLeastOne))
            }
            if fords.isEmpty { found.append(.init(field: "terrain.ford", rule: .terrainUnused)) }
        } else if !fords.isEmpty {
            found.append(.init(field: "map.fords", rule: .terrainMissing))
        }
        let routes = map.allPaths.filter { $0.count >= 2 }.map { PathGeometry(points: $0) }
        found += rectsOnPath(fords, field: "map.fords", routes: routes, offPath: .fordOffPath)
        found += snowdriftAndCliffIssues()
        found += avalancheIssues()
        found += tunnelIssues()
        return found
    }

    /// Lawine (R2-D, D-410 bis D-413).
    private func avalancheIssues() -> [ConfigIssue] {
        guard let avalanche = map.avalanche else {
            return terrain?.avalanche == nil ? [] : [.init(field: "terrain.avalanche", rule: .terrainUnused)]
        }
        var found: [ConfigIssue] = []
        guard let rule = terrain?.avalanche else { return [.init(field: "map.avalanche", rule: .terrainMissing)] }
        if !(rule.forkSlack > 0 && rule.forkSlack.isFinite) {
            found.append(.init(field: "terrain.avalanche.forkSlack", rule: .mustBePositive))
        }
        let ground = map.groundPaths
        for (name, route) in [("path", avalanche.path), ("detour", avalanche.detour)]
        where route < 0 || route >= ground.count || ground[route].count < 2 {
            found.append(.init(field: "map.avalanche.\(name)", rule: .avalancheNeedsGround))
        }
        if avalanche.path == avalanche.detour {
            found.append(.init(field: "map.avalanche.detour", rule: .avalancheNeedsGround))
        }
        if avalanche.wave < 1 || avalanche.wave > waves.count {
            found.append(.init(field: "map.avalanche.wave", rule: .avalancheWaveOutside))
        } else {
            for w in (avalanche.wave - 1)..<waves.count {
                for (g, group) in waves[w].groups.enumerated() where (group.path ?? 0) == avalanche.path {
                    found.append(.init(field: "waves[\(w)].groups[\(g)].path", rule: .groupOnBlockedPath))
                }
            }
        }
        guard found.isEmpty else { return found }
        let blocked = ground[avalanche.path], detour = ground[avalanche.detour]
        guard let fork = MissionMap.sharedStart(blocked, detour), fork > 0 else {
            return [.init(field: "map.avalanche", rule: .avalancheNoFork)]
        }
        let rect = avalanche.rect
        found += rectsOnPath([rect], field: "map.avalanche.rect", routes: [PathGeometry(points: blocked)],
                             offPath: .avalancheOffFork)
        guard found.isEmpty else { return found }
        // Gleich hinter der Gabel: ein Punkt des gesperrten Wegs zwischen Gabel und Gabel plus Spiel.
        let path = PathGeometry(points: blocked)
        var d = fork + 0.25, near = false
        while d <= min(path.length, fork + rule.forkSlack) && !near {
            near = MissionMap.inside(path.position(at: d), [rect])
            d += 0.25
        }
        if !near { found.append(.init(field: "map.avalanche.rect", rule: .avalancheOffFork)) }
        // Der Umweg bleibt frei, sonst sperrte das Brett beide.
        let other = PathGeometry(points: detour)
        d = 0
        while d <= other.length {
            if MissionMap.inside(other.position(at: d), [rect]) {
                found.append(.init(field: "map.avalanche.rect", rule: .avalancheBlocksDetour))
                break
            }
            d += 0.25
        }
        return found
    }

    /// Stollen (R2-D Teil 2, D-422): auf einem Bodenweg, lang genug, hinter dem Eingang,
    /// mit Raum vor dem Tor, ohne Überlappung.
    private func tunnelIssues() -> [ConfigIssue] {
        let tunnels = map.tunnels ?? []
        guard let rule = terrain?.tunnel else {
            return tunnels.isEmpty ? [] : [.init(field: "map.tunnels", rule: .terrainMissing)]
        }
        var found: [ConfigIssue] = []
        if tunnels.isEmpty { found.append(.init(field: "terrain.tunnel", rule: .terrainUnused)) }
        if !(rule.minLength > 0 && rule.minLength.isFinite) {
            found.append(.init(field: "terrain.tunnel.minLength", rule: .mustBePositive))
        }
        if !(rule.entrySpace > 0 && rule.entrySpace.isFinite) {
            found.append(.init(field: "terrain.tunnel.entrySpace", rule: .mustBePositive))
        }
        if !(rule.exitSpace > 0 && rule.exitSpace.isFinite) {
            found.append(.init(field: "terrain.tunnel.exitSpace", rule: .mustBePositive))
        }
        let ground = map.groundPaths
        for (i, tunnel) in tunnels.enumerated() {
            let field = "map.tunnels[\(i)]"
            guard tunnel.path >= 0, tunnel.path < ground.count, ground[tunnel.path].count >= 2 else {
                found.append(.init(field: field, rule: .tunnelNeedsGround))
                continue
            }
            let length = PathGeometry(points: ground[tunnel.path]).length
            if !(tunnel.to - tunnel.from >= rule.minLength) {
                found.append(.init(field: field, rule: .tunnelTooShort))
            }
            if !(tunnel.from >= rule.entrySpace && tunnel.to <= length - rule.exitSpace) {
                found.append(.init(field: field, rule: .tunnelOutside))
            }
            for other in tunnels[..<i] where other.path == tunnel.path
                && other.from < tunnel.to && tunnel.from < other.to {
                found.append(.init(field: field, rule: .tunnelsOverlap))
            }
        }
        return found
    }

    /// Schneewehe und Klippe (R2-B Teil 3, D-383, D-384): dieselben Regeln wie Furt und Anhöhe.
    private func snowdriftAndCliffIssues() -> [ConfigIssue] {
        var found: [ConfigIssue] = []
        let drifts = map.snowdrifts ?? []
        if let drift = terrain?.snowdrift {
            if !(drift.speedFactor > 0 && drift.speedFactor <= 1) {
                found.append(.init(field: "terrain.snowdrift.speedFactor", rule: .mustBeFraction))
            }
            if drifts.isEmpty { found.append(.init(field: "terrain.snowdrift", rule: .terrainUnused)) }
        } else if !drifts.isEmpty {
            found.append(.init(field: "map.snowdrifts", rule: .terrainMissing))
        }
        // Flieger kümmert die Wehe nicht (D-363); sie muss einen Bodenweg berühren.
        let ground = map.groundPaths.filter { $0.count >= 2 }.map { PathGeometry(points: $0) }
        found += rectsOnPath(drifts, field: "map.snowdrifts", routes: ground, offPath: .snowdriftOffPath)
        let cliffs = (map.zones ?? []).enumerated().filter { $0.element.kind == .cliff }
        if let cliff = terrain?.cliff {
            if !(cliff.rangeFactor >= 1 && cliff.rangeFactor.isFinite) {
                found.append(.init(field: "terrain.cliff.rangeFactor", rule: .mustBeAtLeastOne))
            }
            if !(cliff.airRangeFactor >= cliff.rangeFactor && cliff.airRangeFactor.isFinite) {
                found.append(.init(field: "terrain.cliff.airRangeFactor", rule: .airRangeBelowGround))
            }
            if cliff.maxCells < 1 { found.append(.init(field: "terrain.cliff.maxCells", rule: .mustBePositive)) }
            if cliffs.isEmpty { found.append(.init(field: "terrain.cliff", rule: .terrainUnused)) }
            for (z, zone) in cliffs where cliff.maxCells >= 1 && zone.cells.count > cliff.maxCells {
                found.append(.init(field: "map.zones[\(z)]", rule: .cliffTooLarge))
            }
        } else {
            for (z, _) in cliffs { found.append(.init(field: "map.zones[\(z)]", rule: .terrainMissing)) }
        }
        return found
    }

    /// Rechtecke, die auf einem Weg liegen müssen (Furt, Wehe): positiv, in der Karte, berührt.
    private func rectsOnPath(_ rects: [CellRect], field name: String, routes: [PathGeometry],
                             offPath: ConfigIssue.Rule) -> [ConfigIssue] {
        var found: [ConfigIssue] = []
        for (f, rect) in rects.enumerated() {
            let field = "\(name)[\(f)]"
            if rect.width < 1 || rect.height < 1 {
                found.append(.init(field: field, rule: .mustBePositive))
                continue
            }
            if rect.x < 0 || rect.y < 0 || rect.x + rect.width > map.width || rect.y + rect.height > map.height {
                found.append(.init(field: field, rule: .zoneOutsideMap))
            }
            // Berührt, wenn ein Wegpunkt im Abstand eines halben Schritts im Rechteck liegt.
            // Eine Furt muss nur einen Weg berühren (A-9): Sie wirkt auf dem, der durch sie führt.
            if !routes.isEmpty {
                var touches = false
                for path in routes where !touches {
                    var d = 0.0
                    while d <= path.length && !touches {
                        touches = MissionMap.inside(path.position(at: d), [rect])
                        d += 0.25
                    }
                }
                if !touches { found.append(.init(field: field, rule: offPath)) }
            }
        }
        return found
    }

    /// Wellenbogen (D-233): ganz oder gar nicht, Einführung vorn, Finale hinten,
    /// genau eine Spitze dazwischen.
    private func waveRoleIssues() -> [ConfigIssue] {
        let roles = waves.map(\.role)
        guard roles.contains(where: { $0 != nil }) else { return [] }
        var found: [ConfigIssue] = []
        for (w, role) in roles.enumerated() where role == nil {
            found.append(.init(field: "waves[\(w)].role", rule: .rolesIncomplete))
        }
        let last = waves.count - 1
        for (w, role) in roles.enumerated() {
            guard let role else { continue }
            let misplaced = switch role {
            case .intro: w != 0
            case .finale: w != last
            // Damit stehen Einführung und Finale zwingend an ihrem Platz.
            case .probe, .breather, .peak: w == 0 || w == last
            }
            if misplaced { found.append(.init(field: "waves[\(w)].role", rule: .roleOutOfPlace)) }
        }
        if roles.filter({ $0 == .peak }).count != 1 { found.append(.init(field: "waves", rule: .needsOnePeak)) }
        return found
    }

    /// Aufwertungen: nur Kampftürme, Preis und Faktoren positiv, nur Werte, die
    /// der Turm hat, und Stufe 2 hält dieselben Grenzen wie Stufe 1.
    private func upgradeIssues() -> [ConfigIssue] {
        var found: [ConfigIssue] = []
        guard let upgrades else { return found }
        for kind in TowerKind.allCases {
            guard let upgrade = upgrades[kind] else { continue }
            let field = "upgrades.\(kind.rawValue)"
            guard let base = towers[kind], kind != .bank else {
                found.append(.init(field: field, rule: .upgradeNeedsCombatTower))
                continue
            }
            if !(upgrade.cost > 0) { found.append(.init(field: "\(field).cost", rule: .mustBePositive)) }
            if upgrade.scale.isEmpty { found.append(.init(field: "\(field).scale", rule: .emptyUpgrade)) }
            for stat in TowerStat.allCases {
                guard let factor = upgrade.scale[stat] else { continue }
                let statField = "\(field).scale.\(stat.rawValue)"
                if !(factor > 0) { found.append(.init(field: statField, rule: .mustBePositive)) }
                let present = switch stat {
                case .range, .damage, .attackInterval: true
                case .chainRadius: base.chainRadius != nil
                case .slowFactor, .slowDuration: base.slowFactor != nil
                }
                if !present { found.append(.init(field: statField, rule: .statNotInTower)) }
            }
            // Eine Verlangsamung über 1 wäre eine Beschleunigung.
            if let slow = upgrade.apply(to: base).slowFactor, !(slow > 0 && slow <= 1) {
                found.append(.init(field: "\(field).scale.slowFactor", rule: .mustBeFraction))
            }
        }
        return found
    }

    /// Spezialisierungen: nur auf einem Turm mit Stufe 2, Preis positiv, jede
    /// Wirkung passt zum Turm, und Stufe 3 hält dieselben Grenzen wie Stufe 1.
    private func specializationIssues() -> [ConfigIssue] {
        var found: [ConfigIssue] = []
        guard let specializations else { return found }
        for specialization in Specialization.allCases {
            guard let special = specializations[specialization] else { continue }
            let field = "specializations.\(specialization.rawValue)"
            let kind = specialization.tower
            guard let base = towers[kind], upgrades?[kind] != nil, let second = stats(of: kind, level: 2) else {
                found.append(.init(field: field, rule: .specializationNeedsUpgrade))
                continue
            }
            if !(special.cost > 0) { found.append(.init(field: "\(field).cost", rule: .mustBePositive)) }
            let scale = special.scale ?? [:]
            if scale.isEmpty && special.targets == nil && special.extraJumps == nil && special.keepsDamageOnSlowed == nil
                && special.vulnerableFactor == nil && special.hitsAir == nil && special.piercesArmor == nil {
                found.append(.init(field: field, rule: .emptySpecialization))
            }
            for stat in TowerStat.allCases {
                guard let factor = scale[stat] else { continue }
                let statField = "\(field).scale.\(stat.rawValue)"
                if !(factor > 0) { found.append(.init(field: statField, rule: .mustBePositive)) }
                let present = switch stat {
                case .range, .damage, .attackInterval: true
                case .chainRadius: base.chainRadius != nil
                case .slowFactor, .slowDuration: base.slowFactor != nil
                }
                if !present { found.append(.init(field: statField, rule: .statNotInTower)) }
            }
            // Mehrere Ziele hat nur der Einzelschuss, Sprünge nur die Kette.
            if let targets = special.targets {
                if base.targeting != .first || base.chainJumps != nil {
                    found.append(.init(field: "\(field).targets", rule: .statNotInTower))
                } else if !(targets > 0) {
                    found.append(.init(field: "\(field).targets", rule: .mustBePositive))
                }
            }
            if special.extraJumps != nil || special.keepsDamageOnSlowed != nil, base.chainJumps == nil {
                found.append(.init(field: "\(field).extraJumps", rule: .statNotInTower))
            }
            if let jumps = special.extraJumps, let chain = second.chainJumps {
                nonNegativeInt(chain + jumps, "\(field).extraJumps", into: &found)
            }
            // Verwundbar macht nur, wer verlangsamt; ein Faktor ≤ 1 wäre keine Fäulnis.
            if let factor = special.vulnerableFactor {
                if base.slowFactor == nil {
                    found.append(.init(field: "\(field).vulnerableFactor", rule: .statNotInTower))
                } else if !(factor > 1) {
                    found.append(.init(field: "\(field).vulnerableFactor", rule: .mustExceedOne))
                }
            }
            if let slow = special.apply(to: second).slowFactor, !(slow > 0 && slow <= 1) {
                found.append(.init(field: "\(field).scale.slowFactor", rule: .mustBeFraction))
            }
        }
        return found
    }

    private func nonNegativeInt(_ value: Int, _ field: String, into found: inout [ConfigIssue]) {
        if value < 0 { found.append(.init(field: field, rule: .mustNotBeNegative)) }
    }

    public func validate() throws(ConfigError) {
        let found = issues()
        if !found.isEmpty { throw .invalid(found) }
    }

    /// Lesen und prüfen in einem Schritt, damit niemand eine ungeprüfte
    /// Konfiguration in die Simulation reicht.
    public static func load(from data: Data) throws(ConfigError) -> BalanceConfig {
        let config: BalanceConfig
        do {
            config = try JSONDecoder().decode(BalanceConfig.self, from: data)
        } catch {
            throw .unreadable(String(describing: error))
        }
        try config.validate()
        return config
    }

    /// Mission 1 aus den Paket-Ressourcen.
    public static func missionOne() throws(ConfigError) -> BalanceConfig {
        try bundled(named: "mvp-mission-01")
    }

    /// Eine Mission der Kampagne über den Dateinamen aus der Regionsdatei.
    public static func bundledMission(named name: String) throws(ConfigError) -> BalanceConfig {
        try bundled(named: name)
    }

    static func bundled(named name: String) throws(ConfigError) -> BalanceConfig {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Balance")
        else { throw .resourceMissing(name) }
        let data: Data
        do { data = try Data(contentsOf: url) } catch { throw .unreadable(String(describing: error)) }
        return try load(from: data)
    }
}
