import OddlingsCore
import SpriteKit
import UIKit

/// Bilder nach den Namen aus dem Asset-Vertrag (tower_watch, enemy_raider, …).
/// Liegt ein Bild im Katalog, wird es benutzt, sonst eine Platzhalterform.
/// So ist der Tausch gegen echte Grafik nur ein neuer Katalog, kein Codeumbau.
@MainActor
enum BattleSprites {
    /// Wappenschild, Spitze unten, mittig um den Nullpunkt; `size` ist die Höhe.
    static func shieldPath(size: CGFloat) -> CGPath {
        let w = size * 0.8, h = size
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -w / 2, y: h / 2))
        path.addLine(to: CGPoint(x: w / 2, y: h / 2))
        path.addLine(to: CGPoint(x: w / 2, y: 0))
        path.addQuadCurve(to: CGPoint(x: 0, y: -h / 2), control: CGPoint(x: w / 2, y: -h * 0.3))
        path.addQuadCurve(to: CGPoint(x: -w / 2, y: 0), control: CGPoint(x: -w / 2, y: -h * 0.3))
        path.closeSubpath()
        return path
    }

    /// Panzerschild als Bild, einmal je Größe gezeichnet (L-1, D-307).
    static func armorBadgeTexture(size: CGFloat) -> SKTexture {
        let key = Int((size * 100).rounded())
        if let cached = badgeCache[key] { return cached }
        let line: CGFloat = 1.5
        let path = shieldPath(size: size)
        let box = path.boundingBoxOfPath.insetBy(dx: -line, dy: -line)
        let format = UIGraphicsImageRendererFormat()
        format.scale = GrassBake.scale
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: box.size, format: format).image { context in
            let cg = context.cgContext
            // Der Pfad zählt y nach oben wie SpriteKit.
            cg.translateBy(x: -box.minX, y: box.maxY)
            cg.scaleBy(x: 1, y: -1)
            cg.addPath(path)
            cg.setFillColor(BattleStyle.armorBadgeFill.cgColor)
            cg.setStrokeColor(BattleStyle.armorBadgeStroke.cgColor)
            cg.setLineWidth(line)
            cg.setLineJoin(.round)
            cg.drawPath(using: .fillStroke)
        }
        let texture = SKTexture(image: image)
        badgeCache[key] = texture
        return texture
    }

    private static var badgeCache: [Int: SKTexture] = [:]

    static func towerName(_ kind: TowerKind) -> String { "tower_\(kind.rawValue)" }
    /// Stufe 2 hat ein eigenes Bild (`tower_watch_2`); Stufe 1 den Grundnamen.
    static func towerName(_ kind: TowerKind, level: Int) -> String {
        level >= 2 ? "tower_\(kind.rawValue)_\(level)" : towerName(kind)
    }
    /// Jede Spezialisierung hat eine eigene Gestalt (A-5, G7): Die größte
    /// Entscheidung des Spiels soll man auf dem Feld sehen, ohne zu tippen.
    /// Die Namen stammen aus Grafik 02 und sind kürzer als die Fälle.
    static func towerName(_ kind: TowerKind, level: Int, specialization: Specialization?) -> String {
        guard let specialization else { return towerName(kind, level: level) }
        return "\(towerName(kind))_\(pictureSuffix(specialization))"
    }
    static func pictureSuffix(_ specialization: Specialization) -> String {
        switch specialization {
        case .volley: "volley"
        case .falconHold: "falcon"
        case .stormCrown: "crown"
        case .sparkColumn: "spark"
        case .bogHeart: "moor"
        case .rot: "rot"
        }
    }
    /// Bildnamen von der genauesten Gestalt abwärts: Spezialisierung, dann die
    /// Stufen bis 1. Fehlt ein Bild, steht die nächstgröbere da statt eines Lochs.
    static func towerNames(_ kind: TowerKind, level: Int, specialization: Specialization?) -> [String] {
        let levels = stride(from: level, through: 1, by: -1).map { towerName(kind, level: $0) }
        return specialization.map { [towerName(kind, level: level, specialization: $0)] + levels } ?? levels
    }
    /// Erstes Bild dieser Folge, das im Katalog liegt.
    static func towerNameAvailable(_ kind: TowerKind, level: Int, specialization: Specialization? = nil) -> String {
        towerNames(kind, level: level, specialization: specialization).first { texture(named: $0) != nil } ?? towerName(kind)
    }
    static func enemyName(_ kind: EnemyKind) -> String { "enemy_\(kind.rawValue)" }
    static let fortressName = "fortress"
    /// Schatten eines Turmbildes (D-120), gerechnet von `turmboden.py`.
    static func shadowName(_ kind: TowerKind, level: Int, specialization: Specialization? = nil) -> String {
        towerName(kind, level: level, specialization: specialization) + "_shadow"
    }
    /// Schatten zur genauesten Gestalt, die einen hat.
    static func shadowNameAvailable(_ kind: TowerKind, level: Int, specialization: Specialization? = nil) -> String {
        let names = towerNames(kind, level: level, specialization: specialization).map { $0 + "_shadow" }
        return names.first { texture(named: $0) != nil } ?? shadowName(kind, level: 1)
    }

    /// Maske für den Boden vor dem Fuß (D-202), gleiche Lage wie das Turmbild.
    static func grassName(ofPicture picture: String) -> String { picture + "_grass" }

    /// Schatten oder Fundament, Fuß in der Mitte; nil ohne Bild im Katalog.
    static func groundDecal(named name: String, side: CGFloat) -> SKSpriteNode? {
        guard let texture = texture(named: name) else { return nil }
        let sprite = SKSpriteNode(texture: texture)
        sprite.name = name
        sprite.size = CGSize(width: side, height: side)
        return sprite
    }

    /// Schneebrett der Lawine (R2-D, D-415).
    static let avalancheName = "prop_avalanche"

    /// `mission-01` → `map_mission01_ground`.
    static func groundName(missionID: String) -> String {
        "map_\(missionID.replacingOccurrences(of: "-", with: ""))_ground"
    }

    /// Jedes Bild einmal nachschlagen und dieselbe Textur behalten (L-1, D-304).
    /// Vorher schlug jeder Aufruf im Katalog nach und legte eine neue Textur an,
    /// auch der Schütze bei jeder Drehung.
    static func texture(named name: String) -> SKTexture? {
        if let cached = textureCache[name] { return cached }
        if missingTextures.contains(name) { return nil }
        guard UIImage(named: name) != nil else {
            missingTextures.insert(name)
            return nil
        }
        let texture = SKTexture(imageNamed: name)
        textureCache[name] = texture
        return texture
    }

    private static var textureCache: [String: SKTexture] = [:]
    private static var missingTextures: Set<String> = []

    /// Gegnerarten, die eine Mission zeigt: aus den Wellen, dazu was ein Boss
    /// ruft und worin ein Gegner zerfällt.
    static func enemyKinds(in config: BalanceConfig) -> Set<EnemyKind> {
        var kinds = Set(config.waves.flatMap { $0.groups.map(\.enemy) })
        var open = Array(kinds)
        while let kind = open.popLast() {
            let stats = config.enemies[kind]
            for next in [stats?.boss?.summon, stats?.split?.into].compactMap({ $0 }) where kinds.insert(next).inserted {
                open.append(next)
            }
        }
        return kinds
    }

    /// Alle Bilder, die eine Mission brauchen kann (L-1, D-304): Bildfolgen jeder
    /// Gegnerart, jede Gestalt der baubaren Türme samt Schatten, die Schützen
    /// des Volks und die Torburg.
    static func textures(for config: BalanceConfig, guardFigure: GuardFigure) -> [SKTexture] {
        var names: [String] = [fortressName(skin: config.map.fortressSkin), fortressShadowName]
        if config.map.avalanche != nil { names.append(avalancheName) }
        var textures: [SKTexture] = []
        for kind in enemyKinds(in: config).sorted(by: { $0.rawValue < $1.rawValue }) {
            names.append(enemyName(kind))
            for motion in EnemyMotion.allCases { textures += frames(kind, motion) }
        }
        for kind in config.buildable {
            for level in 1...config.maxLevel(of: kind) {
                names.append(towerName(kind, level: level))
                names.append(shadowName(kind, level: level))
            }
            for specialization in config.specializations(for: kind) {
                names.append(towerName(kind, level: 3, specialization: specialization))
                names.append(shadowName(kind, level: 3, specialization: specialization))
            }
        }
        if config.buildable.contains(.watch) {
            for figure in Set([guardFigure, .dwarf]) {
                for sector in 0..<GuardFacing.sectors {
                    var frame = 0
                    while frame < 20, let texture = texture(named: ShooterNode.frameName(figure, sector: sector, frame: frame)) {
                        textures.append(texture)
                        frame += 1
                    }
                }
            }
        }
        textures += names.compactMap { texture(named: $0) }
        return textures
    }

    /// Lädt die Bilder einer Mission auf die Grafikkarte, bevor die erste Welle
    /// kommt. Sonst lud SpriteKit eine Atlasseite erst, wenn die erste Figur
    /// sie brauchte: mitten in der Welle, beim Moorkönig 90 Bilder auf einmal.
    static func preload(for config: BalanceConfig, guardFigure: GuardFigure) {
        let all = textures(for: config, guardFigure: guardFigure) + FxTextures.Name.allCases.map { FxTextures.texture($0) }
        preloaded = Set(all.map(ObjectIdentifier.init))
        SKTexture.preload(all) {}
    }

    /// Für Tests: welche Texturen zuletzt vorgeladen wurden.
    private(set) static var preloaded: Set<ObjectIdentifier> = []

    /// Turm, Fußpunkt auf dem Ursprung (anchorPoint 0.5, 0.2 laut Vertrag).
    static func tower(_ kind: TowerKind, field: CGFloat) -> SKNode {
        let node = SKNode()
        node.name = towerName(kind)
        let height = BattleStyle.towerHeight * field
        if let texture = texture(named: towerName(kind)) {
            let side = BattleStyle.towerSpriteSide * field
            let sprite = SKSpriteNode(texture: texture)
            sprite.anchorPoint = CGPoint(x: 0.5, y: 0.2)
            sprite.size = CGSize(width: side, height: side)
            node.addChild(sprite)
        } else {
            let width = BattleStyle.towerFootprint * field
            let body = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: width * 0.2)
            body.fillColor = BattleStyle.towerColor(kind)
            body.strokeColor = .black
            body.lineWidth = 1.5
            body.position = CGPoint(x: 0, y: height * 0.3)
            node.addChild(body)
        }
        return node
    }

    /// Bild der Torburg in ihrer Gestalt (D-372): `fortress_snow` im Eisengipfel. Fehlt das
    /// Bild der Gestalt, steht die gewöhnliche Torburg da statt keiner.
    static func fortressName(skin: String?) -> String {
        guard let skin, texture(named: fortressName + "_" + skin) != nil else { return fortressName }
        return fortressName + "_" + skin
    }

    /// Festung, Fuß auf dem Ursprung; nil, solange kein Bild im Katalog liegt.
    static func fortress(field: CGFloat, skin: String? = nil) -> SKSpriteNode? {
        guard let texture = texture(named: fortressName(skin: skin)) else { return nil }
        let side = BattleStyle.fortressSpriteSide * field
        let sprite = SKSpriteNode(texture: texture)
        sprite.name = fortressName
        sprite.anchorPoint = CGPoint(x: 0.5, y: BattleStyle.fortressAnchorY)
        sprite.size = CGSize(width: side, height: side)
        return sprite
    }

    /// Schlagschatten der Torburg, gleiches Quadrat und gleicher Anker wie ihr Bild
    /// (Grafik 11, D-191); nil ohne Bild im Katalog.
    static func fortressShadow(field: CGFloat) -> SKSpriteNode? {
        guard let texture = texture(named: fortressShadowName) else { return nil }
        let side = BattleStyle.fortressSpriteSide * field
        let sprite = SKSpriteNode(texture: texture)
        sprite.name = fortressShadowName
        sprite.anchorPoint = CGPoint(x: 0.5, y: BattleStyle.fortressAnchorY)
        sprite.size = CGSize(width: side, height: side)
        return sprite
    }

    /// Gemalter Boden über die ganze Karte und `groundMargin` Zellen Wald
    /// ringsum, Weg eingemalt. Liegt er im Katalog, entfällt die gezeichnete
    /// Weglinie; die Bauzonen bleiben als Overlay.
    static func ground(missionID: String, layout: BoardLayout) -> SKSpriteNode? {
        let name = groundName(missionID: missionID)
        guard let texture = texture(named: name) else { return nil }
        let sprite = SKSpriteNode(texture: texture)
        sprite.name = name
        let margin = BattleStyle.groundMargin
        sprite.anchorPoint = .zero
        sprite.size = CGSize(width: layout.field * (CGFloat(layout.columns) + 2 * margin.width),
                             height: layout.field * (CGFloat(layout.rows) + 2 * margin.height))
        // Linke untere Ecke des Bildes in Szenenkoordinaten.
        sprite.position = layout.scenePoint(Point(x: -Double(margin.width), y: Double(layout.rows) + Double(margin.height)))
        sprite.zPosition = BattleStyle.groundZ
        return sprite
    }

    /// Gerenderte Bildfolge eines Gegners (FX 02), z. B. `enemy_raider_walk_00`
    /// bis `_07`. Geladen bis zum ersten fehlenden Bild; die Lückenlosigkeit
    /// prüft `check_assets.py` gegen den Vertrag. Einmal je Name, nicht je
    /// Gegner, denn eine Welle legt Dutzende an.
    static func frames(_ kind: EnemyKind, _ motion: EnemyMotion) -> [SKTexture] {
        let name = "\(enemyName(kind))_\(motion.rawValue)"
        if let cached = frameCache[name] { return cached }
        var textures: [SKTexture] = []
        while textures.count < 100, let next = texture(named: name + String(format: "_%02d", textures.count)) {
            textures.append(next)
        }
        frameCache[name] = textures
        return textures
    }

    private static var frameCache: [String: [SKTexture]] = [:]

    static func enemyBody(_ kind: EnemyKind, field: CGFloat) -> SKNode {
        let height = BattleStyle.enemyHeight(kind) * field
        if let texture = frames(kind, .walk).first ?? texture(named: enemyName(kind)) {
            let sprite = SKSpriteNode(texture: texture)
            sprite.anchorPoint = CGPoint(x: 0.5, y: 0.1)
            sprite.size = CGSize(width: height, height: height)
            return sprite
        }
        let body = SKShapeNode(ellipseOf: CGSize(width: height * 0.8, height: height))
        body.fillColor = BattleStyle.enemyColor(kind)
        body.strokeColor = .black
        body.lineWidth = 1.5
        body.position = CGPoint(x: 0, y: height * 0.5)
        return body
    }
}

