import OddlingsCore
import SpriteKit
import UIKit

/// Zeigt, was die Simulation tut (WP-11). Die Szene liest Zustand und
/// Ereignisse und ändert nichts davon (Architekturregel 2). Effekte hängen an
/// Ereignissen und laufen über den `FxDirector` (Architekturregel 3, D-050);
/// was dauerhaft sichtbar ist (Türme, Gegner samt Laufhaltung, Lebensbalken,
/// Verlangsamung), folgt dem Zustand.
@MainActor
final class BattleScene: SKScene {
    let model: BattleModel
    /// Bedienung; nil beim reinen Zuschauen und in Tests ohne Eingaben.
    var controller: BattleController?
    private(set) var towerNodes: [Int: TowerNode] = [:]
    private(set) var enemyNodes: [Int: EnemyNode] = [:]
    let fx: FxDirector
    /// Ton hängt wie das Bild an Ereignissen (P2-3). Nil in Tests ohne Ton.
    var audio: AudioDirector?

    /// Alles, was beim Bildschirmwackeln mitwackelt. Die Szene selbst bleibt
    /// stehen, damit Tippen und Lagerechnung unberührt sind.
    private let world: SKNode
    private let ground = SKNode()
    let towerLayer = SKNode()
    /// Bauplätze (D-121): nur sichtbar, solange gebaut wird.
    private let zoneLayer = SKNode()
    private var zoneTiles: [Cell: SKSpriteNode] = [:]
    private(set) var zonesShown = false
    private var zonesOccupied: Set<Cell> = []
    /// Zelle, um die die Bauplätze gerade leuchten (D-157); nil = alle gedämpft.
    private var zonesFocus: Cell??
    /// Fundamente und Schatten aller Türme (D-120), unter den Türmen und unter
    /// der Auswahl, damit die Markierung darüber lesbar bleibt.
    private let shadeLayer = SKNode()
    /// Licht des Kampfplatzes; Türme und Festung werden damit getönt.
    private let light: SKColor?
    let enemyLayer = SKNode()
    let effectLayer: SKNode
    /// Torburg; intern lesbar für die Lageprüfung (Grafik 11).
    let fortress = SKShapeNode()
    private let fortressHit = SKShapeNode()
    private var fortressRest = CGPoint.zero
    private let selectionLayer = SKNode()
    private var shownSelection: BattleController.Selection = .none
    /// Was im nächsten Abgleich mit Auftritt erscheint. Nach einer neuen
    /// Bildschirmgröße entstehen die Nodes neu, dann ohne Auftritt.
    private var pendingSpawns: Set<Int> = []
    /// Der Hinweis auf die Panzerung kommt einmal je Mission, auch über einen
    /// Neustart hinweg: Wer neu anfängt, hat ihn schon gelesen (P2-10).
    private var armorHintShown = false
    private var healHintShown = false
    /// „Sporenfunke!“ springt beim ersten Funken jeder Mission auf (P2-8).
    private var sparkCalloutShown = false
    /// Was vom Einstieg gerade auf der Karte steht (Hand).
    private var shownGuide: BattleGuide.Shown = .none
    private var pendingBuilds: Set<Int> = []
    private(set) var layout: BoardLayout
    /// Der Weg, wie er gezeichnet wird: mit Bögen an den Ecken (A-1). Die
    /// Simulation rechnet weiter auf `model.sim.map.path`. Weg 0.
    let pathView: PathView
    /// Alle Wege (A-9), Weg 0 zuerst; ein Gegner läuft auf dem seines `route`.
    let pathViews: [PathView]
    /// Pfeil je Weg am Eingang (A-9, D-243), nur mit mehr als einem Weg; er
    /// leuchtet, solange die nächste Welle auf diesem Weg wartet.
    private(set) var entranceArrows: [SKShapeNode] = []
    private let entranceLayer = SKNode()
    /// Gezählt für Tests und den Zähler `fx.stats`: Bilder, in denen zwei Gegner
    /// fast deckungsgleich standen (nur Debug-Bau).
    private(set) var stackedFrames = 0
    /// Wie lange jedes Paar schon deckungsgleich steht, Schlüssel aus beiden Kennungen.
    private var stackedPairs: [Int: TimeInterval] = [:]
    private var field: CGFloat { layout.field }
    private var lastTime: TimeInterval?
    /// Ereignisse des letzten Bildes, für Tests.
    private(set) var lastEvents: [Event] = []
    /// Rechenzeit je Abschnitt (L-1, D-301) und Bildrate für die Anzeige (D-303).
    let profile = FrameProfile()
    let meter = FrameMeter()
    /// Gegnerarten, die schon einmal in der Szene standen (Zuordnung von Rucklern).
    private var shownKinds: Set<EnemyKind> = []
    /// Flieger, die bisher erschienen sind (für den E2E-Test, siehe `artSummary`).
    private var flyersShown = 0
    /// Gegner, die gerade im Stollen verschwunden sind, und wie viele bisher (R2-D Teil 2, E2E).
    var enemiesHidden: Int { enemyNodes.values.filter { $0.exposure == 0 }.count }
    private var hiddenIDs: Set<Int> = []
    private var hiddenShown: Int { hiddenIDs.count }
    #if DEBUG
    private var probe: FxProbe?
    private var contactSheet: ContactSheetProbe?
    /// Größte Abweichung des Bilds von der Regelposition in diesem Bild, in Feldern.
    private(set) var frameDeviation: Double = 0
    #endif

    /// Wer auf den Wachtürmen steht, nach dem Volk des Avatars (D-185).
    let guardFigure: GuardFigure

