import Foundation
import Observation
import OddlingsCore
import os

/// Schirmfolge und Fortschritt (Konzept r-spielrahmen.md). Rechnet selbst
/// nichts: Sterne kommen aus `StarRating`, offene Missionen aus der Region,
/// Lesen und Schreiben aus `SaveStore`.
@Observable
@MainActor
final class AppFlow {
    enum Screen: Equatable {
        case menu
        /// Weltkarte (W-1): zwischen Hauptmenü und Regionskarte.
        case world
        /// Avatar-Aufbau einmal vor der ersten Schlacht.
        case setup
        case map
        /// Avatar-Menü (R-6): eigener Schirm, damit es mit weiteren
        /// Abschnitten wachsen kann, ohne eine Tafel zu überfüllen.
        case avatar
        case battle(node: String)
        case watch
        case spike
    }

    private(set) var screen: Screen
    let campaign: CampaignConfig
    private(set) var progress: CampaignProgress
    /// Gewählter Knoten auf der Karte; die Tafel zeigt ihn.
    var selectedNode: String
    /// Stufe der laufenden oder nächsten Mission (A-10). Die Tafel stellt sie,
    /// `start` und das Fortsetzen setzen sie; ohne Veteran-Stufe gilt Normal.
    var stage: MissionStage = .normal
    /// Knoten, dessen Wertung gerade besser wurde. Die Karte hebt ihn hervor.
    private(set) var justImproved: String?
    /// Einmal aufgebaut, danach gesetzt (R-5, D-063).
    private(set) var avatar: Avatar?
    /// Das Volk des Avatars bestimmt jede Mission. Ohne Avatar (nur die
    /// Oberflächentests mit `--play`) gilt die Fähigkeit der Missionsdatei.
    var race: Race? { avatar?.race }
    /// Ein Sieg hat einen neuen Rang gebracht, und das Avatar-Menü war seitdem
    /// nicht offen. Das Schild weist darauf hin. Gilt nur bis zum Neustart.
    /// Heldenkatalog mit festen Identitäten, Freischaltung und Fähigkeitspfaden.
    let heroes: HeroTable?
    /// Legacy-Balance: passive Volksboni bleiben auch bei festen Helden erhalten.
    let races: RaceTable?
    /// Ein Sieg hat seit dem letzten Öffnen einen neuen Helden freigeschaltet.
    private(set) var newHeroWaiting = false
    /// Nur zur Abwärtskompatibilität mit alten Speicherdaten; im Spiel nicht mehr sichtbar.
    /// Welcher Abschnitt des Heldenmenüs beim Öffnen vorn liegt.
    private(set) var avatarSection: AvatarSection = .heroes

    enum AvatarSection: Equatable { case heroes, skills }

    /// Wie die Schlacht beginnt, die beim Start der App aus dem Spielstand kommt
    /// (P2-2, D-074). `state` fehlt, wenn die Mission neu beginnen muss.
    struct ResumePlan: Equatable {
        let node: String
        let seed: UInt64
        let state: GameState?
        let notice: String
    }

    /// Gilt, bis die Schlacht endet, verlassen oder neu gestartet wird.
    private(set) var resume: ResumePlan?

    // MARK: Welt (W-1)

    /// Fehlt nur, wenn die Weltdatei nicht zur Region passt (Tests mit eigener
    /// Region); dann führt „Spielen“ wie früher direkt auf die Regionskarte.
    let world: WorldConfig?
    /// Aus dieser Region fliegt die Weltkarte heraus, wenn sie erscheint (Rückfahrt).
    private(set) var worldEntry: String?
    /// Die Regionskarte kommt gerade aus der Fahrt: Weiß klärt sich, Knoten fallen.
    private(set) var mapArrival = false
    /// Regionen, deren Aufreißen gezeigt wurde (D-356, Voreinstellung).
    private(set) var seenRegions: [String]
    @ObservationIgnored private let worldMemory: WorldMemory

    @ObservationIgnored private let store: SaveStore?
    @ObservationIgnored private var save: SaveGame
    @ObservationIgnored private var writable: Bool
    private static let log = Logger(subsystem: "de.skkjbeer.oddlings", category: "save")