/// Bildfolgen eines Gegners; die Namen stehen im Asset-Vertrag.
enum EnemyMotion: String, CaseIterable {
    case walk, hit, die
    /// Laufen schräg von vorn und von hinten (A-1, Bilder aus A-3), Dreiviertel
    /// nach rechts wie die Seitenfolge; fehlen sie, läuft die Seitenfolge.
    case walkFront, walkBack
    /// Nur der Boss (FX 03): Schild heben, und aus der Schildhaltung rufen.
    case shield, summon
}

/// Ein Gegner, in Ebenen gebaut, damit sich Bewegungen nicht gegenseitig
/// überschreiben: Schatten am Boden; `motion` trägt die Laufhaltung (Hüpfen,
/// Stauchen, Kippen, Blickrichtung) aus `FxMath.pose`; `reaction` darunter
/// trägt Treffer, Erscheinen und Tod (FxDirector). Lebensbalken nur bei
/// Schaden (Marktanalyse E3), mit nachlaufendem hellem Schadensstück.
@MainActor
final class EnemyNode: SKNode {
    let enemyID: Int
    let kind: EnemyKind
    let motion = SKNode()
    let reaction = SKNode()
    let body: SKNode
    /// Additive Kopie des Bildes: Treffer-Aufblitzen ohne eigenen Shader.
    let flash: SKSpriteNode?
    let height: CGFloat
    /// 1 = Blick nach rechts (so sind die Bilder gemalt), −1 nach links.
    var facing: CGFloat = 1
    /// Bildfolgen (FX 02); leer, wenn die Art nur ein Standbild hat.
    /// `walkFrames` ist die Seitenansicht, vorn und hinten kommen dazu (A-1).
    let walkFrames: [SKTexture]
    private let viewFrames: [EnemyView: [SKTexture]]
    /// Gezeigte Folge; ohne Bilder der gewünschten Richtung die Seitenansicht.
    private(set) var view: EnemyView = .side
    /// Das letzte Bild der vorigen Folge, das über `FxStyle.viewBlend` ausblendet.
    let viewFade = SKSpriteNode()
    /// Hülle um alle Teile der Figur (R2-D Teil 2, D-424): Im Stollen blendet sie Figur, Schatten
    /// und Leiste gemeinsam aus, ohne das Erscheinen (`alpha` der Figur selbst) zu stören.
    let veil = SKNode()
    /// Wie sichtbar die Figur außerhalb des Bergs ist, 0 im Berg, 1 draußen.
    var exposure: CGFloat {
        get { veil.alpha }
        set { veil.alpha = newValue }
    }
    /// Spur quer zum Weg in Feldern (A-1), fest aus der Kennung.
    var lane: Double = 0
    /// Neigung in die Kurve, wie gezeigt (folgt ihrem Ziel weich).
    private(set) var bank: Double = 0
    /// Effekt-Uhr des Erscheinens, für das Anlaufen; −∞ ohne Auftritt.
    var appearedAt: Double = -.infinity
    /// Strecke im vorigen Bild und gezählte Schritte, für Staub beim Aufsetzen.
    var lastDistance: Double?
    var footsteps = 0
    /// Ob die Figur gerade im Bogen einer Ecke läuft (für den Zähler).
    var inBend = false
    /// Staubwölkchen, die gerade von dieser Figur stehen (Grenze je Figur).
    var activeDust = 0
    let hitFrames: [SKTexture]
    let dieFrames: [SKTexture]
    /// Boss (FX 03): Schild heben (letztes Bild = Schildhaltung) und Ruf.
    let shieldFrames: [SKTexture]
    let summonFrames: [SKTexture]
    /// Haltung, zu der `release` zurückkehrt, solange der Schild steht; sonst nil (Laufbild).
    private(set) var guardFrame: SKTexture?
    /// Solange Treffer oder Sturz spielen, bestimmt der Director das Bild, nicht der Lauf.
    private(set) var holdsFrame = false
    /// Für die Darstellungstests: Nummer des gezeigten Laufbilds.
    private(set) var walkIndex = 0
    var hasFrames: Bool { !walkFrames.isEmpty }
    /// Effekt-Uhr des letzten Aufblitzens (Grenze je Gegner).
    var lastHit: Double = -.infinity
    /// Wucht 0…1 aus der Zähigkeit (0.84.2, D-466), gesetzt von der Szene.
    var heft: CGFloat = 0
    /// Effekt-Uhr des letzten Funkens an der Panzerung (P2-10), eigene Grenze.
    var lastArmorSpark: Double = -.infinity
    /// Letzter Abprall am Schild (D-396), gedrosselt wie der Panzerfunke.
    var lastDeflect: Double = -.infinity
    /// Letzter Konterfunke (T-3, D-453), gedrosselt wie Panzer und Schild.
    var lastMatchup: Double = -.infinity
    /// Der Boss (P3-4) zeigt sein Leben in der Kopfleiste, nicht über dem Kopf.
    let isBoss: Bool
    /// Kuppel, solange der Schild des Bosses steht.
    private let shieldDome = SKSpriteNode()
    private var shieldTime: Double = 0
    /// Schild neben der Lebensleiste, nur bei Gegnern mit Rüstung (E3, P2-10).
    /// Ein Bild statt einer Vektorform (L-1, D-307): Formen zeichnet SpriteKit
    /// jede einzeln.
    private(set) var armorBadge: SKSpriteNode?
    var isArmored: Bool { armorBadge != nil }
    let shadow = SKSpriteNode()
    /// Enger, dunkler Schatten unter den Füßen; fehlt bei Fliegern (D-555).
    let contactShadow = SKSpriteNode()
    /// Für die Darstellungstests: ob die Figur einen Kontaktschatten trägt.
    var hasContactShadow: Bool { contactShadow.parent != nil }
    /// Flughöhe über dem eigenen Schatten in Punkten (D-366); 0 bei Läufern.
    /// Figur, Leiste und Effekte stehen so hoch, der Schatten bleibt am Boden.
    let lift: CGFloat
    /// Wohin Schützen und Geschosse zielen: auf die Figur, nicht auf den Schatten.
    var aimPoint: CGPoint { CGPoint(x: position.x, y: position.y + lift) }
    /// Sporenschimmer am Boden, solange verlangsamt (P2-8): Der Farbton allein
    /// ging im Getümmel unter.
    private let slowAura = SKSpriteNode()
    private var auraTime: Double = 0
    private let health = SKSpriteNode()
    private let healthLag = SKSpriteNode()
    private let healthFill = SKSpriteNode()
    /// Mondmal (R-4): leuchtender Mond über dem Kopf, wippt mit dem Lauf.
    private let moonMark = SKSpriteNode()
    /// Betäubt (Steinregen): Sternchen kreisen über dem Kopf.
    private let stars = SKNode()
    private var starAngle: Double = 0
    private let healthWidth: CGFloat
    private var shownFraction: Double = 1