    init(model: BattleModel, guardFigure: GuardFigure = .dwarf) {
        self.model = model
        self.guardFigure = guardFigure
        let size = CGSize(width: 844, height: 390)
        let layout = BoardLayout.battle(size: size, map: model.sim.map)
        self.layout = layout
        light = BattlefieldLight.color(missionID: model.sim.config.mission.id)
        pathViews = model.sim.map.routes.map { PathView(path: $0, radius: FxStyle.pathCornerRadius) }
        pathView = pathViews[0]
        let world = SKNode(), effects = SKNode()
        self.world = world
        effectLayer = effects
        fx = FxDirector(layer: effects, world: world, field: layout.field)
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = BattleStyle.background
        #if DEBUG
        probe = FxProbe.fromArguments(mission: model.sim.config.mission.id)
        contactSheet = ContactSheetProbe.fromArguments(mission: model.sim.config.mission.id)
        #endif
        // Alle Bilder der Mission jetzt, nicht beim ersten Auftritt (L-1, D-304).
        BattleSprites.preload(for: model.sim.config, guardFigure: guardFigure)
        addChild(world)
        for (layer, z) in [(ground, 0), (zoneLayer, 2), (shadeLayer, 3), (entranceLayer, 4), (selectionLayer, 5), (towerLayer, 10), (enemyLayer, 20), (effectLayer, 30)] {
            layer.zPosition = CGFloat(z)
            world.addChild(layer)
        }
        layoutMap()
        fx.onCombo = { [weak self] point in self?.combo(at: point) }
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { fatalError("nicht benutzt") }

    override func didChangeSize(_ oldSize: CGSize) { layoutMap() }

    override func update(_ currentTime: TimeInterval) {
        let frameTime = lastTime.map { currentTime - $0 } ?? 0
        lastTime = currentTime
        // Ein langes Bild entsteht im Bild davor: Rechnen und Zeichnen nach dem
        // letzten Aufruf. Deshalb geht das Profil des vorigen Bildes mit.
        meter.add(frameTime, sceneMS: profile.last.totalMS)
        #if DEBUG
        probe?.add(frameTime, previous: profile.last, wave: model.state.waveIndex + 1)
        #endif
        frame(after: frameTime)
        #if DEBUG
        if let contactSheet {
            contactSheet.add(frameTime, enemies: enemyNodes.count, deviation: frameDeviation,
                             stacked: stackedFrames, stats: fx.stats,
                             occluded: fx.occludedEnemies(Array(enemyNodes.values)), offTarget: longestOffTarget)
        }
        #endif
    }

    /// Ein Bild: fällige Schritte rechnen, Effekte auslösen, Zustand zeigen.
    /// Eigene Methode, damit Tests ohne Bildschirm Bilder erzeugen können.
    func frame(after frameTime: TimeInterval) {
        profile.begin()
        let events = profile.measure(.simulation) { model.advance(by: frameTime) }
        lastEvents = events
        // Angehalten steht auch jeder Effekt; bei 2× laufen Effekte in Echtzeit.
        let fxTime = model.paused ? 0 : min(frameTime, BattleStyle.maxCatchUp)
        let moods = audio?.stats.moods
        profile.measure(.events) {
            // Was in diesem Takt erscheint, kann im selben Takt schon schießen oder
            // getroffen werden: Seine Node muss stehen, bevor der Pfeil sie sucht.
            addNewPieces()
            // Effekte vor dem Abgleich, solange getötete Gegner noch eine Node haben.
            for event in events { play(event) }
        }
        if let moods, audio?.stats.moods != moods { profile.noteMusicChanged() }
        profile.measure(.sync) { sync(dt: fxTime) }
        profile.measure(.effects) { fx.advance(by: fxTime) }
        profile.measure(.interface) {
            controller?.afterFrame(events: events, dt: fxTime)
            showSelection()
            showBuildZones(dt: min(frameTime, BattleStyle.maxCatchUp))
            showEntranceArrows()
            showGuide()
        }
        profile.end(events: events.count, enemies: enemyNodes.count)
    }

    func restart() {
        model.restart()
        meter.reset()
        #if DEBUG
        // Der Retry-Test liest den frisch zurückgesetzten HUD-Zustand aus.
        // Bei Zeitraffer würde die erste Welle schon während des Accessibility-
        // Snapshots starten. Nur dieser Debug-Test hält deshalb die Simu-Uhr an.
        if ProcessInfo.processInfo.arguments.contains("--e2e-neustart-anhalten") {
            model.timeScale = 0
        }
        #endif
        audio?.startBattle()
        fx.reset()
        clearPieces()
        sparkCalloutShown = false
        shownGuide = .none
        controller?.restart()
        sync(dt: 0)
        showSelection()
    }

    /// Hand des Einstiegs auf die Zelle, die der Guide nennt. Sie fängt kein
    /// Tippen ab: Die Szene sucht die Zelle aus der Lage, nicht aus der Node.
    private func showGuide() {
        let now = controller?.guide.shown ?? .none
        guard now != shownGuide else { return }
        shownGuide = now
        if case .build(let cell) = now {
            fx.guideTap(at: toScene(cell.center))
        } else {
            fx.clearGuide()
        }
    }

    /// Erster Sporenfunke der Mission: das Wort, beim ersten Mal überhaupt mit
    /// dem Satz, der die Synergie benennt (K8).
    private func combo(at point: CGPoint) {
        guard !sparkCalloutShown else { return }
        sparkCalloutShown = true
        // Nicht unter die Schilder der Kopfleiste (D-180).
        fx.sparkCallout(at: point, sentence: controller?.guide.takeSparkSentence() == true,
                        bounds: CGSize(width: size.width, height: max(0, size.height - BattleStyle.boardTop)))
    }

    private func clearPieces() {
        towerLayer.removeAllChildren()
        shadeLayer.removeAllChildren()
        enemyLayer.removeAllChildren()
        towerNodes = [:]
        enemyNodes = [:]
        pendingSpawns = []
        pendingBuilds = []
    }

    // MARK: Eingabe

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        if controller?.aiming == true {
            controller?.cast(at: layout.fieldPoint(atScene: location))
        } else {
            controller?.tap(layout.cell(atScene: location))
        }
        showSelection()
    }

    /// Markierung der gewählten Zelle und Reichweite. Nur neu gebaut, wenn sich
    /// die Auswahl ändert, nicht in jedem Bild.
    private func showSelection() {
        let selection = controller?.selection ?? .none
        guard selection != shownSelection else { return }
        shownSelection = selection
        selectionLayer.removeAllChildren()
        let cell: Cell?
        switch selection {
        case .none: cell = nil
        case .cell(let c, _): cell = c
        case .tower: cell = controller?.selectedTower?.cell
        case .aiming: cell = nil
        }
        guard let cell else { return showPreview(.none) }
        // Gemalt (A-5); die Linien bleiben nur als Rückfall, falls der Streifen fehlt.
        if let mark = GroundMarks.cell(field: field) {
            mark.position = toScene(cell.center)
            selectionLayer.addChild(mark)
        } else {
            let mark = SKShapeNode(rectOf: CGSize(width: field, height: field), cornerRadius: field * 0.12)
            mark.strokeColor = BattleStyle.selection
            mark.lineWidth = max(2, field * 0.05)
            mark.position = toScene(cell.center)
            selectionLayer.addChild(mark)
        }
        if let preview = controller?.previewRange {
            let radius = CGFloat(preview.range) * field
            if let ring = GroundMarks.range(radius: radius, field: field) {
                ring.position = toScene(preview.center)
                selectionLayer.addChild(ring)
            } else {
                let ring = SKShapeNode(circleOfRadius: radius)
                ring.strokeColor = BattleStyle.selection.withAlphaComponent(BattleStyle.rangeRingAlpha)
                ring.lineWidth = max(1.5, field * 0.03)
                ring.position = toScene(preview.center)
                selectionLayer.addChild(ring)
            }
            // Reichweite als Weg im Kreis (D-156): Was leuchtet, erreicht der Turm.
            let line = CGMutablePath()
            // Alle Wege (A-9): Was leuchtet, erreicht der Turm, gleich auf welchem Weg.
            for route in model.sim.map.routes {
                for piece in PathCoverage.pieces(of: route, around: preview.center, radius: preview.range) {
                    line.addLines(between: piece.map(toScene))
                }
            }
            let cover = SKShapeNode(path: line)
            cover.name = Self.coverageName
            cover.strokeColor = BattleStyle.coverageColor
            cover.lineWidth = BattleStyle.coverageWidth * field
            cover.lineCap = .round
            cover.lineJoin = .round
            selectionLayer.addChild(cover)
        }
        showPreview(selection)
    }