    /// `store` fehlt nur in Tests, die nichts schreiben wollen.
    init(campaign: CampaignConfig, store: SaveStore?, screen: Screen = .menu, worldMemory: WorldMemory = WorldMemory()) {
        var loadedSave = SaveGame()
        var loadedWritable = false
        if let store {
            let loaded = store.load(campaign: campaign)
            for note in loaded.notes { Self.log.error("\(note, privacy: .public)") }
            Self.log.notice("Spielstand \(String(describing: loaded.source), privacy: .public), Avatar \(loaded.save.avatar == nil ? "fehlt" : "da", privacy: .public), \(store.directory.path, privacy: .public)")
            loadedSave = loaded.save
            loadedWritable = loaded.writable
        }
        self.campaign = campaign
        self.store = store
        save = loadedSave
        writable = loadedWritable
        progress = loadedSave.progress
        avatar = loadedSave.avatar
        do {
            heroes = try HeroTable.bundled(campaign: campaign)
        } catch {
            heroes = nil
            Self.log.error("Helden nicht geladen: \(String(describing: error), privacy: .public)")
        }
        do {
            races = try RaceTable.bundled()
        } catch {
            races = nil
            Self.log.error("Völkerboni nicht geladen: \(String(describing: error), privacy: .public)")
        }
        do {
            world = try WorldConfig.bundled(campaigns: [campaign])
        } catch {
            world = nil
            Self.log.error("Welt nicht geladen: \(String(describing: error), privacy: .public)")
        }
        self.worldMemory = worldMemory
        seenRegions = worldMemory.seen
        selectedNode = campaign.continueNode(progress: loadedSave.progress)?.id ?? campaign.nodes.first?.id ?? ""
        self.screen = screen
        restoreBattle()
    }

    // MARK: Fortsetzen (P2-2)

    /// Lief beim letzten Beenden eine Mission, öffnet die App direkt in ihr,
    /// angehalten (Karte S12, Empfehlung). Passt der Stand nicht mehr zu den
    /// Regeln (Update) oder besteht er die Prüfung nicht, beginnt die Mission neu
    /// mit Hinweis (D-022). Nur beim normalen Start ins Hauptmenü: Die
    /// Oberflächentests mit `--play` und die Vorführung wählen ihren Schirm selbst.
    private func restoreBattle() {
        guard let battle = save.battle, screen == .menu else { return }
        stage = battle.stage ?? .normal
        guard avatar != nil, stage == .normal || veteranOpen(battle.node), let node = campaign.node(battle.node), state(of: node).isPlayable,
              let mission = battleMission(for: node.id) else {
            Self.log.error("Gesicherte Mission \(battle.node, privacy: .public) nicht spielbar, verworfen")
            return discardSavedBattle()
        }
        let sameRules = mission.fingerprint == battle.rules
        let problems = sameRules ? battle.problems(for: Simulation(config: mission)) : []
        let notice: String
        var state: GameState?
        if !sameRules {
            Self.log.notice("Gesicherte Mission unter alten Regeln, beginnt neu")
            notice = BattleTexts.restartedAfterUpdate
        } else if !problems.isEmpty {
            Self.log.error("Gesicherte Mission ungültig: \(problems.joined(separator: "; "), privacy: .public)")
            notice = BattleTexts.restartedAfterDamage
        } else {
            state = battle.state
            notice = BattleTexts.resumed
        }
        resume = ResumePlan(node: node.id, seed: battle.seed, state: state, notice: notice)
        if state == nil { discardSavedBattle() }
        selectedNode = node.id
        screen = .battle(node: node.id)
    }

    /// Sichert die laufende Mission, wenn die App in den Hintergrund geht. Der
    /// Fingerabdruck kommt aus der Konfiguration, die `battleMission` jetzt
    /// liefert, nicht aus der Schlacht: Die trägt in Testläufen geänderte Zeiten.
    func suspend(_ nodeID: String, seed: UInt64, state: GameState) {
        guard store != nil, !state.isOver, let mission = battleMission(for: nodeID) else { return }
        save.battle = SuspendedBattle(node: nodeID, rules: mission.fingerprint, seed: seed, state: state, stage: stage)
        persist()
    }