    init(enemy: Enemy, field: CGFloat, armored: Bool = false, boss: Bool = false, flying: Bool = false) {
        enemyID = enemy.id
        lift = flying ? BattleStyle.flyAltitude * field : 0
        kind = enemy.kind
        isBoss = boss
        body = BattleSprites.enemyBody(enemy.kind, field: field)
        walkFrames = BattleSprites.frames(enemy.kind, .walk)
        viewFrames = [.side: walkFrames, .front: BattleSprites.frames(enemy.kind, .walkFront),
                      .back: BattleSprites.frames(enemy.kind, .walkBack)]
        hitFrames = BattleSprites.frames(enemy.kind, .hit)
        dieFrames = BattleSprites.frames(enemy.kind, .die)
        shieldFrames = BattleSprites.frames(enemy.kind, .shield)
        summonFrames = BattleSprites.frames(enemy.kind, .summon)
        height = BattleStyle.enemyHeight(enemy.kind) * field
        healthWidth = BattleStyle.healthWidth * field
        if let sprite = body as? SKSpriteNode {
            let copy = SKSpriteNode(texture: sprite.texture)
            copy.anchorPoint = sprite.anchorPoint
            copy.size = sprite.size
            copy.blendMode = .add
            copy.alpha = 0
            flash = copy
        } else {
            flash = nil
        }
        super.init()
        name = BattleSprites.enemyName(enemy.kind)
        addChild(veil)

        shadow.texture = FxTextures.texture(.glow)
        shadow.color = .black
        shadow.colorBlendFactor = 1
        // Der Schatten eines Fliegers ist kleiner und blasser: Er zeigt, wo die Figur über dem Boden steht.
        shadow.alpha = flying ? FxStyle.flyShadowAlpha : FxStyle.shadowAlpha
        let shadowWidth = flying ? FxStyle.flyShadowWidth : 0.95
        shadow.size = CGSize(width: height * shadowWidth, height: height * shadowWidth / 3)
        // Tiefen je Teil (L-1, D-307): Alle Schatten liegen unter allen Figuren,
        // alle Leisten darüber. So folgen in der Zeichenreihe gleiche Bilder
        // aufeinander, und SpriteKit zeichnet sie in einem Aufruf statt je Gegner.
        shadow.zPosition = FxStyle.enemyShadowZ
        veil.addChild(shadow)
        // Kontaktschatten (D-555): nur wer am Boden steht. Gleiche Tiefe wie der
        // weiche Schatten, damit SpriteKit alle Schatten in einem Aufruf zeichnet.
        if !flying {
            contactShadow.texture = FxTextures.texture(.glow)
            contactShadow.color = .black
            contactShadow.colorBlendFactor = 1
            contactShadow.alpha = FxStyle.contactShadowAlpha
            let width = height * FxStyle.contactShadowWidth
            contactShadow.size = CGSize(width: width, height: width / 3.2)
            contactShadow.zPosition = FxStyle.enemyShadowZ
            contactShadow.name = "enemy.contact"
            veil.addChild(contactShadow)
        }
        slowAura.texture = FxTextures.texture(.glow)
        slowAura.color = FxStyle.sporeColor
        slowAura.colorBlendFactor = 1
        slowAura.blendMode = .add
        slowAura.size = CGSize(width: height * FxStyle.slowAuraWidth, height: height * FxStyle.slowAuraWidth * 0.36)
        slowAura.isHidden = true
        slowAura.zPosition = FxStyle.enemyAuraZ
        veil.addChild(slowAura)
        veil.addChild(motion)
        motion.addChild(reaction)
        reaction.addChild(body)
        if let sprite = body as? SKSpriteNode {
            viewFade.anchorPoint = sprite.anchorPoint
            viewFade.size = sprite.size
            viewFade.alpha = 0
            viewFade.zPosition = 0.1
            reaction.addChild(viewFade)
        }
        if let flash {
            // Über der Figur, nicht in zufälliger Reihe mit ihr (gleiche Tiefe).
            flash.zPosition = 0.05
            reaction.addChild(flash)
        }
        shieldDome.texture = FxTextures.texture(.glow)
        shieldDome.color = FxStyle.shieldColor
        shieldDome.colorBlendFactor = 1
        shieldDome.blendMode = .add
        shieldDome.size = CGSize(width: height * FxStyle.shieldWidth, height: height * FxStyle.shieldWidth)
        shieldDome.position = CGPoint(x: 0, y: lift + height * 0.5)
        shieldDome.isHidden = true
        shieldDome.name = "boss.shield"
        veil.addChild(shieldDome)

        let barHeight = BattleStyle.healthHeight * field
        health.color = BattleStyle.healthBack
        health.size = CGSize(width: healthWidth + 2, height: barHeight + 2)
        health.position = CGPoint(x: 0, y: lift + height * 1.15)
        for (bar, color) in [(healthLag, FxStyle.healthLag), (healthFill, BattleStyle.healthFill)] {
            bar.color = color
            bar.anchorPoint = CGPoint(x: 0, y: 0.5)
            bar.size = CGSize(width: healthWidth, height: barHeight)
            bar.position = CGPoint(x: -healthWidth / 2, y: 0)
            health.addChild(bar)
        }
        health.isHidden = true
        health.zPosition = FxStyle.enemyBarZ
        veil.addChild(health)

        // Das Schild steht immer, nicht nur bei Schaden wie die Leiste: Umriss
        // und Symbol sagen „gepanzert“, bevor der erste Schuss fällt (E3).
        if armored {
            let badge = SKSpriteNode(texture: BattleSprites.armorBadgeTexture(size: field * BattleStyle.armorBadgeSize))
            badge.zPosition = FxStyle.enemyBarZ
            badge.position = CGPoint(x: -healthWidth / 2 - field * BattleStyle.armorBadgeSize * 0.7, y: lift + height * 1.15)
            badge.name = "armor.badge"
            veil.addChild(badge)
            armorBadge = badge
        }

        moonMark.texture = FxTextures.texture(.glow)
        moonMark.color = BattleStyle.markTint
        moonMark.colorBlendFactor = 1
        moonMark.blendMode = .add
        moonMark.size = CGSize(width: height * 0.5, height: height * 0.5)
        moonMark.position = CGPoint(x: 0, y: height * 1.4)
        moonMark.isHidden = true
        moonMark.zPosition = FxStyle.enemyMarkZ
        motion.addChild(moonMark)

        stars.zPosition = FxStyle.enemyStarsZ
        stars.position = CGPoint(x: 0, y: height * FxStyle.stunHeight)
        stars.isHidden = true
        for _ in 0..<FxStyle.stunStars {
            let star = SKSpriteNode(texture: FxTextures.texture(.star))
            star.size = CGSize(width: field * FxStyle.stunStarSize, height: field * FxStyle.stunStarSize)
            stars.addChild(star)
        }
        motion.addChild(stars)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { fatalError("nicht benutzt") }

    /// Haltung im Lauf. Spiegeln und Kippen hängen zusammen: Nach links
    /// gespiegelt kippt die Vorneigung in die andere Richtung.
    /// `bank` ist die Neigung in die Kurve auf dem Bildschirm (A-1); sie hängt
    /// nicht an der Blickrichtung, die Kurve dreht für beide Seiten gleich.
    func apply(_ pose: Pose, field: CGFloat, bank: Double = 0) {
        motion.position = CGPoint(x: 0, y: CGFloat(pose.lift) * field + lift)
        motion.xScale = CGFloat(pose.scaleX) * facing
        motion.yScale = CGFloat(pose.scaleY)
        motion.zRotation = CGFloat(pose.tilt) * facing + CGFloat(bank)
        shadow.xScale = CGFloat(pose.shadow) * (1 + FxStyle.contactWidth * CGFloat(pose.contact))
        shadow.yScale = CGFloat(pose.shadow)
        // In der Flugphase wird der Kontaktschatten blasser: Der Körper ist kurz über dem Boden.
        contactShadow.alpha = FxStyle.contactShadowAlpha * CGFloat(pose.shadow)
    }

    /// Neigung weich ihrem Ziel nähern; mit `still` (Bewegung reduzieren) keine.
    func lean(towards target: Double, dt: Double, still: Bool) {
        bank = still ? 0 : FxMath.approach(bank, towards: target, dt: dt, rate: FxStyle.bankRate)
    }

    /// Bilder der gezeigten Folge.
    var shownWalkFrames: [SKTexture] { viewFrames[view] ?? walkFrames }

    /// Ob es für diese Richtung eigene Bilder gibt.
    func hasFrames(for view: EnemyView) -> Bool { !(viewFrames[view] ?? []).isEmpty }

    /// Folge zur Laufrichtung wählen (A-1). Fehlen der Art die Bilder, bleibt die
    /// Seitenansicht. Beim Wechsel liegt das alte Bild kurz darüber und blendet aus.
    func turn(to wanted: EnemyView, dt: Double) {
        let next = hasFrames(for: wanted) ? wanted : .side
        if next != view {
            if let sprite = body as? SKSpriteNode, !holdsFrame {
                viewFade.texture = sprite.texture
                viewFade.alpha = 1
            }
            view = next
            if !holdsFrame, !shownWalkFrames.isEmpty {
                setTexture(shownWalkFrames[min(walkIndex, shownWalkFrames.count - 1)])
            }
        } else if viewFade.alpha > 0 {
            viewFade.alpha = max(0, viewFade.alpha - CGFloat(dt / FxStyle.viewBlend))
        }
    }

    /// Laufbild aus der Strecke (`FxMath.walkFrame`); ohne Folge bleibt das Standbild.
    func walk(distance: Double, phase: Double) {
        let frames = shownWalkFrames
        guard !frames.isEmpty, !holdsFrame else { return }
        let index = FxMath.walkFrame(distance: distance, phase: phase,
                                     stride: Gangarten.weg(kind), frames: frames.count)
        guard index != walkIndex || (body as? SKSpriteNode)?.texture !== frames[index] else { return }
        walkIndex = index
        setTexture(frames[index])
    }

    /// Treffer oder Sturz: zeigt ein Bild der Folge und hält es gegen den Lauf.
    func hold(_ texture: SKTexture) {
        holdsFrame = true
        setTexture(texture)
    }

    /// Zurück zum Lauf, beim nächsten Bild der Szene; hinter dem Schild zurück in die Schildhaltung.
    func release() {
        if let guardFrame {
            holdsFrame = true
            setTexture(guardFrame)
            return
        }
        holdsFrame = false
        let frames = shownWalkFrames
        if !frames.isEmpty { setTexture(frames[min(walkIndex, frames.count - 1)]) }
    }

    /// Schildhaltung setzen (nil = wieder laufen). Nur der Director ruft das.
    func guardPose(_ texture: SKTexture?) {
        guardFrame = texture
    }

    private func setTexture(_ texture: SKTexture) {
        (body as? SKSpriteNode)?.texture = texture
        flash?.texture = texture
    }

    /// Verlangsamt im zuletzt gezeigten Zustand. Bild, Ton und Sporenfunke lesen
    /// es hier, damit sie dasselbe meinen.
    var isSlowed: Bool { !slowAura.isHidden }

    /// Lebensbalken und Verlangsamung aus dem Zustand; `dt` für das
    /// nachlaufende Schadensstück.
    func show(_ enemy: Enemy, dt: Double = 0, stunned: Bool = false) {
        let fraction = max(0, min(1, enemy.hp / enemy.maxHP))
        shownFraction = FxMath.lag(shownFraction, towards: fraction, dt: dt, rate: FxStyle.healthLagRate)
        health.isHidden = isBoss || fraction >= 1
        healthFill.size.width = healthWidth * CGFloat(fraction)
        healthLag.size.width = healthWidth * CGFloat(shownFraction)
        let slowed = enemy.slow != nil
        if let sprite = body as? SKSpriteNode {
            sprite.color = FxStyle.slowTint
            sprite.colorBlendFactor = slowed ? FxStyle.slowTintFactor : 0
        }
        shieldDome.isHidden = enemy.shieldUntilTick == nil
        if !shieldDome.isHidden {
            shieldTime += dt
            shieldDome.alpha = FxStyle.shieldAlpha * CGFloat(0.8 + 0.2 * sin(shieldTime * FxStyle.shieldBreath))
        }
        slowAura.isHidden = !slowed
        if slowed {
            auraTime += dt
            slowAura.alpha = FxStyle.slowAuraAlpha * CGFloat(0.8 + 0.2 * sin(auraTime * FxStyle.slowAuraBreath))
        }
        moonMark.isHidden = enemy.vulnerable == nil
        if !moonMark.isHidden {
            moonMark.alpha = CGFloat(0.75 + 0.25 * sin(starAngle * 0.8))
        }
        stars.isHidden = !stunned
        starAngle += dt * FxStyle.stunSpin
        if stunned {
            // Kreis von schräg oben gesehen: hinten kleiner und blasser.
            let radius = Double(height) * FxStyle.stunRadius
            for (index, star) in stars.children.enumerated() {
                let angle = starAngle + Double(index) / Double(stars.children.count) * 2 * Double.pi
                star.position = CGPoint(x: cos(angle) * radius, y: sin(angle) * radius * 0.35)
                let front = (1 - sin(angle)) / 2
                star.setScale(CGFloat(0.7 + 0.3 * front))
                star.alpha = CGFloat(0.55 + 0.45 * front)
                star.zRotation = CGFloat(angle * 0.5)
            }
        }
    }

    /// Für die Darstellungstests: ob die Schildkuppel steht.
    var showsShield: Bool { !shieldDome.isHidden }
    /// Für die Darstellungstests: ob der Lebensbalken über dem Kopf zu sehen ist.
    var showsHealth: Bool { !health.isHidden }

    /// Für die Darstellungstests: ob Sternchen kreisen.
    var showsStun: Bool { !stars.isHidden }

    /// Für die Darstellungstests: ob das Mondmal gerade zu sehen ist.
    var showsMoonMark: Bool { !moonMark.isHidden }

    /// Lebensbalken weg, sobald der Gegner stirbt oder durchbricht.
    func hideHealth() { health.isHidden = true }
}

/// Ein Turm in Ebenen: `lift` trägt Bau und Verkauf, `pulse` Rückstoß und das
/// Pumpen des Sporenturms, `art` das leichte Atmen in Ruhe. Der Blitzturm hat
/// ein Glühen am Kristall.
@MainActor
final class TowerNode: SKNode {
    let towerID: Int
    let kind: TowerKind
    let lift = SKNode()
    let pulse = SKNode()
    let art: SKNode
    let glow: SKSpriteNode?
    /// Aufleuchten beim Schuss, 0 bis 1; die Szene addiert es zum Ruheglühen.
    var flare: CGFloat = 0
    /// Zwergenbank (P2-5): Balken „ausgezahlt von Obergrenze“ am Fuß. Nur bei
    /// der Bank vorhanden; leer wird sie grau, damit man sie verkauft.
    let bankBar: SKSpriteNode?
    /// Was am Boden liegt (D-120, D-196): der Schatten mit dem Kontaktdunkel am
    /// Fuß, beide aus dem Turmbild gemessen. Die Szene legt ihn in
    /// eine eigene Ebene unter alle Türme, damit kein Schatten über einen
    /// Nachbarturm fällt; es folgt dem Auftritt über `idle`.
    let shade = SKNode()
    let shadow: SKSpriteNode?
    /// Trägt Turm und alles an ihm; `lift` darunter bleibt frei für Auftritte (A-2).
    /// Seit D-196 ohne Sockel auf dem Boden.
    let stand = SKNode()
    /// Licht des Kampfplatzes; nil = ungetönt (Tests, Kampfplatz ohne Eintrag).
    let light: SKColor?
    /// Boden des Kampfplatzes vor dem Fuß (D-202): ein Ausschnitt des gemalten
    /// Bodens samt Schatten, ausgeschnitten mit einer Halmkante. Er liegt über dem
    /// Turm, also steht der Turm im Gras statt darauf. In `stand`, nicht in `lift`:
    /// Beim Errichten wächst der Turm aus dem Boden, der Boden bleibt liegen.
    private(set) var grass: SKNode?
    let grassGround = SKSpriteNode()
    let grassShadow = SKSpriteNode()
    private let bankFill = SKSpriteNode()
    private let bankWidth: CGFloat
    private(set) var bankEmpty = false