    /// Für den E2E-Test (A-5): welche Bilder die Türme zeigen und wie die Auswahl
    /// gezeichnet ist, z. B. `towers=tower_watch_volley selection=gemalt`, dazu die
    /// Schützen (A-5 Teil 3): Zahl, davon mit Ziel, davon zum Ziel blickend.
    var artSummary: String {
        let pictures = towerNodes.keys.sorted().compactMap { towerNodes[$0]?.pictureName }
        // Flieger (R2-B Teil 2): wie viele gerade über dem Boden schweben, und wie viele bisher
        // erschienen sind. Im Zeitraffer ist eine Welle Flieger schneller vorbei, als XCUITest die
        // Beschriftung liest (Lauf 47996207942); die Summe verpasst keinen.
        let flying = enemyNodes.values.filter { $0.lift > 0 }.count
        return "towers=\(pictures.joined(separator: ",")) selection=\(selectionStyle) \(aimSummary) flieger=\(flying) fliegerbisher=\(flyersShown)"
            + " imberg=\(enemiesHidden) imbergbisher=\(hiddenShown)"
    }

    /// `schuetzen=2 zielen=1 treffen=1 elfen=0 elfenbilder=1`: Schützen, davon mit Ziel, davon mit
    /// dem Bild in Richtung ihres Ziels, davon Elfen (D-185), und ob die Elfenbilder da sind.
    var aimSummary: String {
        let shooters = towerNodes.keys.sorted().flatMap { towerNodes[$0]?.shooters ?? [] }
        let aiming = shooters.filter { $0.goal != nil }
        return "schuetzen=\(shooters.count) zielen=\(aiming.count) treffen=\(aiming.filter(\.onTarget).count)"
            + " elfen=\(shooters.filter { $0.figure == .elf }.count)"
            + " elfenbilder=\(ShooterNode.complete(.elf) ? 1 : 0)"
    }

    #if DEBUG
    /// Wie lange ein Schütze schon mit Ziel woanders hinsieht (Turm-ID → Sekunden),
    /// und die längste solche Zeit seit dem Start: Die Messung „Schütze blickt
    /// aufs Ziel“ für Tests und Kontaktabzug (D-189).
    private var offTarget: [Int: Double] = [:]
    private(set) var longestOffTarget: Double = 0

    private func noteAim(_ node: TowerNode, dt: Double) {
        let wrong = node.shooters.contains { !$0.onTarget }
        let held = wrong ? (offTarget[node.towerID] ?? 0) + dt : 0
        offTarget[node.towerID] = held
        longestOffTarget = max(longestOffTarget, held)
    }
    #endif

    /// Für Tests und den E2E-Zähler: was die Auswahl zeigt („gemalt“ oder „linien“).
    /// Der leuchtende Weg (A-2) und die Vorschau sind keine Auswahlmarke und zählen nicht.
    var selectionStyle: String {
        let marks = selectionLayer.children.filter { $0.name != Self.coverageName && $0.name != Self.previewName }
        if marks.isEmpty { return "leer" }
        return marks.allSatisfy { $0 is SKSpriteNode } ? "gemalt" : "linien"
    }

    static let previewName = "build.preview"
    static let coverageName = "range.coverage"

    /// Der Turm halb durchsichtig an seinem Platz, bevor er bezahlt ist (A-2,
    /// P1, D-155); beim Aufwerten das Bild der nächsten Stufe über dem Turm.
    /// Kein Schatten, keine eigene Rechnung: dasselbe Bild wie der echte Turm,
    /// im selben Licht, nur blass. Liegt in der Turmebene, damit Nachbartürme
    /// davor und dahinter richtig stehen.
    private func showPreview(_ selection: BattleController.Selection) {
        towerLayer.childNode(withName: Self.previewName)?.removeFromParent()
        previewPicture = nil
        let ghost: SKNode
        let cell: Cell
        switch selection {
        case .cell(let c, let kind?):
            previewPicture = BattleSprites.towerName(kind)
            ghost = BattleSprites.tower(kind, field: field)
            cell = c
        case .tower(_, _, true, _):
            // Vor einer Spezialisierung zeigt die Vorschau die neue Gestalt (A-5, G7).
            guard let tower = controller?.selectedTower, tower.specialization == nil else { return }
            let name = BattleSprites.towerName(tower.kind, level: tower.level + 1,
                                               specialization: controller?.armedSpecialization)
            guard let texture = BattleSprites.texture(named: name) else { return }
            previewPicture = name
            ghost = BattleSprites.tower(tower.kind, field: field)
            for case let sprite as SKSpriteNode in ghost.children { sprite.texture = texture }
            cell = tower.cell
        default:
            return
        }
        ghost.name = Self.previewName
        for case let sprite as SKSpriteNode in ghost.children {
            sprite.color = light ?? .white
            sprite.colorBlendFactor = light == nil ? 0 : 1
        }
        ghost.alpha = BattleStyle.previewAlpha
        ghost.position = toScene(cell.center)
        // Knapp vor dem Turm derselben Zelle, sonst in der Reihe nach Höhe.
        ghost.zPosition = 1 - ghost.position.y / max(size.height, 1) + 0.001
        towerLayer.addChild(ghost)
    }