    /// „Zurück“ aus der Schlacht beendet die Mission; gesichert bleibt nichts.
    func leaveBattle(suggestedMission: CampaignNode? = nil) {
        resume = nil
        discardSavedBattle()
        // Nach dem Bosssieg führt der Weg auf die Weltkarte: Dort reißen die
        // Wolken über der nächsten Region auf (Konzept 3.4, Schritt 1).
        if pendingReveal != nil, avatar != nil, world != nil {
            justImproved = nil
            worldEntry = currentRegion
            mapArrival = false
            screen = .world
        } else {
            if let suggestedMission, state(of: suggestedMission) == .open {
                selectedNode = suggestedMission.id
            }
            showMap()
        }
    }

    private func discardSavedBattle() {
        guard save.battle != nil else { return }
        save.battle = nil
        persist()
    }

    var continueNode: CampaignNode? { campaign.continueNode(progress: progress) }

    func state(of node: CampaignNode) -> CampaignNodeState { campaign.state(of: node, progress: progress) }

    // MARK: Schirme

    func showMenu() { screen = .menu }
    func showWatch() { screen = .watch }
    func showSpike() { screen = .spike }

    // MARK: Welt (W-1)

    /// Alle gebauten Regionen. Heute eine; die Liste ist die Stelle, an der
    /// Region 2 (0.70.0) dazukommt.
    var campaigns: [CampaignConfig] { [campaign] }

    func worldState(_ region: WorldRegion) -> WorldRegionState {
        world?.state(of: region, campaigns: campaigns, progress: progress) ?? .locked(.expansion)
    }

    /// Die nächste Region, deren Wolken aufgehen sollen, und die noch keiner sah.
    var pendingReveal: String? {
        world?.pendingReveals(campaigns: campaigns, progress: progress, seen: seenRegions).first
    }

    /// Einmal gezeigt, nie wieder (D-356).
    func markRevealed(_ region: String) {
        worldMemory.markSeen(region)
        seenRegions = worldMemory.seen
    }

    /// Die Region des gewählten Knotens; ohne Treffer die erste.
    var currentRegion: String? {
        world?.region(containing: selectedNode, campaigns: campaigns)?.id ?? world?.regions.first?.id
    }

    /// Sterne aller gebauten Regionen und was sie zusammen hergeben.
    var worldStars: (earned: Int, maximum: Int) {
        var earned = 0, maximum = 0
        for region in campaigns {
            earned += region.nodes.reduce(0) { $0 + progress.stars(for: $1.id) }
            maximum += region.maximumStars
        }
        return (earned, maximum)
    }

    /// „Spielen“ im Hauptmenü. Ohne Avatar erst der Aufbau, ohne Welt wie früher
    /// die Regionskarte.
    func showWorld() {
        justImproved = nil
        guard avatar != nil else { return showMap() }
        guard world != nil else { return showMap() }
        worldEntry = nil
        mapArrival = false
        screen = .world
    }

    /// Die Fahrt hinein ist am Schnitt angekommen: Die Regionskarte übernimmt.
    /// Nur eine betretbare Region öffnet; die Karte zeigt Gesperrtes ohne Fahrt,
    /// dies ist die zweite Sicherung dahinter.
    @discardableResult
    func enterRegion(_ id: String) -> Bool {
        guard avatar != nil, let region = world?.region(id), worldState(region).isEnterable else { return false }
        worldEntry = nil
        mapArrival = true
        screen = .map
        return true
    }

    /// „Welt“ auf der Regionskarte: zurück mit der Fahrt heraus.
    func leaveRegion() {
        guard world != nil else { return showMenu() }
        justImproved = nil
        worldEntry = currentRegion
        mapArrival = false
        screen = .world
    }

    func finishMapArrival() { mapArrival = false }
    func finishWorldEntry() { worldEntry = nil }