    init(tower: Tower, field: CGFloat, light: SKColor? = nil, guardFigure: GuardFigure = .dwarf) {
        towerID = tower.id
        self.guardFigure = guardFigure
        kind = tower.kind
        self.light = light
        art = BattleSprites.tower(tower.kind, field: field)
        pictureName = BattleSprites.towerName(tower.kind)
        shadow = BattleSprites.groundDecal(named: BattleSprites.shadowNameAvailable(tower.kind, level: tower.level,
                                                                                       specialization: tower.specialization),
                                           side: BattleStyle.towerShadowSide * field)
        if tower.kind == .lightning {
            let glow = SKSpriteNode(texture: FxTextures.texture(.glow))
            glow.color = FxStyle.crystalGlow
            glow.colorBlendFactor = 1
            glow.blendMode = .add
            glow.size = CGSize(width: field * 0.9, height: field * 0.9)
            glow.position = CGPoint(x: 0, y: FxStyle.crystalHeight * field)
            self.glow = glow
        } else {
            glow = nil
        }
        bankWidth = BattleStyle.healthWidth * field
        if tower.kind == .bank {
            let bar = SKSpriteNode(color: BattleStyle.healthBack,
                                   size: CGSize(width: bankWidth + 2, height: BattleStyle.healthHeight * field + 2))
            bar.position = CGPoint(x: 0, y: -BattleStyle.bankBarDrop * field)
            bar.zPosition = 2
            bankBar = bar
        } else {
            bankBar = nil
        }
        field_ = field
        super.init()
        name = art.name
        if let shadow {
            shadow.zPosition = 1
            shade.addChild(shadow)
        }
        tint(empty: false)
        addChild(stand)
        stand.addChild(lift)
        lift.addChild(pulse)
        pulse.addChild(art)
        if let glow { pulse.addChild(glow) }
        if let bankBar {
            bankFill.color = BattleStyle.bankFill
            bankFill.anchorPoint = CGPoint(x: 0, y: 0.5)
            bankFill.size = CGSize(width: 0, height: BattleStyle.healthHeight * field)
            bankFill.position = CGPoint(x: -bankWidth / 2, y: 0)
            bankBar.addChild(bankFill)
            addChild(bankBar)
        }
        placeCrown()
    }