    /// Für Tests: welches Bild die Vorschau zeigt.
    private(set) var previewPicture: String?
    /// Für Tests: der Vorschau-Turm, wenn einer steht.
    var previewNode: SKNode? { towerLayer.childNode(withName: Self.previewName) }
    var coverageNode: SKNode? { selectionLayer.childNode(withName: Self.coverageName) }
    /// Für Tests: Deckkraft des Bauplatzes einer Zelle, nil ohne Bauplatz.
    func zoneAlpha(at cell: Cell) -> CGFloat? { zoneTiles[cell]?.alpha }

    /// Bauplätze nur beim Bauen (D-121): vor der ersten Welle und solange eine
    /// leere Zelle gewählt ist. Sonst bleibt die gemalte Wiese frei. Belegte
    /// Zellen zeigen kein Feld, denn dort steht schon ein Turm.
    private func showBuildZones(dt: TimeInterval) {
        let wanted = wantsBuildZones
        if wanted {
            let occupied = Set(model.state.towers.map(\.cell))
            if occupied != zonesOccupied {
                zonesOccupied = occupied
                for (cell, tile) in zoneTiles { tile.isHidden = occupied.contains(cell) }
            }
            // Nur bei neuer Auswahl, nicht in jedem Bild: 120 Kacheln.
            let focus: Cell? = if case .cell(let cell, _) = controller?.selection { cell } else { nil }
            if zonesFocus != .some(focus) {
                zonesFocus = .some(focus)
                for (cell, tile) in zoneTiles { tile.alpha = CGFloat(BuildZoneFocus.alpha(of: cell, focus: focus)) }
            }
        }
        zonesShown = wanted
        // Auf- und Abblenden im Bildtakt, auch in der Pause: Bauen geht dort ja auch.
        let target: CGFloat = wanted ? 1 : 0
        let step = fx.reduceMotion ? 1 : CGFloat(dt / BattleStyle.buildZoneFade)
        zoneLayer.alpha += max(-step, min(step, target - zoneLayer.alpha))
    }

    /// Eigene Eigenschaft, damit Tests die Regel ohne Bildwechsel prüfen.
    var wantsBuildZones: Bool {
        guard let controller, controller.interactive else { return false }
        if case .cell = controller.selection { return true }
        return controller.wave == 0 && controller.outcome == nil
    }

    // MARK: Karte

