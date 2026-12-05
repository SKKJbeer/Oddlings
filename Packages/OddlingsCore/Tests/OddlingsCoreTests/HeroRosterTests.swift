import Testing
@testable import OddlingsCore

@Suite("Helden und Meisterschaft")
struct HeroRosterTests {
    private var campaign: CampaignConfig { try! CampaignConfig.regionOne() }

    @Test("Der Katalog enthält zehn feste, eindeutige Helden mit vollständigem Fähigkeitenbaum")
    func bundledRosterIsComplete() throws {
        let campaign = campaign
        let table = try HeroTable.bundled(campaign: campaign)
        #expect(table.issues(campaign: campaign).isEmpty)
        #expect(table.heroes.count == 10)
        #expect(Set(table.heroes.map(\.id)).count == 10)
        #expect(Set(table.heroes.map(\.portrait)).count == 10)
        for hero in table.heroes {
            #expect(hero.name == hero.id.name)
            #expect(hero.race == hero.id.race)
            #expect(hero.portrait == hero.id.portrait)
            #expect(hero.skills.count == 3)
            #expect(hero.skills.allSatisfy { $0.maxLevel == 5 })
            #expect(hero.ability.displayName?.isEmpty == false)
        }
    }

    @Test("Die ersten beiden Helden starten frei; weitere werden mit Sternen freigeschaltet")
    func unlocksFollowCampaignStars() throws {
        let table = try HeroTable.bundled(campaign: campaign)
        #expect(table.unlocked(stars: 0).map(\.id).sorted { $0.rawValue < $1.rawValue } == [.brokk, .lyra])
        #expect(!table.isUnlocked(.thora, stars: 2))
        #expect(table.isUnlocked(.thora, stars: 3))
        #expect(!table.isUnlocked(.durin, stars: 5))
        #expect(table.isUnlocked(.durin, stars: 6))
        #expect(table.isUnlocked(.faelan, stars: 12))
        #expect(table.isUnlocked(.miriel, stars: 18))
        #expect(table.unlocked(stars: 18).count == 6, "Bei 18 Sternen bleiben alle vier Endgame-Helden gesperrt")
        #expect(!table.isUnlocked(.kharvok, stars: 20))
        #expect(table.isUnlocked(.kharvok, stars: 21))
        #expect(!table.isUnlocked(.nyxara, stars: 22))
        #expect(table.isUnlocked(.nyxara, stars: 23))
        #expect(!table.isUnlocked(.brynja, stars: 24))
        #expect(table.isUnlocked(.brynja, stars: 25))
        #expect(!table.isUnlocked(.aelion, stars: 26))
        #expect(table.isUnlocked(.aelion, stars: 27))
        #expect(table.unlocked(stars: 27).count == 10)
    }

    @Test("Jeder Held besitzt eine fest definierte Signaturfähigkeit")
    func heroesHaveTheirOwnAbilityDefinitions() throws {
        let table = try HeroTable.bundled(campaign: campaign)
        for id in HeroID.allCases {
            let hero = try #require(table.hero(id))
            #expect(hero.ability.displayName?.isEmpty == false)
            #expect(hero.ability.displayDescription?.isEmpty == false)
            #expect(hero.ability.displaySymbol?.isEmpty == false)
            #expect(hero.skills.allSatisfy { $0.id.hasPrefix(id.rawValue + "-") })
        }
        #expect(table.hero(.brokk)?.ability.displayName == "Bollwerk der Ahnen")
        #expect(table.hero(.thora)?.ability.displayName == "Ambossregen")
        #expect(table.hero(.durin)?.ability.displayName == "Runenmal")
        #expect(table.hero(.lyra)?.ability.displayName == "Mondpfeil")
        #expect(table.hero(.faelan)?.ability.displayName == "Sternenfall")
        #expect(table.hero(.miriel)?.ability.displayName == "Mondschleier")
        #expect(table.hero(.kharvok)?.ability.displayName == "Glutbruch")
        #expect(table.hero(.nyxara)?.ability.displayName == "Schattensiegel")
        #expect(table.hero(.brynja)?.ability.displayName == "Eidwacht")
        #expect(table.hero(.aelion)?.ability.displayName == "Himmelslanze")
    }