    // MARK: Im Boden (D-202)

    /// Legt den Boden aus `ground` vor den Fuß. Erst aufrufen, wenn der Turm an
    /// seinem Platz steht; ohne Grasmaske im Katalog bleibt alles wie vorher.
    func plant(in ground: SKSpriteNode) {
        guard let parent, let groundParent = ground.parent, let groundName = ground.name,
              ground.size.width > 0, ground.size.height > 0 else { return }
        let side = BattleStyle.towerSpriteSide * field_
        let anchor = CGPoint(x: 0.5, y: 0.2)
        // Ausschnitt des Bodens, der genau unter dem Quadrat des Turmbilds liegt.
        let foot = groundParent.convert(position, from: parent)
        let corner = CGPoint(x: foot.x - anchor.x * side - ground.position.x + ground.anchorPoint.x * ground.size.width,
                             y: foot.y - anchor.y * side - ground.position.y + ground.anchorPoint.y * ground.size.height)
        grassGroundRect = CGRect(x: corner.x / ground.size.width, y: corner.y / ground.size.height,
                                 width: side / ground.size.width, height: side / ground.size.height)
        grassGroundName = groundName
        bakeGrass()
    }

    /// Ausschnitt des Bodens unter dem Turmbild in Texturkoordinaten (für Tests).
    private(set) var grassGroundRect: CGRect?
    private var grassGroundName: String?
    /// Maske, mit der das Gras zuletzt gebacken wurde (für Tests).
    private(set) var grassMaskName: String?