    /// Abgerundetes Feld, einmal je Größe gezeichnet; alle Bauplätze teilen es.
    private func buildZoneTexture(side: CGFloat) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side))
        let image = renderer.image { _ in
            BattleStyle.buildZone.setFill()
            UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: side, height: side),
                         cornerRadius: side * BattleStyle.buildZoneCorner).fill()
        }
        return SKTexture(image: image)
    }

    /// Felder → Punkte. Die Karte zählt y von oben, SpriteKit von unten.
    private func toScene(_ point: Point) -> CGPoint { layout.scenePoint(point) }

    private func layoutMap() {
        guard size.width > 0, size.height > 0 else { return }
        let map = model.sim.map
        layout = BoardLayout.battle(size: size, map: map)

        ground.removeAllChildren()
        let painted = BattleSprites.ground(missionID: model.sim.config.mission.id, layout: layout)
        if let painted { ground.addChild(painted) }
        let inset = BattleStyle.buildZoneInset * field
        zoneLayer.removeAllChildren()
        zoneTiles = [:]
        zonesOccupied = []
        zonesFocus = nil
        let tileTexture = buildZoneTexture(side: field - 2 * inset)
        for cell in map.buildableCells {
            let tile = SKSpriteNode(texture: tileTexture)
            tile.size = CGSize(width: field - 2 * inset, height: field - 2 * inset)
            tile.position = toScene(cell.center)
            zoneLayer.addChild(tile)
            zoneTiles[cell] = tile
        }
        zonesShown = wantsBuildZones
        zoneLayer.alpha = zonesShown ? 1 : 0
        if painted == nil {
            let line = CGMutablePath()
            for route in map.routes {
                for (index, point) in route.points.enumerated() {
                    if index == 0 { line.move(to: toScene(point)) } else { line.addLine(to: toScene(point)) }
                }
            }
            let pathNode = SKShapeNode(path: line)
            pathNode.strokeColor = BattleStyle.path
            pathNode.lineWidth = BattleStyle.pathWidth * field
            pathNode.lineCap = .round
            pathNode.lineJoin = .round
            ground.addChild(pathNode)
        }

        layoutEntranceArrows(map: map)

        // Die Torburg steht am Wegende, das Tor zum Weg (Grafik 11, D-191). Der
        // Knoten sitzt im Tor, dorthin laufen Durchbrüche; das Bild steht auf seinem Fuß.
        let end = map.path.points[map.path.points.count - 1]
        let gate = FortressPlacement.gate(pathEnd: end, mapWidth: map.width)
        let footPoint = FortressPlacement.foot(pathEnd: end, mapWidth: map.width)
        let foot = CGPoint(x: (footPoint.x - gate.x) * field, y: -(footPoint.y - gate.y) * field)
        fortress.path = CGPath(roundedRect: CGRect(x: foot.x - field * 0.8, y: foot.y - field * 0.3,
                                                   width: field * 1.6, height: field * 2.0),
                               cornerWidth: field * 0.2, cornerHeight: field * 0.2, transform: nil)
        fortress.removeAllChildren()
        if let picture = BattleSprites.fortress(field: field, skin: model.sim.config.map.fortressSkin) {
            // Das Bild ersetzt die Form; die Form bleibt als unsichtbarer Träger
            // für das Aufblitzen bei einem Durchbruch.
            fortress.fillColor = .clear
            fortress.strokeColor = .clear
            picture.position = foot
            if let light {
                picture.color = light
                picture.colorBlendFactor = 1
            }
            fortress.addChild(picture)
            // Schatten aus derselben Sonne, unter dem Bild wie bei den Türmen (D-120, D-191).
            if let shadow = BattleSprites.fortressShadow(field: field) {
                shadow.position = foot
                shadow.zPosition = -1
                fortress.addChild(shadow)
            }
        } else {
            fortress.fillColor = BattleStyle.fortress
            fortress.strokeColor = .black
        }
        fortress.position = toScene(gate)
        fortress.zPosition = BattleStyle.fortressZ
        fortressRest = fortress.position
        fortressHit.path = fortress.path
        fortressHit.fillColor = BattleStyle.leak
        fortressHit.strokeColor = .clear
        fortressHit.alpha = 0
        fortress.addChild(fortressHit)
        fortress.removeFromParent()
        ground.addChild(fortress)

        // Größen hängen am Feld: bei neuer Größe alles neu aufbauen.
        fx.reset()
        fx.field = field
        clearPieces()
        shownSelection = .none
        // Die Hand ging mit `fx.reset`; das nächste Bild stellt sie neu an ihre Zelle.
        shownGuide = .none
        sync(dt: 0)
        // Die Mauer kommt sonst nur mit `barrierRaised`. Nach neuer Größe und in
        // einer fortgesetzten Mission (P2-2) steht sie schon im Zustand.
        if let barrier = model.state.ability.barrier { raiseWall(at: barrier.distance, route: barrier.route) }
        // Die Lawine liegt, sobald ihre Welle begonnen hat (D-416); ohne Auftritt.
        if model.sim.map.avalancheHasFallen(waveIndex: model.state.waveIndex) { dropAvalanche(animated: false) }
        showSelection()
    }

    // MARK: Zustand

    /// Ein Pfeil je Weg kurz hinter dem Kartenrand, in Laufrichtung gedreht.
    /// Mit nur einem Weg gibt es keinen: Dort ist der Eingang nie eine Frage.
    private func layoutEntranceArrows(map: MissionMap) {
        entranceLayer.removeAllChildren()
        entranceArrows = []
        guard map.routes.count > 1 else { return }
        let length = BattleStyle.entranceArrowLength * field
        for route in map.routes {
            let along = Self.entryDistance(route, width: Double(map.width), height: Double(map.height))
                + BattleStyle.entranceArrowInset
            let at = route.position(at: min(along, route.length))
            let ahead = route.position(at: min(along + 0.1, route.length))
            let from = toScene(at), to = toScene(ahead)
            let arrow = SKShapeNode(path: Self.arrowPath(length: length))
            arrow.fillColor = BattleStyle.entranceArrowFill
            arrow.strokeColor = BattleStyle.entranceArrowLine
            arrow.lineWidth = max(1.5, field * 0.07)
            arrow.lineJoin = .round
            arrow.position = from
            arrow.zRotation = atan2(to.y - from.y, to.x - from.x)
            arrow.isHidden = true
            entranceLayer.addChild(arrow)
            entranceArrows.append(arrow)
        }
        showEntranceArrows()
    }

    /// Wie weit ein Weg außerhalb der Karte beginnt: Strecke bis zum ersten
    /// Punkt im Feld, in Zehntelfeldern abgeschritten.
    static func entryDistance(_ route: PathGeometry, width: Double, height: Double) -> Double {
        var along = 0.0
        while along < route.length {
            let point = route.position(at: along)
            if point.x >= 0, point.x <= width, point.y >= 0, point.y <= height { return along }
            along += 0.1
        }
        return 0
    }

    /// Dicker Pfeil nach rechts mit dem Mittelpunkt im Ursprung.
    private static func arrowPath(length: CGFloat) -> CGPath {
        let half = length / 2, shaft = length * 0.16, head = length * 0.36, neck = length * 0.05
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -half, y: -shaft))
        path.addLine(to: CGPoint(x: neck, y: -shaft))
        path.addLine(to: CGPoint(x: neck, y: -head))
        path.addLine(to: CGPoint(x: half, y: 0))
        path.addLine(to: CGPoint(x: neck, y: head))
        path.addLine(to: CGPoint(x: neck, y: shaft))
        path.addLine(to: CGPoint(x: -half, y: shaft))
        path.closeSubpath()
        return path
    }

    /// Pfeile der Wege, auf denen die wartende Welle kommt; sie atmen, ohne
    /// Bewegung bei „Bewegung reduzieren“ stehen sie ruhig.
    private func showEntranceArrows() {
        guard !entranceArrows.isEmpty else { return }
        let routes = model.state.nextWaveTick == nil ? [] : (controller?.forecast?.routes ?? [])
        let pulse = fx.reduceMotion ? 1
            : BattleStyle.entranceArrowDim + (1 - BattleStyle.entranceArrowDim)
                * CGFloat(0.5 + 0.5 * cos(2 * .pi * fx.time / BattleStyle.entranceArrowPeriod))
        for (route, arrow) in entranceArrows.enumerated() {
            arrow.isHidden = !routes.contains(route)
            arrow.alpha = pulse
        }
    }

    /// Gleicht Nodes mit dem Zustand ab. Danach gibt es für jeden Turm und
    /// jeden Gegner genau eine Node (Test in BattleSceneTests); sterbende und
    /// versinkende gehören dem Director.
    func sync(dt: Double) {
        let state = model.state
        var liveTowers: [Int: Bool] = [:]
        for tower in state.towers {
            liveTowers[tower.id] = true
            let node = towerNodes[tower.id] ?? makeTowerNode(tower)
            if pendingBuilds.remove(tower.id) != nil { fx.build(node) }
            node.idle(time: fx.time, still: fx.reduceMotion)
            if tower.kind == .bank, let bank = model.sim.config.bank { node.showBank(paid: tower.paid, cap: bank.cap) }
            node.show(level: tower.level, specialization: tower.specialization)
        }
        for (id, node) in towerNodes where liveTowers[id] == nil {
            node.removeFromParent()
            node.shade.removeFromParent()
            towerNodes[id] = nil
        }

        var before: [Int: Double] = [:]
        for enemy in model.previous.enemies { before[enemy.id] = enemy.distance }
        let t = model.interpolation
        let still = fx.reduceMotion
        var liveEnemies: [Int: Bool] = [:]
        for enemy in state.enemies {
            liveEnemies[enemy.id] = true
            let node = enemyNodes[enemy.id] ?? makeEnemyNode(enemy)
            let appeared = pendingSpawns.remove(enemy.id) != nil
            if appeared { node.appearedAt = fx.time }
            let from = before[enemy.id] ?? enemy.distance
            let distance = from + (enemy.distance - from) * t
            // Bogen statt Knick und eigene Spur (A-1): nur das Bild weicht ab,
            // höchstens um den Bogen und die Spurbreite.
            let here = pathViews[enemy.route ?? 0].sample(at: distance)
            if (here.curvature != 0) != node.inBend {
                node.inBend.toggle()
                if node.inBend { fx.noteBend() }
            }
            node.position = toScene(here.offset(by: node.lane))
            // Stollen (D-424): Im Berg ist die Figur weg, am Mundloch blendet sie über eine halbe
            // Feldlänge ein und aus. Aus derselben Strecke wie die Regel, also nie sichtbar, wo kein
            // Turm sie trifft.
            node.exposure = CGFloat(model.sim.map.visibility(route: enemy.route, distance: distance,
                                                              fade: BattleStyle.tunnelFade))
            if node.exposure == 0 { hiddenIDs.insert(enemy.id) }
            // Flieger über allen Läufern (D-366): sonst verdeckt ein Läufer weiter vorn die Figur in der Luft.
            node.zPosition = 1 - node.position.y / max(size.height, 1) + (node.lift > 0 ? 1 : 0)
            // Blickrichtung aus der Tangente. Links oder rechts nur, wenn sie
            // deutlich waagerecht zeigt: An senkrechten Stücken bleibt die
            // letzte Seite, statt zu flackern.
            if abs(here.dx) > FxStyle.facingThreshold { node.facing = here.dx > 0 ? 1 : -1 }
            node.turn(to: FxMath.facing(dx: here.dx, dy: here.dy, sideAngle: FxStyle.sideAngle), dt: dt)
            let phase = FxMath.phase(forID: enemy.id)
            let gait = node.hasFrames ? FxStyle.framedGait(enemy.kind) : FxStyle.gait(enemy.kind)
            // Krümmung positiv heißt im Uhrzeigersinn auf dem Bildschirm; die
            // Figur neigt sich zur Innenseite, also gegen den Drehsinn von SpriteKit.
            node.lean(towards: -here.curvature * FxStyle.bankLean(enemy.kind), dt: dt, still: still)
            var pose = FxMath.pose(distance: distance, phase: phase, gait: gait)
            let age = fx.time - node.appearedAt
            if !still, age < FxStyle.startupLife {
                // Anlaufen: zu Beginn vorgebeugt, als stoße sie sich ab.
                pose.tilt -= FxStyle.startupLean * (1 - Ease.quadOut(age / FxStyle.startupLife))
            }
            node.apply(pose, field: field, bank: node.bank)
            node.walk(distance: distance, phase: phase)
            footfalls(node, kind: enemy.kind, distance: distance, stride: gait.stride, phase: phase, still: still)
            node.show(enemy, dt: dt, stunned: (enemy.stunUntilTick ?? Int.min) > state.tick)
            if appeared {
                fx.spawn(node)
                if node.lift > 0 { audio?.play(.flyerArrived) }
                // Der Auftritt des Bosses (P3-4): Banner und tiefer Wellenklang.
                if node.isBoss {
                    fx.banner(BattleTexts.bossArrives, size: size)
                    audio?.play(.bossArrived)
                }
                if node.isArmored && !armorHintShown {
                    armorHintShown = true
                    fx.armorHint(node)
                }
            }
        }
        #if DEBUG
        countStacked(dt: dt)
        frameDeviation = 0
        for enemy in state.enemies {
            guard let node = enemyNodes[enemy.id] else { continue }
            let from = before[enemy.id] ?? enemy.distance
            let rule = toScene(model.sim.map.route(enemy.route).position(at: from + (enemy.distance - from) * t))
            frameDeviation = max(frameDeviation, Double(hypot(node.position.x - rule.x, node.position.y - rule.y) / field))
        }
        #endif
        for (id, node) in enemyNodes where liveEnemies[id] == nil {
            node.removeFromParent()
            enemyNodes[id] = nil
        }
        aimTowers(state, dt: dt, still: still)
    }

    /// Türme zielen (A-5 Teil 3, G9): Schützen drehen sich zu den Zielen des
    /// nächsten Schusses, der Kristall zeigt die Ladung. Beides fragt die
    /// Simulation (`aim`, `charge`), damit Bild und Regel dieselbe Zielwahl haben.
    /// Nach den Gegnern, damit die Schützen auf deren Platz in diesem Bild zielen.
    private func aimTowers(_ state: GameState, dt: Double, still: Bool) {
        for tower in state.towers {
            guard let node = towerNodes[tower.id] else { continue }
            switch tower.kind {
            case .watch:
                guard !node.shooters.isEmpty else { continue }
                let goals = model.sim.aim(of: tower, in: state).compactMap { enemyNodes[$0]?.aimPoint }
                node.aim(at: goals, dt: dt, still: still)
                #if DEBUG
                noteAim(node, dt: dt)
                #endif
            case .lightning:
                node.charge = CGFloat(model.sim.charge(of: tower))
                // Nach dem Ende lädt nichts mehr: sonst zögen ewig Funken ein.
                if !state.isOver, Double(node.charge) >= FxStyle.chargeMotesFrom, node.charge < 1 { fx.chargeMote(node) }
            case .spore, .bank:
                continue
            }
        }
    }

    private func addNewPieces() {
        for tower in model.state.towers where towerNodes[tower.id] == nil { _ = makeTowerNode(tower) }
        for enemy in model.state.enemies where enemyNodes[enemy.id] == nil {
            let node = makeEnemyNode(enemy)
            node.position = toScene(pathViews[enemy.route ?? 0].position(at: enemy.distance, lane: node.lane))
        }
    }

    /// Staub beim Aufsetzen (A-1): jeder n-te Schritt je Art, gezählt aus der
    /// Strecke. Ein Neustart oder Sprung zurück zählt nicht.
    private func footfalls(_ node: EnemyNode, kind: EnemyKind, distance: Double, stride: Double, phase: Double, still: Bool) {
        defer { node.lastDistance = distance }
        guard let last = node.lastDistance else { return }
        let steps = FxMath.footfalls(from: last, to: distance, stride: stride, phase: phase)
        guard steps > 0 else { return }
        let every = FxStyle.dustEvery(kind)
        let before = node.footsteps / every
        node.footsteps += steps
        if !still, node.footsteps / every > before { fx.footfall(node, size: FxStyle.dustSize(kind) * (1 + FxStyle.heftDust * Double(node.heft))) }
    }

    #if DEBUG
    /// Zwei Gegner fast an derselben Stelle (Bruchteil eines Felds): Das soll
    /// mit Spuren nicht mehr vorkommen. Zählt nur, liefert die Messung für
    /// Tests, E2E-Zähler und Kontaktabzug.
    private func countStacked(dt: TimeInterval) {
        let nodes = enemyNodes.sorted { $0.key < $1.key }
        let limit = FxStyle.stackedDistance * field
        var together: [Int: TimeInterval] = [:]
        var held = false
        for i in nodes.indices {
            for j in nodes.indices where j > i {
                let a = nodes[i].value.position, b = nodes[j].value.position
                guard hypot(a.x - b.x, a.y - b.y) < limit else { continue }
                let pair = nodes[i].key * 1_000_000 + nodes[j].key
                let time = (stackedPairs[pair] ?? 0) + dt
                together[pair] = time
                held = held || time >= FxStyle.stackedHold
            }
        }
        stackedPairs = together
        if held {
            stackedFrames += 1
            fx.noteStacked()
        }
    }
    #endif

    private func makeTowerNode(_ tower: Tower) -> TowerNode {
        let node = TowerNode(tower: tower, field: field, light: light, guardFigure: guardFigure)
        node.position = toScene(tower.cell.center)
        node.shade.position = node.position
        shadeLayer.addChild(node.shade)
        // Weiter unten heißt weiter vorn; bleibt innerhalb der eigenen Ebene.
        node.zPosition = 1 - node.position.y / max(size.height, 1)
        towerLayer.addChild(node)
        if let painted = ground.childNode(withName: BattleSprites.groundName(missionID: model.sim.config.mission.id)) as? SKSpriteNode {
            node.plant(in: painted)
        }
        towerNodes[tower.id] = node
        return node
    }

    private func makeEnemyNode(_ enemy: Enemy) -> EnemyNode {
        let stats = model.sim.config.enemies[enemy.kind]
        if shownKinds.insert(enemy.kind).inserted { profile.note(newKind: enemy.kind.rawValue) }
        let node = EnemyNode(enemy: enemy, field: field, armored: (stats?.armor ?? 0) > 0, boss: stats?.boss != nil,
                             flying: stats?.isFlying ?? false)
        if node.lift > 0 { flyersShown += 1 }
        node.lane = FxMath.lane(forID: enemy.id) * FxStyle.laneWidth(enemy.kind)
        node.heft = FxStyle.heft(toughness: model.sim.config.toughness(of: enemy))
        enemyLayer.addChild(node)
        enemyNodes[enemy.id] = node
        return node
    }

    // MARK: Ereignisse

    private func play(_ event: Event) {
        if let moment = soundMoment(for: event) { audio?.play(moment) }
        switch event {
        case .towerFired(let towerID, let targets):
            guard let tower = towerNodes[towerID] else { return }
            let hit = targets.compactMap { enemyNodes[$0] }
            switch tower.kind {
            case .watch: fx.arrow(from: tower, at: hit)
            case .lightning: fx.bolt(from: tower, through: hit)
            case .spore:
                // Mit Anhöhe (D-231): dieselbe Reichweite, die die Simulation rechnet.
                let range = model.state.towers.first { $0.id == towerID }.flatMap(model.sim.stats(of:))?.range
                fx.spores(from: tower, range: range ?? model.sim.config.stats(of: .spore, level: tower.level)?.range ?? 0)
            case .bank: break
            }
        case .bankPaid(let towerID, let gold, _):
            if let tower = towerNodes[towerID] { fx.bankPaid(tower, gold: gold) }
        case .bankEmptied(let towerID):
            if let tower = towerNodes[towerID] { fx.bankEmptied(tower) }
        case .earlyCallBonus:
            // Die Gutschrift zeigt die Goldanzeige der Oberfläche.
            break
        case .enemyDamaged(let id, _):
            if let node = enemyNodes[id] { fx.hit(node) }
        case .armorAbsorbed(let id, _):
            // Klang nur, wenn auch der Funke spielt: dieselbe Grenze je Gegner.
            if let node = enemyNodes[id], fx.armor(node) { audio?.play(.armored) }
        case .enemyKilled(let id, let reward):
            // Ab hier gehört die Node dem Director, bis sie zerplatzt ist.
            if let node = enemyNodes.removeValue(forKey: id) { fx.death(node, reward: reward) }
        case .enemyLeaked(let id, _):
            if let node = enemyNodes.removeValue(forKey: id) {
                fx.leak(node, into: fortressRest, fortress: fortress, rest: fortressRest, flash: fortressHit)
            }
        case .enemySpawned(let id):
            pendingSpawns.insert(id)
        case .towerBuilt(let id):
            pendingBuilds.insert(id)
        case .towerSold(let id, let refund):
            if let node = towerNodes.removeValue(forKey: id) { fx.sell(node, refund: refund) }
        case .towerUpgraded(let id, let level):
            if let node = towerNodes[id] {
                let specialization = model.state.towers.first { $0.id == id }?.specialization
                node.show(level: level, specialization: specialization)
                // Eine Spezialisierung ist eine neue Gestalt, keine weitere Stufe:
                // eigener Auftritt, damit man den Unterschied sieht (A-2, P3).
                if specialization != nil {
                    fx.specialize(node)
                } else {
                    fx.upgrade(node)
                }
            }
        case .targetModeChanged(let id, let mode):
            // Die Wahl steht auf dem Knopf; am Turm ein kurzer Hinweis, was sie heißt.
            if let node = towerNodes[id] {
                fx.hint(at: CGPoint(x: node.position.x, y: node.position.y + field * 0.9), text: BattleTexts.targetHint(mode))
            }
        case .waveStarted(let index):
            fx.banner("Welle \(index + 1) von \(model.sim.config.waves.count)", size: size)
        case .missionEnded(let won):
            // Das Ergebnis zeigt die Ergebnistafel der Oberfläche (BattleHUD).
            fx.clearBanner()
            if won { fx.victory(size: size) }
        case .commandRejected(let command, let reason):
            fx.rejected(at: position(of: command), text: BattleTexts.rejection(reason))
        case .abilityCast(let center, let impactTick):
            // Das Bollwerk steht sofort; es zeigt sich mit `barrierRaised`.
            guard let ability = model.sim.config.ability, ability.kind != .bulwark else { return }
            let seconds = Double(impactTick - model.state.tick) / Double(model.sim.config.simulation.ticksPerSecond)
            fx.strikeWarning(at: toScene(center), radius: ability.radius ?? 0, seconds: seconds,
                             moon: ability.kind == .moonMark)
        case .abilityImpact(let center, _):
            guard let ability = model.sim.config.ability else { return }
            fx.strikeImpact(at: toScene(center), radius: ability.radius ?? 0, moon: ability.kind == .moonMark)
        case .barrierRaised(let distance, _):
            // Der Weg der Mauer steht im Zustand (A-9); das Ereignis nennt nur die Strecke.
            raiseWall(at: distance, route: model.state.ability.barrier?.route)
        case .barrierFell:
            fx.lowerWall(named: Self.wallName)
        case .enemySlowed:
            // Verlangsamung zeigt sich über den Zustand (Farbton am Gegner).
            break
        case .bossShieldRaised(let id, _):
            // Die Kuppel zeigt der Zustand; der Satz sagt, was jetzt zählt.
            fx.banner(BattleTexts.bossShield, size: size)
            if let node = enemyNodes[id] { fx.raiseShield(node) }
        case .bossSummoned(let id, _):
            if let node = enemyNodes[id] { fx.summon(node) }
        case .bossShieldDropped(let id):
            if let node = enemyNodes[id] {
                fx.lowerShield(node)
                fx.hint(at: CGPoint(x: node.position.x, y: node.position.y + node.height * 1.3), text: BattleTexts.bossShieldDown)
            }
        case .shieldAbsorbed(let id):
            // Wie die Panzerung: Funke und dumpfer Treffer, mit derselben Grenze je Gegner.
            if let node = enemyNodes[id], fx.armor(node) { audio?.play(.armored) }
        case .shieldDeflected(let id):
            // Klang nur, wenn auch die Funken am Schild spielen (D-396).
            if let node = enemyNodes[id], fx.deflect(node) { audio?.play(.deflected) }
        case .enemiesHealed(let healerID, let healed, _):
            // Klang nur, wenn auch der Ring spielt: dieselbe Grenze je Hexe.
            guard let healer = enemyNodes[healerID] else { return }
            let radius = model.sim.config.enemies[healer.kind]?.heal?.radius ?? 0
            if fx.heal(healer, patients: healed.compactMap { enemyNodes[$0] }, radius: radius) { audio?.play(.healed) }
            if !healHintShown {
                healHintShown = true
                fx.healHint(healer)
            }
        case .enemySplit(_, let into):
            // Der Balg ist schon dem Director übergeben; die Wolke steht dort, wo der erste Sporling erscheint.
            guard let first = model.state.enemies.first(where: { into.contains($0.id) }) else { return }
            fx.split(at: toScene(model.sim.map.position(of: first)))
        case .matchup(let id, let strong):
            // Klang nur, wenn auch die Funken spielen: dieselbe Grenze je Gegner (D-453).
            if let node = enemyNodes[id], fx.matchup(node, strong: strong) { audio?.play(strong ? .strongHit : .weakHit) }
        case .avalancheFell:
            dropAvalanche(animated: true)
        }
    }

    /// Schneebrett mittig über seinem Rechteck (D-415).
    private func dropAvalanche(animated: Bool) {
        guard let rect = model.sim.map.avalanche?.rect else { return }
        let center = Point(x: Double(rect.x) + Double(rect.width) / 2, y: Double(rect.y) + Double(rect.height) / 2)
        let side = BattleStyle.avalancheSide * field * CGFloat(max(rect.width, rect.height))
        fx.avalanche(texture: BattleSprites.texture(named: BattleSprites.avalancheName), at: toScene(center),
                     side: side, animated: animated)
    }

    /// Was zu hören ist. Der Sporenfunke (E2) gilt wie im Bild, wenn ein Ziel der
    /// Kette gerade verlangsamt ist; das zeigt die Node des Gegners.
    private func soundMoment(for event: Event) -> SoundMoment? {
        switch event {
        case .towerFired(let towerID, let targets):
            guard let kind = towerNodes[towerID]?.kind else { return nil }
            let combo = kind == .lightning && targets.contains { enemyNodes[$0]?.isSlowed == true }
            return .fired(kind, links: targets.count, combo: combo)
        case .towerBuilt: return .built
        case .towerSold: return .sold
        case .towerUpgraded: return .upgraded
        // Die Zielwahl hört man als Bedienton beim Tippen (`UserAction.preview`).
        case .targetModeChanged: return nil
        case .commandRejected: return .rejected
        case .enemyDamaged: return .damaged
        // Spielt `play` selbst, gedrosselt mit dem Funken.
        case .armorAbsorbed: return nil
        case .enemySlowed: return .slowed
        case .enemyKilled: return .killed
        case .enemyLeaked: return .leaked
        case .enemySpawned: return nil
        case .bossShieldRaised: return .bossShield
        case .bossSummoned: return .bossSummon
        case .bossShieldDropped: return .bossShieldDown
        // Spielt `play` selbst, gedrosselt mit dem Funken.
        case .shieldAbsorbed: return nil
        // Spielt `play` selbst, gedrosselt mit den Funken am Schild.
        case .shieldDeflected: return nil
        // Spielt `play` selbst, gedrosselt mit dem Ring.
        case .enemiesHealed: return nil
        case .enemySplit: return .split
        // Spielt `play` selbst, gedrosselt mit den Konterfunken.
        case .matchup: return nil
        case .avalancheFell: return .avalanche
        case .waveStarted(let index): return .waveStarted(index: index, count: model.sim.config.waves.count)
        case .missionEnded(let won): return .missionEnded(won: won)
        case .abilityCast:
            // Das Bollwerk steht sofort und klingt mit `barrierRaised`.
            guard let ability = model.sim.config.ability, ability.kind != .bulwark else { return nil }
            return .abilityCast
        case .abilityImpact: return .abilityImpact(moon: model.sim.config.ability?.kind == .moonMark)
        case .barrierRaised: return .wallRaised
        case .barrierFell: return .wallFell
        case .bankPaid: return .bankPaid
        // Die leere Bank wird nur grau; ein Klang dafür wäre ein Fehlalarm.
        case .bankEmptied: return nil
        case .earlyCallBonus: return .earlyCallBonus
        }
    }

    /// Wo eine Ablehnung erscheint: an der Zelle bzw. am Turm, um den es ging.
    private func position(of command: Command) -> CGPoint {
        switch command {
        case .build(_, let cell): return toScene(cell.center)
        case .sell(let id), .upgrade(let id), .setTargetMode(let id, _), .specialize(let id, _):
            return towerNodes[id]?.position ?? CGPoint(x: size.width / 2, y: size.height / 2)
        case .callNextWave: return CGPoint(x: size.width / 2, y: size.height / 2)
        case .useAbility(let point): return toScene(point)
        }
    }

    static let wallName = "barrier"

    /// Mauer quer zum Weg. Die Richtung kommt aus zwei Punkten kurz davor und
    /// dahinter, damit sie auch an einer Kurve stimmt. Eine zur Zeit (Regel).
    private func raiseWall(at distance: Double, route: Int?) {
        let path = model.sim.map.route(route)
        let before = toScene(path.position(at: distance - BattleStyle.wallProbe))
        let after = toScene(path.position(at: distance + BattleStyle.wallProbe))
        fx.raiseWall(named: Self.wallName, at: toScene(path.position(at: distance)),
                     angle: atan2(after.y - before.y, after.x - before.x))
    }
}