    /// Ohne Avatar führt jeder Weg zur Karte erst durch den Aufbau.
    func showMap() {
        justImproved = nil
        screen = avatar == nil ? .setup : .map
    }

    /// Startet nur, was die Regeln öffnen. Die Karte zeigt gesperrte Knoten
    /// ohne Startknopf; dies ist die zweite Sicherung dahinter.
    func start(_ nodeID: String, stage: MissionStage = .normal) {
        guard avatar != nil else { return showMap() }
        guard let node = campaign.node(nodeID), state(of: node).isPlayable else { return }
        guard stage == .normal || veteranOpen(nodeID) else { return }
        self.stage = stage
        selectedNode = nodeID
        justImproved = nil
        resume = nil
        screen = .battle(node: nodeID)
    }

    func mission(for nodeID: String) -> BalanceConfig? {
        guard let name = campaign.node(nodeID)?.mission else { return nil }
        return try? BalanceConfig.bundledMission(named: name)
    }

    /// Veteran-Stufe offen: Hauptmission mit Veteran-Block, auf Normal gewonnen (D-148).
    func veteranOpen(_ nodeID: String) -> Bool {
        guard let node = campaign.node(nodeID), node.kind != .side, progress.stars(for: nodeID) > 0 else { return false }
        return mission(for: nodeID)?.veteran != nil
    }

    /// Die Mission, wie sie gespielt wird: auf der gewählten Stufe, mit dem Volk,
    /// falls eins gewählt ist. Die Simulation bekommt eine fertige Konfiguration
    /// und kennt weder Völker noch Stufen.
    func battleMission(for nodeID: String) -> BalanceConfig? {
        guard let base = mission(for: nodeID), var mission = base.stage(stage) else { return nil }
        if let race, let raceConfig = races?[race] {
            // Der volksweite passive Bonus bleibt (z. B. Zwergen-Wachturm).
            mission = mission.applying(raceConfig)
        }
        guard let hero = selectedHero else { return mission }
        // Die individuelle aktive Fähigkeit kommt vom festen Helden und seiner
        // gespeicherten Meisterschaft – nie aus frei wählbaren kosmetischen Slots.
        return mission.applying(hero: hero, progress: avatar?.heroProgress ?? [])
    }

    // MARK: Avatar

    /// Der erste Held wird fest gewählt: Brokk oder Lyra. Namen, Porträt und
    /// Klasse kommen immer aus der unveränderlichen Heldendefinition.
    @discardableResult
    func createAvatar(heroID: HeroID) -> Bool {
        guard avatar == nil,
              let heroes,
              heroes.isUnlocked(heroID, stars: progress.totalStars) else { return false }
        let created = Avatar(heroID: heroID)
        avatar = created
        save.avatar = created
        persist()
        guard screen == .setup else { return true }
        if let node = continueNode {
            start(node.id)
        } else {
            showMap()
        }
        return true
    }

    /// Kompatibilität für Debug-Starts und alte UI-Testhelfer; die Eingaben
    /// Name und Portrait können keine eigene Figur mehr erzeugen.
    @discardableResult
    func createAvatar(race: Race, name: String, portrait: String) -> Bool {
        createAvatar(heroID: HeroID.legacy(race: race, portrait: portrait))
    }

    var selectedHero: HeroDefinition? { avatar.flatMap { heroes?.hero($0.heroID) } }

    var allHeroes: [HeroDefinition] { heroes?.heroes ?? [] }

    func isHeroUnlocked(_ id: HeroID) -> Bool {
        if avatar?.unlockedHeroes.contains(id) == true { return true }
        return heroes?.isUnlocked(id, stars: progress.totalStars) ?? (id == .brokk || id == .lyra)
    }