    /// Boden und Schatten vor dem Fuß als fertige Bilder (L-1, D-308): einmal
    /// mit Core Graphics ausgeschnitten statt in jedem Bild durch einen
    /// `SKCropNode`, der je Turm einen eigenen Schablonendurchgang kostete.
    /// Neu gebacken wird nur, wenn sich Bild und damit Maske oder Schatten ändern.
    private func bakeGrass() {
        guard let rect = grassGroundRect, let groundName = grassGroundName else { return }
        let maskName = BattleSprites.grassName(ofPicture: pictureName)
        let side = BattleStyle.towerSpriteSide * field_
        guard let baked = GrassBake.bake(ground: groundName, rect: rect, mask: maskName, side: side,
                                         shadow: shadow?.name, shadowSide: shadow?.size.width ?? 0) else { return }
        grassMaskName = maskName
        let size = CGSize(width: side, height: side)
        let anchor = CGPoint(x: 0.5, y: 0.2)
        grassGround.texture = baked.ground
        grassGround.size = size
        grassGround.anchorPoint = anchor
        grassGround.zPosition = 0
        grassShadow.texture = baked.shadow
        grassShadow.size = size
        grassShadow.anchorPoint = anchor
        grassShadow.isHidden = baked.shadow == nil
        grassShadow.zPosition = 1
        if grass == nil {
            let holder = SKNode()
            holder.name = "grass"
            holder.addChild(grassGround)
            holder.addChild(grassShadow)
            holder.zPosition = BattleStyle.grassZ
            stand.addChild(holder)
            grass = holder
        }
    }