    @Test("Eine Fertigkeitsstufe kostet Funken und verstärkt exakt das zugehörige Feld")
    func upgradeStrengthensOnlyTheOwningHero() throws {
        let table = try HeroTable.bundled(campaign: campaign)
        let thora = try #require(table.hero(.thora))
        let base = thora.ability(progress: [])
        #expect(base.damage == 40)
        #expect(table.costToUpgrade(skillID: "thora-impact", for: .thora, in: []) == 12)

        var points = 50
        var progress: [HeroProgress] = []
        #expect(table.upgrade(skillID: "thora-impact", for: .thora, stars: 3,
                              points: &points, progress: &progress))
        #expect(points == 38)
        #expect(table.level(of: "thora-impact", for: .thora, in: progress) == 2)
        #expect(table.level(of: "thora-impact", for: .brokk, in: progress) == 1)

        let stronger = thora.ability(progress: progress)
        #expect(stronger.damage == 44)
        #expect(stronger.radius == base.radius)
        #expect(stronger.cooldown == base.cooldown)
    }

    @Test("Gesperrte Helden, unbekannte Skills und zu wenig Funken können nicht verbessert werden")
    func invalidUpgradesAreRejected() throws {
        let table = try HeroTable.bundled(campaign: campaign)
        var points = 100
        var progress: [HeroProgress] = []
        #expect(!table.upgrade(skillID: "thora-impact", for: .thora, stars: 2,
                               points: &points, progress: &progress))
        #expect(!table.upgrade(skillID: "not-a-skill", for: .thora, stars: 3,
                               points: &points, progress: &progress))
        points = 11
        #expect(!table.upgrade(skillID: "thora-impact", for: .thora, stars: 3,
                               points: &points, progress: &progress))
        #expect(points == 11)
        #expect(progress.isEmpty)
    }

    @Test("Meisterschaftsfunken kommen für Siege und neue Sterne, nicht für Niederlagen")
    func rewardsAreDeterministic() throws {
        let table = try HeroTable.bundled(campaign: campaign)
        var points = 0
        #expect(table.credit(won: false, starsBefore: 0, starsAfter: 0, points: &points) == 0)
        #expect(points == 0)
        #expect(table.credit(won: true, starsBefore: 0, starsAfter: 3, points: &points) == 25)
        #expect(points == 25)
        #expect(table.credit(won: true, starsBefore: 3, starsAfter: 3, points: &points) == 4)
        #expect(points == 29)
        points = table.maxPoints - 2
        #expect(table.credit(won: true, starsBefore: 3, starsAfter: 3, points: &points) == 2,
                "Der Höchstbestand wird nie überschritten")
        #expect(points == table.maxPoints)
    }

    @Test("Der gespeicherte Fortschritt wird je Held normalisiert")
    func progressIsNormalizedPerHero() throws {
        let table = try HeroTable.bundled(campaign: campaign)
        let raw = [
            HeroProgress(heroID: .thora, levels: ["thora-impact": 99, "not-a-skill": 4]),
            HeroProgress(heroID: .thora, levels: ["thora-impact": 2]),
            HeroProgress(heroID: .brokk, levels: ["brokk-wall": 0])
        ]
        let normalized = table.normalized(raw)
        #expect(normalized.count == 2)
        #expect(table.level(of: "thora-impact", for: .thora, in: normalized) == 5)
        #expect(table.level(of: "not-a-skill", for: .thora, in: normalized) == 1)
        #expect(table.level(of: "brokk-wall", for: .brokk, in: normalized) == 1)
    }
}