    /// Auswahl eines bereits freigeschalteten Helden. Der Fortschritt aller
    /// Figuren bleibt erhalten; ein Heldenwechsel setzt keine Skill-Stufe zurück.
    @discardableResult
    func chooseHero(_ id: HeroID) -> Bool {
        guard var current = avatar, isHeroUnlocked(id), let definition = heroes?.hero(id) else { return false }
        if current.heroID == id { return true }
        var changed = Avatar(heroID: definition.id)
        changed.masteryPoints = current.masteryPoints
        changed.heroProgress = current.heroProgress
        changed.unlockedHeroes = HeroID.allCases.filter {
            current.unlockedHeroes.contains($0) || $0 == id
        }
        // Legacy-Felder bleiben nur lesbar, sie haben keine Wirkung mehr.
        changed.talents = current.talents
        changed.equipment = current.equipment
        changed.forge = current.forge
        changed.appearance = current.appearance
        current = changed
        avatar = current
        save.avatar = current
        persist()
        return true
    }

    var masteryPoints: Int { avatar?.masteryPoints ?? 0 }

    func heroSkillLevel(_ skillID: String, for heroID: HeroID) -> Int {
        guard let heroes, let avatar else { return 1 }
        return heroes.level(of: skillID, for: heroID, in: avatar.heroProgress)
    }

    func heroSkillCost(_ skillID: String, for heroID: HeroID) -> Int? {
        guard let heroes, let avatar else { return nil }
        return heroes.costToUpgrade(skillID: skillID, for: heroID, in: avatar.heroProgress)
    }

    @discardableResult
    func upgradeHeroSkill(_ skillID: String, for heroID: HeroID) -> Bool {
        guard var changed = avatar, let heroes else { return false }
        let unlockStars = changed.unlockedHeroes.contains(heroID)
            ? max(progress.totalStars, heroes.hero(heroID)?.unlockStars ?? 0)
            : progress.totalStars
        guard heroes.upgrade(skillID: skillID, for: heroID, stars: unlockStars,
                             points: &changed.masteryPoints, progress: &changed.heroProgress) else { return false }
        avatar = changed
        save.avatar = changed
        persist()
        return true
    }

    /// Rang bleibt ein Kampagnenwert und wird nicht pro Held verändert.
    var rank: Int { races?.rank(stars: progress.totalStars) ?? 1 }

    var avatarNews: String? { newHeroWaiting ? AvatarTexts.newHero : nil }

    /// Wohin „Zurück“ im Avatar-Menü führt: dorthin, wo es geöffnet wurde.
    private(set) var avatarReturn: Screen = .menu

    /// Öffnet das Avatar-Menü aus Hauptmenü oder Karte.
    func openAvatar() {
        guard avatar != nil, screen == .menu || screen == .map else { return }
        avatarReturn = screen
        avatarSection = newHeroWaiting ? .heroes : .skills
        newHeroWaiting = false
        screen = .avatar
    }

    func closeAvatar() {
        guard screen == .avatar else { return }
        screen = avatarReturn
    }

    // MARK: Ergebnis

    struct MissionResult {
        let stars: Int
        var masteryReward: String?
        var banner: String?
        var reward: String? {
            let parts = [banner.map(CampaignTexts.bannerWon), masteryReward].compactMap { $0 }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        }
        var firstVictory: FirstVictory?
    }

    struct FirstVictory {
        let newHeroes: [String]
        let nextMission: CampaignNode?
    }

    /// Banner aus dem Fortschritt (D-323).
    var banners: [String] { campaign.banners(progress: progress) }