    // MARK: Krone (A-5 Teil 3, G9)

    private let field_: CGFloat
    /// Wer auf dem Wachturm steht, nach dem Volk des Avatars (D-185).
    let guardFigure: GuardFigure
    /// Schützen auf der Plattform (nur Wachturm, D-185), in der Reihenfolge der
    /// Ziele eines Schusses: Bei der Salve nimmt der erste das erste Ziel.
    private(set) var shooters: [ShooterNode] = []
    /// Ladung 0…1 aus der Simulation (D-187); steuert den Schein des Kristalls.
    var charge: CGFloat = 1
    /// Hub des Huts in Feldern (D-188), vom FxDirector beim Ausstoß gesetzt.
    var capLift: CGFloat = 0 { didSet { if capLift != oldValue { applyCap() } } }
    /// Zeit des letzten einziehenden Funkens (Effekt-Uhr).
    var lastMote: Double = -.infinity

    /// Schützen und Hutlinie nach dem gezeigten Bild; neu bei jedem Bildwechsel,
    /// weil Salve und Falkenhorst ihre Plattform anders tragen.
    private func placeCrown() {
        let entry = TowerCrownTable.entry(for: pictureName)
        let figure = kind == .watch ? guardFigure.available : nil
        let wanted = figure == nil ? [] : entry.shooters
        let previous = shooters.first?.facing
        shooters.forEach { $0.removeFromParent() }
        shooters = wanted.map { spot in
            let shooter = ShooterNode(field: field_, figure: figure ?? .dwarf)
            let side = BattleStyle.towerSpriteSide * field_
            // Bild mit Anker (0,5 | 0,2): Anteil im Bild in Punkte um den Fuß.
            shooter.position = CGPoint(x: (spot.x - 0.5) * side, y: (spot.y - 0.2) * side)
            // Hinter der Turmspitze liegende Schützen zuerst, damit der vordere davor steht.
            shooter.zPosition = 1 - spot.y
            if let previous { shooter.restore(previous) }
            return shooter
        }
        shooters.forEach { pulse.addChild($0) }
        applyCap()
    }

    /// Ziele als Szenenpunkte (in Schussreihenfolge); leer = kein Gegner in Reichweite.
    func aim(at goals: [CGPoint], dt: Double, still: Bool) {
        for (index, shooter) in shooters.enumerated() {
            // Hat die Salve nur ein Ziel, nehmen es beide.
            let goal = goals.isEmpty ? nil : goals[min(index, goals.count - 1)]
            let angle = goal.map { g -> Double in
                let from = CGPoint(x: position.x + shooter.position.x, y: position.y + stand.position.y + shooter.position.y)
                return Double(atan2(g.y - from.y, g.x - from.x))
            }
            shooter.aim(at: angle, dt: dt, still: still)
        }
    }

    private func applyCap() {
        guard kind == .spore, let line = TowerCrownTable.entry(for: pictureName).capLine else { return }
        let side = BattleStyle.towerSpriteSide * field_
        let lift = side > 0 ? capLift / side : 0
        for case let sprite as SKSpriteNode in art.children {
            sprite.warpGeometry = lift == 0 ? nil : CapWarp.grid(capLine: line, band: FxStyle.capBand, lift: lift)
        }
    }

    /// Anteil der Bank am Gold, das sie höchstens auszahlt, 0 bis 1.
    var bankFraction: CGFloat { bankWidth > 0 ? bankFill.size.width / bankWidth : 0 }

    /// Stand der Bank aus dem Zustand. Leer: grau und blass (07, „Zwergenbank“).
    func showBank(paid: Int, cap: Int) {
        guard bankBar != nil else { return }
        let fraction = cap > 0 ? min(1, CGFloat(paid) / CGFloat(cap)) : 1
        bankFill.size.width = bankWidth * fraction
        let empty = paid >= cap
        guard empty != bankEmpty else { return }
        bankEmpty = empty
        bankFill.color = empty ? BattleStyle.bankSpent : BattleStyle.bankFill
        art.alpha = empty ? BattleStyle.bankEmptyAlpha : 1
        tint(empty: empty)
    }

    /// Ortslicht multipliziert (colorBlendFactor 1 = Textur × Farbe); eine leere
    /// Bank wird grau, dann zählt das Licht nicht mehr.
    private func tint(empty: Bool) {
        for case let sprite as SKSpriteNode in art.children {
            if empty {
                sprite.color = .gray
                sprite.colorBlendFactor = 0.8
            } else {
                sprite.color = light ?? .white
                sprite.colorBlendFactor = light == nil ? 0 : 1
            }
        }
    }

    /// Gestalt aus dem Zustand (A-5): Bild der Stufe bzw. der Spezialisierung.
    /// Kein Schild „II“/„III“ mehr: Jede Stufe und jede Spezialisierung hat ihr
    /// eigenes Bild, eine Vektorplakette daneben wäre ein Fremdkörper in der
    /// gemalten Welt (G5). Die Zahl steht auf der Tafel.
    private(set) var level = 1
    private(set) var specialization: Specialization?
    /// Name des Bildes, das gerade zu sehen ist; für Tests und den E2E-Zähler.
    private(set) var pictureName: String

    func show(level newLevel: Int, specialization newSpecialization: Specialization?) {
        guard newLevel != level || newSpecialization != specialization else { return }
        level = newLevel
        specialization = newSpecialization
        let name = BattleSprites.towerNameAvailable(kind, level: newLevel, specialization: newSpecialization)
        if name != pictureName, let texture = BattleSprites.texture(named: name) {
            for case let sprite as SKSpriteNode in art.children { sprite.texture = texture }
            pictureName = name
            placeCrown()
        }
        let shadowName = BattleSprites.shadowNameAvailable(kind, level: newLevel, specialization: newSpecialization)
        if let shadow, shadow.name != shadowName, let texture = BattleSprites.texture(named: shadowName) {
            shadow.texture = texture
            shadow.name = shadowName
        }
        if grass != nil, grassMaskName != BattleSprites.grassName(ofPicture: pictureName) { bakeGrass() }
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { fatalError("nicht benutzt") }

    /// Ruhe aus der Effekt-Uhr. Nur der Pilz atmet: Stein tut das nicht (G9).
    /// Phase aus der Kennung, damit nicht alle Pilze im Takt atmen.
    func idle(time: Double, still: Bool) {
        let phase = FxMath.phase(forID: towerID) * 2 * Double.pi
        let wave = still ? 0 : CGFloat(sin(time * 2 * Double.pi / FxStyle.breathPeriod + phase))
        art.yScale = breathes ? 1 + FxStyle.breathAmount * wave : 1
        // Fundament und Schatten erscheinen mit dem Turm, nicht vor ihm.
        shade.alpha = lift.alpha
        grassShadow.alpha = lift.alpha
        // Der Kristall lädt sichtbar (D-187); voll flimmert er ruhig, er wartet.
        let full = charge >= 1
        let level = FxStyle.chargeGlowEmpty + (FxStyle.chargeGlowFull - FxStyle.chargeGlowEmpty) * charge * charge
        let flicker = full && !still ? FxStyle.chargeFlicker * wave : 0
        glow?.alpha = min(1, level + flicker + flare)
        glow?.setScale(0.7 + 0.3 * charge + 0.6 * flare)
    }

    /// Ob der Turm atmet: nur der Sporenturm (lebt), nicht die Steintürme.
    var breathes: Bool { kind == .spore }
}