    /// Gespeichert wird hier, beim Ergebnis, nicht beim Verlassen der App: Beendet
    /// das System die App danach, ist der Sieg trotzdem da.
    @discardableResult
    func finish(_ nodeID: String, outcome: Outcome, livesLeft: Int) -> MissionResult {
        let thresholds = mission(for: nodeID)?.mission.stars
        let stars = StarRating.stars(outcome: outcome, livesLeft: livesLeft, thresholds: thresholds)
        var result = MissionResult(stars: stars)
        let firstVictory = stars > 0 && stage == .normal && showsIntro(for: nodeID)
        let next = progress.recording(stars: stars, for: nodeID, stage: stage)
        // Veteran-Sterne bringen kein Erz für neue Sterne (D-261): gerechnet wie ein wiederholter Sieg.
        let normalAfter = stage == .veteran ? progress.stars(for: nodeID) : stars
        // Die Mission ist entschieden; fortgesetzt wird sie nicht mehr.
        let hadBattle = save.battle != nil
        save.battle = nil
        resume = nil
        // Meisterschaftsfunken kommen für jeden Sieg; neue Sterne geben extra.
        if var changed = avatar, let heroes {
            let beforePoints = changed.masteryPoints
            heroes.credit(won: outcome == .won, starsBefore: progress.stars(for: nodeID),
                          starsAfter: normalAfter, points: &changed.masteryPoints)
            let points = changed.masteryPoints - beforePoints
            if points > 0 {
                result.masteryReward = AvatarTexts.masteryGain(points)
                avatar = changed
                save.avatar = changed
            }
        }
        guard next != progress else {
            if result.reward != nil || hadBattle { persist() }
            return result
        }
        let successor = firstVictory ? campaign.nodes.first {
            $0.kind == .main && $0.requires.contains(nodeID) && !state(of: $0).isPlayable
                && campaign.state(of: $0, progress: next) == .open
        } : nil
        let bannersBefore = Set(campaign.banners(progress: progress))
        result.banner = campaign.banners(progress: next).first { !bannersBefore.contains($0) }
        let alreadyOwned = Set(avatar?.unlockedHeroes ?? [])
        let unlockedBefore = Set(heroes?.unlocked(stars: progress.totalStars).map(\.id) ?? []).union(alreadyOwned)
        progress = next
        let unlockedAfter = Set(heroes?.unlocked(stars: progress.totalStars).map(\.id) ?? []).union(alreadyOwned)
        let newHeroes = unlockedAfter.subtracting(unlockedBefore)
        if !newHeroes.isEmpty { newHeroWaiting = true }
        // Freigeschaltete Helden werden als Besitz gespeichert. Eine spätere
        // Änderung der Sternkosten nimmt dem Spieler keine bereits verdiente Figur.
        if var changed = avatar {
            changed.unlockedHeroes = HeroID.allCases.filter { unlockedAfter.contains($0) }
            avatar = changed
            save.avatar = changed
        }
        justImproved = nodeID
        save.progress = next
        persist()
        if firstVictory {
            result.firstVictory = FirstVictory(
                newHeroes: allHeroes.filter { newHeroes.contains($0.id) }.map(\.name),
                nextMission: successor
            )
        }
        return result
    }

    /// Zeigt diese Mission die stillen Zeichen des Einstiegs (P2-8)? Nur die erste
    /// Mission der Region und nur, solange sie nie gewonnen wurde: Wer sie schon
    /// geschafft hat, hat das Bauen und Rufen gelernt.
    func showsIntro(for nodeID: String) -> Bool {
        nodeID == campaign.nodes.first?.id && progress.stars(for: nodeID) == 0
    }

    #if DEBUG
    /// Oberflächentests: Sterne auf einem Knoten, den es noch nicht zu spielen
    /// gibt, damit ein Rang über sechs Sternen prüfbar ist, solange nur
    /// Mission 1 spielbar ist.
    func seedStarsForTests(_ stars: Int, on nodeID: String) {
        guard campaign.node(nodeID) != nil else { return }
        let next = progress.recording(stars: stars, for: nodeID)
        guard next != progress else { return }
        progress = next
        save.progress = next
        persist()
    }

    /// --e2e-erz N: Meisterschaftsfunken für Heldentests.
    func seedOreForTests(_ amount: Int) {
        guard var changed = avatar else { return }
        changed.masteryPoints = min(heroes?.maxPoints ?? 9_999, max(0, amount))
        avatar = changed
        save.avatar = changed
        persist()
    }

    #endif

    private func persist() {
        guard let store else { return }
        do {
            try store.save(save, allowed: writable)
            Self.log.notice("Spielstand geschrieben, Avatar \(self.save.avatar == nil ? "fehlt" : "da", privacy: .public)")
        } catch {
            Self.log.error("Spielstand nicht geschrieben: \(String(describing: error), privacy: .public)")
        }
    }
}
