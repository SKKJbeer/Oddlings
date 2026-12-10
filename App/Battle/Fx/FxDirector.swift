import OddlingsCore
import SpriteKit
import UIKit

/// Spielt die Effekte der Szene auf einer eigenen Uhr im Bildtakt (D-050).
///
/// Die Szene meldet, was passiert ist; der Director entscheidet, wie es
/// aussieht. Er liest und ändert keinen Spielzustand (Architekturregeln 2
/// und 3). Flüchtige Sprites kommen aus einem Pool, Bewegungen sind Tweens,
/// die `advance(by:)` fortschreibt. So enden Effekte auch in Tests ohne
/// Bildschirm, und kein Bild fordert neuen Speicher an
/// (docs/konzepte/fx-01-bewegung-und-effekte.md).
@MainActor
final class FxDirector {
    /// Was wie oft gespielt wurde. Für Tests und den E2E-Zähler `fx.stats`.
    struct Stats: Equatable {
        var arrows = 0, bolts = 0, combos = 0, spores = 0, hits = 0
        var deaths = 0, coins = 0, builds = 0, sells = 0, leaks = 0, spawns = 0
        var casts = 0, impacts = 0, walls = 0
        /// Treffer und Stürze, die als Bildfolge gespielt wurden (FX 02).
        var flinches = 0, falls = 0
        var dropped = 0
        /// Auszahlungen und leer gewordene Banken (P2-5).
        var payouts = 0, empties = 0
        /// Aufgewertete Türme (P2-6); davon spezialisiert (A-2).
        var upgrades = 0, specializations = 0
        /// Funken an der Panzerung und Hinweise auf sie (P2-10).
        var armorSparks = 0, armorHints = 0
        /// „Sporenfunke!“ über dem Ziel und davon die mit Satz; Hände des Einstiegs (P2-8).
        var callouts = 0, sentences = 0, guides = 0
        /// Rufe des Bosses (P3-4).
        var summons = 0
        /// Schildhaltungen der Bildfolge (FX 03): gehoben, gesenkt.
        var guards = 0, unguards = 0
        /// Heilpulse der Moorhexe, Zerfälle des Pilzbalgs, Hinweise auf die Heilung (D-175, D-176).
        var heals = 0, splits = 0, healHints = 0
        /// Laufen (A-1): Staub beim Aufsetzen, Figuren, die einen Eckbogen
        /// betreten, und Bilder mit zwei fast deckungsgleichen Gegnern.
        var footfalls = 0, bends = 0, stacked = 0
        /// Effektbudget (A-5 Teil 2): gedämpft gespielte Wolken (D-181) und
        /// Goldzahlen, die in eine laufende eingingen (D-183).
        var damped = 0, merged = 0
        /// Türme zielen (A-5 Teil 3): Schussfolgen der Schützen, einziehende
        /// Funken am Blitzkristall.
        var shots = 0, motes = 0
        /// Treffer auf Flieger (R2-B Teil 2, D-379): Wach- und Blitzturm treffen in der Luft.
        var airHits = 0
        /// Abpraller am Schild eines Schildträgers (R2-C, D-396).
        var deflects = 0
        var avalanches = 0
        /// Konterfunken (T-3, D-453): starke und schwache Treffer.
        var strongHits = 0, weakHits = 0
        /// Wucht (0.84.2, D-466): Treffer an und Stürze von zähen Gegnern.
        var heavyHits = 0, heavyFalls = 0
        /// Bodenhaftung (G-1, D-555): erschienene Gegner mit Kontaktschatten.
        var grounded = 0

        var summary: String {
            "arrows=\(arrows) bolts=\(bolts) combos=\(combos) spores=\(spores) hits=\(hits) deaths=\(deaths) "
                + "coins=\(coins) builds=\(builds) sells=\(sells) leaks=\(leaks) spawns=\(spawns) "
                + "casts=\(casts) impacts=\(impacts) walls=\(walls) flinches=\(flinches) falls=\(falls) dropped=\(dropped)"
                + " payouts=\(payouts) empties=\(empties) upgrades=\(upgrades) specializations=\(specializations)"
                + " armorSparks=\(armorSparks) armorHints=\(armorHints)"
                + " callouts=\(callouts) sentences=\(sentences) guides=\(guides) summons=\(summons)"
                + " guards=\(guards) unguards=\(unguards) heals=\(heals) splits=\(splits) healHints=\(healHints)"
                + " footfalls=\(footfalls) bends=\(bends) stacked=\(stacked) damped=\(damped) merged=\(merged)"
                + " shots=\(shots) motes=\(motes) airHits=\(airHits) deflects=\(deflects) avalanches=\(avalanches)"
                + " strongHits=\(strongHits) weakHits=\(weakHits) heavyHits=\(heavyHits) heavyFalls=\(heavyFalls)"
                + " grounded=\(grounded)"
        }
    }

    enum End { case keep, remove, recycle }

    private struct Tween {
        let node: SKNode
        let key: String?
        let start: Double
        let duration: Double
        let end: End
        let update: (SKNode, Double) -> Void
        let onEnd: (() -> Void)?
        /// Fassung dieses Schlüssels am Knoten; eine neuere ersetzt sie (D-309).
        var generation = 0
    }

    /// Knoten und Schlüssel einer ersetzbaren Bewegung.
    private struct TweenKey: Hashable {
        let node: ObjectIdentifier
        let key: String
    }
    /// Neueste Fassung je Knoten und Schlüssel (L-1, D-309). Ersetzen war eine
    /// Suche durch alle laufenden Bewegungen, bei jedem Treffer; jetzt zählt der
    /// Schlüssel hoch, und die alte Fassung fällt im nächsten Schritt weg.
    private var generations: [TweenKey: Int] = [:]

    /// Ersetzt durch eine neuere Bewegung mit demselben Schlüssel?
    private func isStale(_ tween: Tween) -> Bool {
        guard let key = tween.key else { return false }
        return generations[TweenKey(node: ObjectIdentifier(tween.node), key: key)] != tween.generation
    }

    /// Die Ebene der flüchtigen Effekte, in der Welt-Node der Szene.
    let layer: SKNode
    /// Wird beim Wackeln verschoben; enthält Boden, Türme, Gegner und Effekte.
    let world: SKNode
    var field: CGFloat
    /// „Bewegung reduzieren" in iOS: kein Wackeln, kein Atmen.
    var reduceMotion: Bool
    private(set) var time: Double = 0
    private(set) var stats = Stats()
    private(set) var activeSprites = 0
    private var pool: [SKSpriteNode] = []
    private var tweens: [Tween] = []
    private var trauma: Double = 0
    private var random = FxRandom(seed: 1)
    /// Wann der nächste Pfeil beim Gegner ankommt. Aufblitzen und Tod warten
    /// darauf, denn die Simulation trifft sofort.
    private var arrivals: [Int: Double] = [:]
    /// Große Wolken je Bereich (D-181).
    private(set) var budget = FxAreaBudget(limit: FxStyle.cloudsPerArea, dampedShare: FxStyle.cloudDampedShare,
                                           dampedAlpha: FxStyle.cloudDampedAlpha)
    /// Goldzahlen, die noch steigen und weitere Beute aufnehmen (D-183).
    private struct GoldTag {
        let node: SKNode
        let position: CGPoint
        var total: Int
        let born: Double
    }
    private var goldTags: [GoldTag] = []
    /// Letzter sichtbarer Heilpuls je Hexe (`FxStyle.healGap`).
    private var lastHeal: [Int: Double] = [:]
    /// Meldet jeden Sporenfunken mit seinem Ort. Ob es der erste der Mission
    /// ist, weiß nur die Szene.
    var onCombo: ((CGPoint) -> Void)?

    init(layer: SKNode, world: SKNode, field: CGFloat, reduceMotion: Bool = UIAccessibility.isReduceMotionEnabled) {
        self.layer = layer
        self.world = world
        self.field = field
        self.reduceMotion = reduceMotion
        FxTextures.prewarm()
    }

    var runningTweens: Int { tweens.reduce(0) { $0 + (isStale($1) ? 0 : 1) } }
    /// Wann der fliegende Pfeil beim Gegner ankommt, nil ohne Pfeil.
    func arrival(for enemyID: Int) -> Double? { arrivals[enemyID] }
    var pooledSprites: Int { pool.count }

    // MARK: Uhr

    /// Ein Bild weiter. `dt` = 0 hält alles an (Pause).
    func advance(by dt: Double) {
        guard dt > 0 else { return }
        time += dt
        trauma = max(0, trauma - FxStyle.shakeDecay * dt)
        let offset = reduceMotion ? .zero : FxMath.shake(trauma: trauma, time: time, amplitude: FxStyle.shakeAmplitude)
        world.position = CGPoint(x: CGFloat(offset.x) * field, y: CGFloat(offset.y) * field)

        // In-place verdichten: kein neues Feld je Bild.
        var finished: [Tween] = []
        var write = 0
        for read in tweens.indices {
            let tween = tweens[read]
            // Ersetzt: fällt weg wie vorher beim Entfernen, ohne Ende und ohne Rückgabe.
            if isStale(tween) { continue }
            if time >= tween.start {
                let t = tween.duration > 0 ? min(1, (time - tween.start) / tween.duration) : 1
                tween.update(tween.node, t)
                if t >= 1 {
                    finished.append(tween)
                    continue
                }
            }
            tweens[write] = tween
            write += 1
        }
        tweens.removeLast(tweens.count - write)
        // Erst danach: Ein Ende darf neue Effekte starten.
        for tween in finished { finish(tween) }
        for (id, arrival) in arrivals where arrival <= time { arrivals[id] = nil }
    }

    /// Alles abräumen (Neustart, neue Größe).
    func reset() {
        // Ersetzte überspringen: ihr Knoten gehört der neueren Bewegung, sonst
        // käme ein Bild zweimal in den Vorrat.
        for tween in tweens where !isStale(tween) {
            switch tween.end {
            case .keep: break
            case .remove: tween.node.removeFromParent()
            case .recycle: if let sprite = tween.node as? SKSpriteNode { recycle(sprite) }
            }
        }
        tweens = []
        generations = [:]
        // Was ohne Bewegung steht (das Bollwerk), geht mit.
        layer.removeAllChildren()
        arrivals = [:]
        budget.reset()
        goldTags = []
        trauma = 0
        world.position = .zero
    }

    private func finish(_ tween: Tween) {
        if let key = tween.key {
            let id = TweenKey(node: ObjectIdentifier(tween.node), key: key)
            if generations[id] == tween.generation { generations[id] = nil }
        }
        tween.onEnd?()
        switch tween.end {
        case .keep: break
        case .remove: tween.node.removeFromParent()
        case .recycle: if let sprite = tween.node as? SKSpriteNode { recycle(sprite) }
        }
    }

    /// Bewegung von `node` über `duration`, Fortschritt 0 bis 1 an `update`.
    /// Ein Schlüssel ersetzt eine laufende Bewegung gleicher Art am selben Node.
    private func animate(_ node: SKNode, key: String? = nil, delay: Double = 0, duration: Double,
                         end: End = .keep, onEnd: (() -> Void)? = nil,
                         _ update: @escaping (SKNode, Double) -> Void) {
        var tween = Tween(node: node, key: key, start: time + delay, duration: duration,
                          end: end, update: update, onEnd: onEnd)
        if let key {
            let id = TweenKey(node: ObjectIdentifier(node), key: key)
            let generation = (generations[id] ?? 0) + 1
            generations[id] = generation
            tween.generation = generation
        }
        tweens.append(tween)
    }

    private func after(_ delay: Double, _ action: @escaping () -> Void) {
        animate(layer, delay: delay, duration: 0, onEnd: action) { _, _ in }
    }

    private func shake(_ amount: Double) {
        trauma = min(1, trauma + amount)
    }

    // MARK: Pool

    /// Ein Sprite aus dem Pool, unsichtbar, bis seine Bewegung beginnt.
    /// Nil, wenn die Grenze erreicht ist; Zierteile entfallen schon früher.
    private func sprite(_ name: FxTextures.Name?, essential: Bool) -> SKSpriteNode? {
        let limit = essential ? FxStyle.maxSprites : Int(Double(FxStyle.maxSprites) * FxStyle.optionalShare)
        guard activeSprites < limit else {
            stats.dropped += 1
            return nil
        }
        let sprite = pool.popLast() ?? SKSpriteNode()
        sprite.texture = name.map { FxTextures.texture($0) }
        sprite.color = .white
        sprite.colorBlendFactor = name == nil ? 1 : 0
        sprite.blendMode = .alpha
        sprite.alpha = 0
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        sprite.zRotation = 0
        sprite.setScale(1)
        sprite.zPosition = 0
        let side = field * 0.3
        sprite.size = CGSize(width: side, height: side)
        layer.addChild(sprite)
        activeSprites += 1
        return sprite
    }

    private func recycle(_ sprite: SKSpriteNode) {
        sprite.removeFromParent()
        pool.append(sprite)
        activeSprites -= 1
    }

    private func tinted(_ sprite: SKSpriteNode, _ color: SKColor, additive: Bool = false) {
        sprite.color = color
        sprite.colorBlendFactor = 1
        sprite.blendMode = additive ? .add : .alpha
    }

    private func vec(_ point: CGPoint) -> Vec { Vec(x: Double(point.x), y: Double(point.y)) }
    private func point(_ vec: Vec) -> CGPoint { CGPoint(x: vec.x, y: vec.y) }
    private func spread(_ range: ClosedRange<Double>) -> Double { Double.random(in: range, using: &random) }

    // MARK: Gegner

    /// Erscheinen am Wegbeginn: wächst aus einem Staubwölkchen.
    func spawn(_ enemy: EnemyNode) {
        stats.spawns += 1
        if enemy.hasContactShadow { stats.grounded += 1 }
        enemy.alpha = 0
        animate(enemy.reaction, key: "react", duration: FxStyle.spawnLife) { node, t in
            node.setScale(CGFloat(0.3 + 0.7 * Ease.backOut(t)))
        }
        animate(enemy, key: "fade", duration: FxStyle.spawnLife * 0.6) { node, t in node.alpha = CGFloat(t) }
        dust(at: enemy.position, count: 3, radius: 0.3, size: 0.35)
    }

    /// Staub beim Aufsetzen (A-1): ein bis zwei kleine Wölkchen an den Füßen,
    /// höchstens `FxStyle.dustPerEnemy` je Figur gleichzeitig. Zierde, fällt
    /// bei voller Grenze als Erstes weg.
    func footfall(_ enemy: EnemyNode, size: Double) {
        guard !reduceMotion, enemy.activeDust < FxStyle.dustPerEnemy else { return }
        let count = size > 0.25 ? 2 : 1
        var made = 0
        for index in 0..<count {
            guard enemy.activeDust < FxStyle.dustPerEnemy, let puff = sprite(.puff, essential: false) else { break }
            puff.zPosition = FxStyle.groundCloudZ
            made += 1
            enemy.activeDust += 1
            tinted(puff, FxStyle.dust)
            let side = field * CGFloat(size * spread(0.85...1.15))
            puff.size = CGSize(width: side, height: side)
            // Hinter der Figur, nach außen treibend: Staub bleibt zurück.
            let away = -enemy.facing * (index == 0 ? 1 : -0.4)
            let start = enemy.position
            let reach = Double(field) * size * 0.9
            animate(puff, duration: FxStyle.footDustLife, end: .recycle,
                    onEnd: { [weak enemy] in enemy.map { $0.activeDust = max(0, $0.activeDust - 1) } }) { [field = self.field] node, t in
                let s = Ease.cubicOut(t)
                node.position = CGPoint(x: start.x + CGFloat(Double(away) * reach * s),
                                        y: start.y + field * 0.12 * CGFloat(s))
                node.setScale(CGFloat(0.5 + 0.8 * s))
                node.alpha = FxStyle.footDustAlpha * CGFloat(1 - Ease.quadIn(t))
            }
        }
        if made > 0 { stats.footfalls += 1 }
    }

    func noteBend() { stats.bends += 1 }
    func noteStacked() { stats.stacked += 1 }

    /// Treffer: helles Aufblitzen, Rückstoß gegen die Laufrichtung, kurzes
    /// Stauchen, mit Bildfolge dazu das Zucken. Wartet auf einen fliegenden Pfeil.
    func hit(_ enemy: EnemyNode) {
        let start = max(time, arrivals[enemy.enemyID] ?? time)
        guard start - enemy.lastHit >= FxStyle.hitFlashGap else { return }
        enemy.lastHit = start
        stats.hits += 1
        if enemy.lift > 0 { stats.airHits += 1 }
        let delay = start - time
        // Schwere Figuren wanken weniger und stauchen kaum: Das Gewicht zeigt sich
        // daran, dass ein Treffer sie nicht umwirft (D-466).
        let weight = 1 - FxStyle.heftKnockbackCut * enemy.heft
        if enemy.heft >= FxStyle.heftThud { stats.heavyHits += 1 }
        let knock = FxStyle.hitKnockback * field * weight
        if let flash = enemy.flash {
            animate(flash, key: "flash", delay: delay, duration: FxStyle.hitLife) { node, t in
                node.alpha = FxStyle.hitFlashAlpha * CGFloat(1 - Ease.quadIn(t))
            }
        }
        if !enemy.hitFrames.isEmpty {
            // Zucken als Bildfolge: Der Rumpf knickt weg, statt dass das Bild staucht.
            stats.flinches += 1
            let frames = enemy.hitFrames
            animate(enemy.body, key: "frames", delay: delay, duration: FxStyle.hitFramesLife,
                    onEnd: { [weak enemy] in enemy?.release() }) { [weak enemy] _, t in
                enemy?.hold(frames[FxMath.onceFrame(t, frames: frames.count)])
            }
        }
        animate(enemy.reaction, key: "react", delay: delay, duration: FxStyle.hitLife * 1.6) { [weak enemy] node, t in
            let back = CGFloat(sin(Double.pi * min(1, t * 1.4)))
            node.position = CGPoint(x: -knock * back * (enemy?.facing ?? 1), y: 0)
            node.xScale = 1 + 0.12 * back * weight
            node.yScale = 1 - 0.12 * back * weight
        }
    }

    /// Die Panzerung schluckt einen Treffer (P2-10): heller Funke, der vom
    /// Schild abprallt. Gibt zurück, ob er gespielt wurde, damit der Klang
    /// derselben Grenze folgt.
    @discardableResult
    func armor(_ enemy: EnemyNode) -> Bool {
        let start = max(time, arrivals[enemy.enemyID] ?? time)
        guard start - enemy.lastArmorSpark >= FxStyle.armorSparkGap else { return false }
        enemy.lastArmorSpark = start
        stats.armorSparks += 1
        let at = CGPoint(x: enemy.position.x, y: enemy.position.y + enemy.lift + enemy.height * 0.6)
        if start > time {
            after(start - time) { [weak self] in self?.sparks(at: at, count: 4, color: FxStyle.armorSpark, speed: 2.2, size: 0.18) }
        } else {
            sparks(at: at, count: 4, color: FxStyle.armorSpark, speed: 2.2, size: 0.18)
        }
        return true
    }

    /// Abprall am Schild (D-396): kalte Funken vorn am Schild, in Laufrichtung.
    /// Gedrosselt je Gegner wie der Panzerfunke; `false` heißt, es spielt nichts,
    /// und dann auch kein Klang.
    func deflect(_ enemy: EnemyNode) -> Bool {
        let start = max(time, arrivals[enemy.enemyID] ?? time)
        guard start - enemy.lastDeflect >= FxStyle.deflectSparkGap else { return false }
        enemy.lastDeflect = start
        stats.deflects += 1
        let at = CGPoint(x: enemy.position.x + enemy.facing * enemy.height * FxStyle.shieldReach,
                         y: enemy.position.y + enemy.lift + enemy.height * 0.5)
        let play: () -> Void = { [weak self] in
            self?.sparks(at: at, count: FxStyle.deflectSparks, color: FxStyle.deflectSpark, speed: 2.6, size: 0.16)
        }
        if start > time { after(start - time, play) } else { play() }
        return true
    }

    /// Konter (T-3, D-453): goldene Funken, wenn der Turm stark trifft, graue, wenn er
    /// schwach trifft. `false` heißt, es spielt nichts, und dann auch kein Klang.
    func matchup(_ enemy: EnemyNode, strong: Bool) -> Bool {
        let start = max(time, arrivals[enemy.enemyID] ?? time)
        guard start - enemy.lastMatchup >= FxStyle.matchupSparkGap else { return false }
        enemy.lastMatchup = start
        if strong { stats.strongHits += 1 } else { stats.weakHits += 1 }
        let at = CGPoint(x: enemy.position.x, y: enemy.position.y + enemy.lift + enemy.height * 0.7)
        let color = strong ? FxStyle.strongSpark : FxStyle.weakSpark
        let play: () -> Void = { [weak self] in
            self?.sparks(at: at, count: FxStyle.matchupSparks, color: color, speed: strong ? 2.8 : 1.4, size: strong ? 0.2 : 0.14)
        }
        if start > time { after(start - time, play) } else { play() }
        return true
    }

    /// Der Boss ruft (P3-4): grüner Dunst steigt an seiner Stelle auf. Die
    /// Gerufenen erscheinen mit ihrem eigenen Auftritt (`spawn`).
    func summon(_ boss: EnemyNode) {
        stats.summons += 1
        let at = CGPoint(x: boss.position.x, y: boss.position.y + boss.lift + boss.height * 0.3)
        sparks(at: at, count: FxStyle.summonSparks, color: FxStyle.summonColor, speed: 1.6, size: 0.3)
        // Mit Bildfolge hebt er den Stab und stößt ihn auf; die Folge endet in
        // der Schildhaltung, `release` kehrt dorthin zurück.
        guard !boss.summonFrames.isEmpty else { return }
        let frames = boss.summonFrames
        animate(boss.body, key: "frames", duration: FxStyle.summonFramesLife,
                onEnd: { [weak boss] in boss?.release() }) { [weak boss] _, t in
            boss?.hold(frames[FxMath.onceFrame(t, frames: frames.count)])
        }
    }

    /// Der Schild steigt (FX 03): Schildarm vor, Knie beugen; das letzte Bild
    /// bleibt stehen, bis `lowerShield`. Ohne Folge trägt die Kuppel allein.
    func raiseShield(_ boss: EnemyNode) {
        guard let last = boss.shieldFrames.last else { return }
        stats.guards += 1
        let frames = boss.shieldFrames
        boss.guardPose(last)
        animate(boss.body, key: "frames", duration: FxStyle.shieldFramesLife,
                onEnd: { [weak boss] in boss?.release() }) { [weak boss] _, t in
            boss?.hold(frames[FxMath.onceFrame(t, frames: frames.count)])
        }
    }

    /// Der Schild fällt: dieselbe Folge rückwärts, danach läuft er wieder.
    func lowerShield(_ boss: EnemyNode) {
        guard boss.guardFrame != nil else { return }
        stats.unguards += 1
        let frames = Array(boss.shieldFrames.reversed())
        boss.guardPose(nil)
        animate(boss.body, key: "frames", duration: FxStyle.shieldFramesLife,
                onEnd: { [weak boss] in boss?.release() }) { [weak boss] _, t in
            boss?.hold(frames[FxMath.onceFrame(t, frames: frames.count)])
        }
    }

    /// Die Moorhexe heilt (D-175): grüner Ring in der Reichweite der Regel um sie,
    /// je Geheiltem ein Funke, der nach oben steigt. Gibt zurück, ob er gespielt
    /// wurde, damit der Klang derselben Grenze folgt.
    @discardableResult
    func heal(_ healer: EnemyNode, patients: [EnemyNode], radius: Double) -> Bool {
        guard time - (lastHeal[healer.enemyID] ?? -.infinity) >= FxStyle.healGap else { return false }
        lastHeal[healer.enemyID] = time
        stats.heals += 1
        ring(at: healer.position, radius: radius, color: FxStyle.healColor, duration: FxStyle.healRingLife,
             flatten: 0.45, additive: true)
        for patient in patients {
            sparks(at: CGPoint(x: patient.position.x, y: patient.position.y + patient.lift + patient.height * 0.6),
                   count: FxStyle.healSparks, color: FxStyle.healColor, speed: 0.6, size: 0.18)
        }
        return true
    }

    /// Beim ersten Heilen einer Mission ein kurzer Hinweis über der Hexe, wie bei der Panzerung.
    func healHint(_ healer: EnemyNode) {
        stats.healHints += 1
        hint(at: CGPoint(x: healer.position.x, y: healer.position.y + healer.lift + healer.height * 1.6), text: BattleTexts.healHint)
    }

    /// Der Pilzbalg platzt (D-176): Sporenwolke und Druckring am Todesort; die
    /// Sporlinge erscheinen darin über `spawn`.
    func split(at position: CGPoint) {
        stats.splits += 1
        ring(at: position, radius: 0.6, color: FxStyle.splitColor, duration: FxStyle.splitRingLife, flatten: 0.45)
        sparks(at: CGPoint(x: position.x, y: position.y + field * 0.3), count: FxStyle.splitPuffs,
               color: FxStyle.splitColor, speed: 1.2, size: 0.25)
        dust(at: position, count: FxStyle.splitPuffs, radius: 0.5, size: 0.5)
    }

    /// Beim ersten gepanzerten Gegner einer Mission ein kurzer Hinweis über ihm.
    func armorHint(_ enemy: EnemyNode) {
        stats.armorHints += 1
        hint(at: CGPoint(x: enemy.position.x, y: enemy.position.y + enemy.lift + enemy.height * 1.6), text: BattleTexts.armorHint)
    }

    /// Tod: Treffer-Halt, Stauchen, Zerplatzen in Rauch, Splittern und Münzen;
    /// mit Bildfolge kippt die Figur um, statt zu zerplatzen.
    /// Die Szene hat den Gegner schon aus ihrer Liste genommen; der Director
    /// entfernt ihn am Ende.
    func death(_ enemy: EnemyNode, reward: Int) {
        stats.deaths += 1
        enemy.hideHealth()
        let delay = max(0, (arrivals[enemy.enemyID] ?? time) - time)
        let falls = !enemy.dieFrames.isEmpty
        if let flash = enemy.flash {
            // Beim Zerplatzen bleibt das Bild hell; beim Sturz verblasst das
            // Aufblitzen, sonst fiele eine weiße Figur um.
            animate(flash, key: "flash", delay: delay, duration: falls ? FxStyle.hitLife * 2 : FxStyle.deathLife * 0.5) { node, t in
                node.alpha = CGFloat(falls ? 1 - t : 1 - t * 0.3)
            }
        }
        if falls {
            // Sturz als Bildfolge statt Zerplatzen: Die Figur kippt um, danach
            // erst Rauch und Münzen. Derselbe Schlüssel wie das Zucken, damit
            // ein laufendes Zucken den Sturz nicht mit `release` zurücksetzt.
            stats.falls += 1
            let frames = enemy.dieFrames
            animate(enemy.body, key: "frames", delay: delay, duration: FxStyle.deathFramesLife) { [weak enemy] _, t in
                enemy?.hold(frames[FxMath.onceFrame(t, frames: frames.count)])
            }
        }
        let life = falls ? FxStyle.deathFramesLife + FxStyle.deathLife * 0.5 : FxStyle.deathLife
        animate(enemy.reaction, key: "react", delay: delay, duration: FxStyle.deathLife) { node, t in
            guard !falls else {
                // Kein Stauchen: Die Bildfolge zeigt den Sturz.
                node.position = .zero
                node.setScale(1)
                return
            }
            if t < 0.3 {
                // Erst zusammendrücken …
                let s = Ease.quadOut(t / 0.3)
                node.xScale = CGFloat(1 + 0.3 * s)
                node.yScale = CGFloat(1 - 0.35 * s)
            } else {
                // … dann platzen.
                let s = Ease.backIn((t - 0.3) / 0.7)
                node.xScale = CGFloat(1.3 * (1 - s))
                node.yScale = CGFloat(0.65 * (1 - s) + 0.6 * s * (1 - s))
            }
        }
        animate(enemy, key: "fade", delay: delay, duration: life, end: .remove) { node, t in
            node.alpha = CGFloat(1 - Ease.quadIn(max(0, t - 0.5) * 2))
        }
        let center = CGPoint(x: enemy.position.x, y: enemy.position.y + enemy.lift + enemy.height * 0.45)
        let color = FxStyle.enemyColor(enemy.kind)
        let heft = enemy.heft
        let feet = enemy.position
        if heft >= FxStyle.heftThud { stats.heavyFalls += 1 }
        after(delay + (falls ? FxStyle.deathFramesLife * 0.8 : FxStyle.deathLife * 0.55)) { [weak self] in
            guard let self else { return }
            self.burst(at: center, color: color, scale: 1 + FxStyle.heftBurst * heft)
            if heft >= FxStyle.heftThud {
                // Ein zäher Gegner fällt schwer: Staub am Boden und ein kurzes Beben (D-466).
                self.dust(at: feet, count: 4, radius: 0.45, size: 0.5)
                if !self.reduceMotion { self.shake(FxStyle.heftShake * Double(heft)) }
            }
            self.gold(reward, at: center)
        }
    }

    /// Durchbruch: Gegner schrumpft ins Tor, Festung bebt, Bild wackelt.
    func leak(_ enemy: EnemyNode, into gate: CGPoint, fortress: SKNode, rest: CGPoint, flash: SKNode) {
        stats.leaks += 1
        enemy.hideHealth()
        let from = enemy.position
        animate(enemy, key: "fade", duration: FxStyle.leakLife, end: .remove) { node, t in
            let s = CGFloat(Ease.quadIn(t))
            node.position = CGPoint(x: from.x + (gate.x - from.x) * s, y: from.y + (gate.y - from.y) * s)
            node.setScale(1 - 0.7 * s)
            node.alpha = 1 - s
        }
        animate(fortress, key: "quake", duration: FxStyle.leakLife * 1.4) { [field = self.field] node, t in
            let wobble = CGFloat(sin(t * Double.pi * 9) * (1 - t))
            node.position = CGPoint(x: rest.x + wobble * field * 0.08, y: rest.y)
        }
        animate(flash, key: "flash", duration: FxStyle.leakLife * 1.4) { node, t in
            node.alpha = CGFloat(1 - Ease.quadOut(t))
        }
        shake(FxStyle.shakeLeak)
    }

    // MARK: Türme

    /// Errichten (A-2, P3): Ein Erdfleck dunkelt auf, drei Balken stehen als
    /// Gerüst, der Turm wächst von unten aus dem Boden, zwei Hammerschläge
    /// sprühen Funken und Staub, beim letzten federt er kurz nach. Kein Sturz
    /// und kein Wackeln des Bildes mehr: So liest es sich als gebaut, nicht
    /// als abgeworfen (Review P3).
    func build(_ tower: TowerNode) {
        stats.builds += 1
        let base = tower.position
        ring(at: CGPoint(x: base.x, y: base.y + field * 0.04), radius: 0.7, color: FxStyle.earthPatch,
             duration: FxStyle.buildLife, flatten: 0.38)
        guard !reduceMotion else {
            tower.lift.alpha = 0
            animate(tower.lift, key: "lift", duration: FxStyle.buildLife * 0.5) { node, t in
                node.position = .zero
                node.setScale(1)
                node.alpha = CGFloat(t)
            }
            return
        }
        let grow = FxStyle.buildGrowFrom...FxStyle.buildGrowUntil
        tower.lift.alpha = 0
        tower.lift.yScale = 0
        animate(tower.lift, key: "lift", duration: FxStyle.buildLife) { node, t in
            node.position = .zero
            let g = (t - grow.lowerBound) / (grow.upperBound - grow.lowerBound)
            node.alpha = CGFloat(min(1, max(0, g * 2.5)))
            if t < grow.upperBound {
                // Wächst aus dem Fuß: Der Anker des Bildes liegt auf dem Boden.
                node.yScale = CGFloat(Ease.cubicOut(g))
                node.xScale = CGFloat(0.92 + 0.08 * Ease.cubicOut(g))
            } else {
                let s = (t - grow.upperBound) / (1 - grow.upperBound)
                let settle = CGFloat(sin(s * Double.pi) * (1 - s))
                node.yScale = 1 + 0.06 * settle
                node.xScale = 1 - 0.03 * settle
            }
        }
        scaffold(around: tower)
        for at in FxStyle.buildHammerAt {
            after(FxStyle.buildLife * at) { [weak self] in
                guard let self else { return }
                let top = CGPoint(x: base.x + self.field * CGFloat(self.spread(-0.2...0.2)),
                                  y: base.y + self.field * CGFloat(0.35 + 0.4 * at))
                self.sparks(at: top, count: FxStyle.hammerSparks, color: FxStyle.gold, speed: 2.2, size: 0.18)
                self.dust(at: base, count: FxStyle.dustPuffs / 2, radius: 0.45, size: 0.4)
            }
        }
    }

    /// Drei Balken um den Fuß: hoch, solange der Turm wächst, dann fallen sie
    /// zur Seite weg. Zwei stehen hinter dem Turm, einer davor.
    private func scaffold(around tower: TowerNode) {
        let height = FxStyle.scaffoldHeight * field, width = max(1.5, FxStyle.scaffoldWidth * field)
        let offsets: [(x: CGFloat, z: CGFloat, lean: CGFloat)] = [(-1, -0.5, 0.08), (1, -0.5, -0.08), (0.15, 0.5, 0.02)]
        for (index, spot) in offsets.enumerated() {
            let beam = SKSpriteNode(color: FxStyle.scaffoldWood, size: CGSize(width: width, height: height))
            beam.anchorPoint = CGPoint(x: 0.5, y: 0)
            beam.position = CGPoint(x: spot.x * FxStyle.scaffoldSpread * field, y: -field * 0.12)
            beam.zPosition = spot.z
            beam.zRotation = spot.lean
            beam.yScale = 0
            beam.name = "build.scaffold"
            tower.addChild(beam)
            let side: CGFloat = spot.x < 0 ? 1 : -1
            animate(beam, duration: FxStyle.buildLife, end: .remove) { node, t in
                let rise = FxStyle.buildScaffoldUntil
                if t < rise {
                    node.yScale = CGFloat(Ease.backOut(t / rise))
                    node.alpha = 1
                } else if t < FxStyle.buildGrowUntil {
                    node.yScale = 1
                } else {
                    let s = (t - FxStyle.buildGrowUntil) / (1 - FxStyle.buildGrowUntil)
                    node.zRotation = spot.lean + side * CGFloat(Ease.quadIn(s)) * (0.9 + 0.2 * CGFloat(index))
                    node.alpha = CGFloat(1 - s)
                }
            }
        }
    }

    /// Verkauf: Turm versinkt in Staub, Münzen springen auf.
    func sell(_ tower: TowerNode, refund: Int) {
        stats.sells += 1
        animate(tower.lift, key: "lift", duration: FxStyle.sellLife) { [field = self.field] node, t in
            let s = CGFloat(Ease.quadIn(t))
            node.position = CGPoint(x: CGFloat(sin(t * 40)) * field * 0.03 * (1 - s), y: -field * 0.35 * s)
            node.yScale = 1 - 0.7 * s
            node.xScale = 1 + 0.1 * s
            node.alpha = 1 - s
        }
        animate(tower, key: "remove", duration: FxStyle.sellLife, end: .remove) { _, _ in }
        // Der Schatten liegt in der Schattenebene der Szene (D-120) und gehen mit.
        animate(tower.shade, key: "remove", duration: FxStyle.sellLife, end: .remove) { node, t in
            node.alpha = CGFloat(1 - t)
        }
        dust(at: tower.position, count: FxStyle.dustPuffs, radius: 0.55, size: 0.55)
        let top = CGPoint(x: tower.position.x, y: tower.position.y + field * 0.6)
        coins(at: top, count: FxStyle.coinsPerKill)
        label("+\(refund)", at: CGPoint(x: top.x, y: top.y + field * 0.4), color: FxStyle.gold)
    }

    /// Aufwerten (A-2): Eine Lichtsäule in Turmfarbe steigt aus dem Fuß, der
    /// Turm streckt sich, Funken. Das neue Bild setzt `TowerNode.show(level:specialization:)`,
    /// im selben Bild, in dem die Säule am hellsten ist.
    func upgrade(_ tower: TowerNode) {
        stats.upgrades += 1
        let color = BattleStyle.towerColor(tower.kind)
        animate(tower.lift, key: "lift", duration: FxStyle.upgradeLife) { node, t in
            let stretch = CGFloat(sin(min(1, t * 1.6) * Double.pi)) * FxStyle.upgradeStretch * CGFloat(1 - t)
            node.position = .zero
            node.alpha = 1
            node.yScale = 1 + stretch
            node.xScale = 1 - stretch * 0.4
        }
        pillar(at: tower.position, color: color, duration: FxStyle.upgradeLife)
        ring(at: tower.position, radius: 0.9, color: FxStyle.gold, duration: FxStyle.upgradeLife, flatten: 0.38)
        if !reduceMotion {
            sparks(at: CGPoint(x: tower.position.x, y: tower.position.y + field * 0.7), count: FxStyle.hammerSparks * 2,
                   color: color, speed: 2.6, size: 0.2)
        }
        label(BattleTexts.levelTag(tower.level), at: CGPoint(x: tower.position.x, y: tower.position.y + field * 1.1), color: FxStyle.gold)
    }

    /// Spezialisieren (A-2): Ein Wirbel in Turmfarbe am Boden, der Turm sinkt
    /// kurz hinein und kommt als neue Gestalt hoch, ein Ring läuft über den Boden.
    func specialize(_ tower: TowerNode) {
        stats.upgrades += 1
        stats.specializations += 1
        let color = BattleStyle.towerColor(tower.kind)
        let base = tower.position
        if reduceMotion {
            pillar(at: base, color: color, duration: FxStyle.specializeLife)
        } else {
            animate(tower.lift, key: "lift", duration: FxStyle.specializeLife) { [field = self.field] node, t in
                // Hinunter bis zur Hälfte, dann mit Schwung zurück.
                let down = t < 0.45 ? Ease.quadIn(t / 0.45) : 1 - Ease.backOut((t - 0.45) / 0.55)
                node.position = CGPoint(x: 0, y: -FxStyle.specializeSink * field * CGFloat(down))
                node.alpha = CGFloat(1 - 0.5 * down)
                node.yScale = CGFloat(1 - 0.3 * down)
                node.xScale = 1
            }
            for index in 0..<FxStyle.swirlSparks {
                guard let spark = sprite(.spark, essential: false) else { break }
                tinted(spark, color, additive: true)
                spark.size = CGSize(width: field * 0.22, height: field * 0.22 / FxTextures.aspect(.spark))
                spark.zPosition = 4
                let phase = Double(index) / Double(FxStyle.swirlSparks) * 2 * Double.pi
                animate(spark, duration: FxStyle.specializeLife, end: .recycle) { [field = self.field] node, t in
                    let angle = phase + t * 3 * Double.pi
                    let radius = Double(field) * 0.75 * (1 - 0.6 * t)
                    node.position = CGPoint(x: base.x + CGFloat(cos(angle) * radius),
                                            y: base.y + CGFloat(sin(angle) * radius * 0.38) + field * CGFloat(t) * 0.9)
                    node.zRotation = CGFloat(angle + Double.pi / 2)
                    node.alpha = CGFloat(sin(t * Double.pi))
                }
            }
        }
        after(FxStyle.specializeLife * 0.45) { [weak self] in
            guard let self else { return }
            self.ring(at: base, radius: 1.3, color: color, duration: 0.4, flatten: 0.38, additive: true)
            self.glowPoint(at: CGPoint(x: base.x, y: base.y + self.field * 0.5), color: color, size: 1.4, duration: 0.25)
        }
    }

    /// Lichtsäule aus dem Fuß: ein gestrecktes Glühen, das aufsteigt und vergeht.
    private func pillar(at base: CGPoint, color: SKColor, duration: Double) {
        guard let glow = sprite(.glow, essential: true) else { return }
        tinted(glow, color, additive: true)
        glow.zPosition = 3
        animate(glow, duration: duration, end: .recycle) { [field = self.field] node, t in
            let h = FxStyle.pillarHeight * field * CGFloat(Ease.cubicOut(min(1, t * 2)))
            (node as? SKSpriteNode)?.size = CGSize(width: FxStyle.pillarWidth * field * CGFloat(1 - 0.5 * t), height: max(1, h))
            node.position = CGPoint(x: base.x, y: base.y + h / 2)
            node.alpha = CGFloat(sin(t * Double.pi))
        }
    }

    /// Zwergenbank zahlt: kurzes Nicken und die Summe in Gold. Keine Münzen,
    /// die gehören den Kills; so bleibt `coins` je Kill zählbar.
    func bankPaid(_ tower: TowerNode, gold: Int) {
        stats.payouts += 1
        recoil(tower, amount: 0.05)
        label(BattleTexts.gain(gold), at: CGPoint(x: tower.position.x, y: tower.position.y + field * 0.9), color: FxStyle.gold)
    }

    /// Letzte Auszahlung: Staub und „leer“, danach steht die Bank grau da.
    func bankEmptied(_ tower: TowerNode) {
        stats.empties += 1
        dust(at: tower.position, count: FxStyle.dustPuffs / 2, radius: 0.4, size: 0.4)
        label(BattleTexts.bankEmptyTag, at: CGPoint(x: tower.position.x, y: tower.position.y + field * 1.2),
              color: BattleStyle.bankSpent)
    }

    /// Wachturm: Rückstoß, Pfeil im Bogen, folgt dem Ziel, Funken beim Einschlag.
    func arrow(from tower: TowerNode, at targets: [EnemyNode]) {
        // Mit Schützen (A-5 Teil 3) drückt er ab, und der Pfeil verlässt seine
        // Armbrust; der Stein selbst staucht nicht mehr (G9). Ohne Schützenbilder
        // bleibt der alte Rückstoß.
        if tower.shooters.isEmpty { recoil(tower, amount: 0.08) }
        tower.shooters.forEach(shoot)
        for (index, target) in targets.enumerated() {
            let origin: CGPoint
            if tower.shooters.isEmpty {
                origin = CGPoint(x: tower.position.x, y: tower.position.y + FxStyle.muzzleHeight * field)
            } else {
                let muzzle = tower.shooters[min(index, tower.shooters.count - 1)].muzzle
                origin = CGPoint(x: tower.position.x + muzzle.x, y: tower.position.y + tower.stand.position.y + muzzle.y)
            }
            guard let sprite = sprite(.arrow, essential: true) else { continue }
            stats.arrows += 1
            let length = FxStyle.arrowLength * field
            sprite.size = CGSize(width: length, height: length / FxTextures.aspect(.arrow))
            sprite.zPosition = 2
            let distance = Double(hypot(target.aimPoint.x - origin.x, target.aimPoint.y - origin.y) / max(field, 1))
            let life = min(FxStyle.arrowMaxLife, max(FxStyle.arrowMinLife, distance / FxStyle.arrowSpeed))
            arrivals[target.enemyID] = max(arrivals[target.enemyID] ?? 0, time + life)
            let start = vec(origin)
            let height = FxStyle.arrowArc * distance * Double(field)
            var landed = CGPoint.zero
            animate(sprite, duration: life, end: .recycle, onEnd: { [weak self] in
                self?.sparks(at: landed, count: FxStyle.arrowHitSparks, color: FxStyle.arrowSpark, speed: 2.2, size: 0.32)
            }) { [weak target] node, t in
                let goal = target.map { CGPoint(x: $0.position.x, y: $0.position.y + $0.lift + $0.height * 0.45) } ?? landed
                let (position, angle) = FxMath.arc(from: start, to: Vec(x: Double(goal.x), y: Double(goal.y)),
                                                   height: height, at: t)
                node.position = CGPoint(x: position.x, y: position.y)
                node.zRotation = CGFloat(angle)
                node.alpha = 1
                landed = goal
            }
        }
    }

    /// Blitzturm: Kristall leuchtet, Blitz springt Glied für Glied. Trifft er
    /// ein verlangsamtes Ziel, wird das Glied grün und dicker, und am Ziel
    /// platzt der Sporenfunke (E2, P2-8): die Kernsynergie, ohne Text zu sehen.
    func bolt(from tower: TowerNode, through targets: [EnemyNode]) {
        guard !targets.isEmpty else { return }
        stats.bolts += 1
        flare(tower)
        var points = [vec(CGPoint(x: tower.position.x, y: tower.position.y + FxStyle.crystalHeight * field))]
        points += targets.map { vec(CGPoint(x: $0.position.x, y: $0.position.y + $0.lift + $0.height * 0.45)) }
        for index in 0..<(points.count - 1) {
            let delay = Double(index) * FxStyle.boltLinkDelay
            // Wie der Ton: verlangsamt im Moment des Schusses, nicht erst beim Einschlag.
            let combo = targets[index].isSlowed
            let zigzag = FxMath.boltPoints(from: points[index], to: points[index + 1], segments: FxStyle.boltSegments,
                                           jitter: FxStyle.boltJitter, using: &random)
            let glow = combo ? FxStyle.comboColor : FxStyle.boltGlow
            let glowWidth = combo ? FxStyle.comboGlowWidth : FxStyle.boltGlowWidth
            let coreWidth = combo ? FxStyle.comboCoreWidth : FxStyle.boltCoreWidth
            for (a, b) in zip(zigzag, zigzag.dropFirst()) {
                // Der Schein ist Zier: Unter Last bleibt der helle Kern, und Pfeile und
                // Münzen behalten ihren Platz.
                beam(from: a, to: b, width: glowWidth, color: glow, delay: delay, essential: false)
                beam(from: a, to: b, width: coreWidth, color: FxStyle.boltCore, delay: delay, essential: true)
            }
            let hitPoint = point(points[index + 1])
            after(delay) { [weak self] in
                guard let self else { return }
                if combo {
                    self.stats.combos += 1
                    self.sparks(at: hitPoint, count: FxStyle.comboSparks, color: FxStyle.comboColor, speed: 3.6, size: 0.45)
                    self.ring(at: hitPoint, radius: FxStyle.comboRing, color: FxStyle.comboColor, duration: 0.3,
                              flatten: 1, additive: true)
                    self.sporeBurst(at: hitPoint)
                    self.glowPoint(at: hitPoint, color: FxStyle.comboColor, size: 1.4, duration: 0.24)
                    self.onCombo?(hitPoint)
                } else {
                    self.sparks(at: hitPoint, count: FxStyle.boltSparks, color: FxStyle.boltGlow, speed: 2.4, size: 0.3)
                    self.glowPoint(at: hitPoint, color: FxStyle.boltGlow, size: 0.9, duration: 0.16)
                }
            }
        }
    }

    /// Sporenwölkchen platzen vom Ziel nach außen: Grün der Sporen im Licht des Blitzes.
    private func sporeBurst(at position: CGPoint) {
        let grant = cloud(at: position, radius: FxStyle.comboRing, life: 0.42)
        let count = grant.count(FxStyle.comboPuffs)
        for index in 0..<count {
            guard let puff = sprite(.puff, essential: false) else { return }
            tinted(puff, FxStyle.sporeColor, additive: true)
            puff.zPosition = FxStyle.groundCloudZ
            let angle = Double(index) / Double(count) * 2 * Double.pi + spread(-0.3...0.3)
            let reach = Double(field) * spread(0.45...0.7)
            let side = field * CGFloat(spread(0.28...0.38))
            puff.size = CGSize(width: side, height: side)
            let life = spread(0.3...0.42)
            animate(puff, duration: life, end: .recycle) { node, t in
                let s = Ease.cubicOut(t)
                node.position = CGPoint(x: position.x + CGFloat(cos(angle) * reach * s),
                                        y: position.y + CGFloat(sin(angle) * reach * s))
                node.setScale(CGFloat(0.5 + 0.9 * s))
                node.alpha = CGFloat(0.9 * grant.alpha * (1 - Ease.quadIn(t)))
            }
        }
    }

    /// „Sporenfunke!“ über dem Ziel, in der Farbe des Funkens. Mit `sentence`
    /// darunter die eine Zeile, die die Synergie benennt (K8). Bleibt in `bounds`.
    func sparkCallout(at position: CGPoint, sentence: Bool, bounds: CGSize) {
        stats.callouts += 1
        let node = SKNode()
        node.name = "spark.callout"
        let word = outlinedLabel(BattleTexts.sparkWord, fontSize: field * FxStyle.calloutSize, color: FxStyle.comboColor)
        node.addChild(word)
        if sentence {
            stats.sentences += 1
            let line = outlinedLabel(BattleTexts.sparkSentence, fontSize: field * FxStyle.sentenceSize, color: .white)
            line.position = CGPoint(x: 0, y: -field * FxStyle.calloutSize * 0.95)
            node.addChild(line)
        }
        let frame = node.calculateAccumulatedFrame()
        let margin = field * 0.3
        let rise = field * 0.5
        let x = min(max(position.x, frame.width / 2 + margin), max(frame.width / 2 + margin, bounds.width - frame.width / 2 - margin))
        let top = bounds.height - margin - frame.maxY - rise
        let y = min(position.y + field * 0.9, max(top, -frame.minY + margin))
        let base = CGPoint(x: x, y: y)
        node.position = base
        node.setScale(0.3)
        node.alpha = 0
        node.zPosition = 9
        layer.addChild(node)
        let life = sentence ? FxStyle.sentenceLife : FxStyle.calloutLife
        let still = reduceMotion
        animate(node, duration: life, end: .remove) { node, t in
            let pop = t < 0.12 ? Ease.backOut(t / 0.12) : 1
            node.setScale(CGFloat(0.3 + 0.7 * pop))
            let drift = still ? 0 : rise * CGFloat(Ease.cubicOut(t))
            node.position = CGPoint(x: base.x, y: base.y + drift)
            node.alpha = CGFloat(t > 0.8 ? (1 - t) / 0.2 : min(1, t / 0.06))
        }
    }

    // MARK: Einstieg (P2-8)

    static let guideName = "guide.hand"

    /// Hand tippt auf die Zelle, ein Kreis breitet sich vom Finger aus. Läuft in
    /// Schleife auf der Effekt-Uhr, steht also in der Pause still.
    func guideTap(at position: CGPoint) {
        clearGuide()
        stats.guides += 1
        let node = SKNode()
        node.name = Self.guideName
        node.position = position
        node.zPosition = 7
        let ripple = SKSpriteNode(texture: FxTextures.texture(.ring))
        ripple.name = "ripple"
        ripple.color = FxStyle.guideColor
        ripple.colorBlendFactor = 1
        ripple.alpha = 0
        node.addChild(ripple)
        let hand = SKSpriteNode(texture: FxTextures.texture(.hand))
        hand.name = "hand"
        let side = field * FxStyle.handSize
        hand.size = CGSize(width: side, height: side / FxTextures.aspect(.hand))
        // Die Fingerspitze liegt oben links im Bild und soll die Zellmitte treffen.
        hand.anchorPoint = CGPoint(x: 0.28, y: 0.92)
        node.addChild(hand)
        node.alpha = 0
        layer.addChild(node)
        animate(node, key: "guide.in", duration: 0.25) { node, t in node.alpha = CGFloat(Ease.quadOut(t)) }
        loopGuide(node, hand: hand, ripple: ripple)
    }

    /// Nimmt die Hand weg, mit kurzem Ausblenden.
    func clearGuide() {
        guard let node = layer.childNode(withName: Self.guideName) else { return }
        node.name = nil
        tweens.removeAll { $0.node === node || $0.node.parent === node }
        let start = node.alpha
        animate(node, duration: 0.18, end: .remove) { node, t in node.alpha = start * CGFloat(1 - t) }
    }

    /// Ob die Hand gerade steht (für Tests).
    var showsGuide: Bool { layer.childNode(withName: Self.guideName) != nil }

    private func loopGuide(_ node: SKNode, hand: SKSpriteNode, ripple: SKSpriteNode) {
        let lift = field * FxStyle.handLift
        let diameter = field * FxStyle.guideRipple
        let still = reduceMotion
        animate(hand, key: "guide.loop", duration: FxStyle.guidePeriod, onEnd: { [weak self, weak node, weak hand, weak ripple] in
            guard let self, let node, let hand, let ripple, node.name == Self.guideName else { return }
            self.loopGuide(node, hand: hand, ripple: ripple)
        }) { hand, t in
            // Anheben, schräg herunter tippen, kurz drücken, wieder hoch.
            let down: Double
            switch t {
            case ..<0.3: down = Ease.quadIn(t / 0.3)
            case ..<0.5: down = 1
            default: down = 1 - Ease.quadOut((t - 0.5) / 0.5)
            }
            let press = t >= 0.3 && t < 0.5 ? 0.9 : 1.0
            let offset = still ? 0.35 : CGFloat(1 - down)
            hand.position = CGPoint(x: lift * 0.6 * offset, y: lift * offset)
            hand.setScale(CGFloat(still ? 1 : press))
            let wave = t < 0.3 ? 0 : (t - 0.3) / 0.7
            ripple.size = CGSize(width: diameter * CGFloat(0.3 + 0.7 * Ease.cubicOut(wave)),
                                 height: diameter * CGFloat(0.3 + 0.7 * Ease.cubicOut(wave)))
            ripple.alpha = t < 0.3 ? 0 : CGFloat(0.9 * (1 - Ease.quadIn(wave)))
        }
    }

    /// Sporenturm: Hut staucht und federt, Ring bis zur Reichweite, Wölkchen.
    func spores(from tower: TowerNode, range: Double) {
        stats.spores += 1
        liftCap(tower)
        let center = CGPoint(x: tower.position.x, y: tower.position.y + field * 0.15)
        ring(at: center, radius: range, color: FxStyle.sporeColor, duration: FxStyle.sporeLife, flatten: 1)
        let top = CGPoint(x: tower.position.x, y: tower.position.y + field * 0.75)
        // Am Turmhaufen höchstens zwei volle Wolken übereinander (D-181), und
        // alle unter den Gegnern (D-182): Wer in der Wolke läuft, bleibt zu sehen.
        let grant = cloud(at: center, radius: range, life: FxStyle.sporeLife)
        let count = grant.count(FxStyle.sporePuffs)
        for index in 0..<count {
            guard let puff = sprite(.puff, essential: false) else { break }
            tinted(puff, FxStyle.sporeColor)
            puff.zPosition = FxStyle.groundCloudZ
            let angle = Double(index) / Double(count) * 2 * Double.pi + spread(-0.25...0.25)
            let reach = range * spread(0.55...0.9) * Double(field)
            let rise = spread(0.1...0.4) * Double(field)
            let life = FxStyle.sporeLife * spread(0.9...1.3)
            let size = field * CGFloat(spread(0.35...0.55))
            animate(puff, duration: life, end: .recycle) { [field = self.field] node, t in
                let s = Ease.cubicOut(t)
                node.position = CGPoint(x: top.x + CGFloat(cos(angle) * reach * s),
                                        y: top.y + CGFloat(sin(angle) * reach * s * 0.55 + rise * s) - field * 0.3 * CGFloat(s))
                node.setScale(CGFloat(0.5 + 0.8 * s))
                (node as? SKSpriteNode)?.size = CGSize(width: size, height: size)
                node.alpha = CGFloat(0.75 * grant.alpha * (1 - Ease.quadIn(t)))
            }
        }
    }

    // MARK: Oberfläche im Spielfeld

    // MARK: Festungsfähigkeit

    /// Vorwarnung bis zum Einschlag: Ein Schatten wächst, ein Ring pulsiert
    /// und zieht sich zusammen. Beim Steinregen fallen Felsen so, dass sie
    /// genau zum Einschlag landen; beim Mondmal sammelt sich Licht.
    func strikeWarning(at center: CGPoint, radius: Double, seconds: Double, moon: Bool) {
        stats.casts += 1
        let life = max(seconds, 0.05)
        let diameter = CGFloat(radius * 2) * field
        if let shadow = sprite(.glow, essential: true) {
            tinted(shadow, moon ? FxStyle.moon : .black, additive: moon)
            shadow.position = center
            shadow.zPosition = -2
            animate(shadow, duration: life, end: .recycle) { node, t in
                let s = CGFloat(0.3 + 0.9 * Ease.quadIn(t))
                (node as? SKSpriteNode)?.size = CGSize(width: diameter * s, height: diameter * s * 0.55)
                node.alpha = FxStyle.strikeShadowAlpha * CGFloat(0.4 + 0.6 * t)
            }
        }
        if let ring = sprite(.ring, essential: true) {
            tinted(ring, moon ? FxStyle.moon : FxStyle.strikeRing, additive: true)
            ring.position = center
            ring.zPosition = -1
            animate(ring, duration: life, end: .recycle) { node, t in
                let s = CGFloat(1.35 - 0.35 * Ease.cubicOut(t))
                (node as? SKSpriteNode)?.size = CGSize(width: diameter * s, height: diameter * s * 0.55)
                node.alpha = CGFloat(0.35 + 0.35 * (0.5 + 0.5 * sin(t * 6 * Double.pi)))
            }
        }
        guard !moon else { return }
        for index in 0..<FxStyle.strikeStones {
            guard let stone = sprite(.stone, essential: false) else { return }
            tinted(stone, FxStyle.stone)
            let side = field * FxStyle.stoneSize * CGFloat(spread(0.7...1.2))
            stone.size = CGSize(width: side, height: side)
            stone.zPosition = 6
            // Die ersten Steine früher, damit es prasselt statt aufschlägt.
            let land = life - Double(FxStyle.strikeStones - 1 - index) * 0.035
            let start = max(0, land - FxStyle.stoneFall)
            let angle = spread(0...(2 * Double.pi))
            let reach = radius * Double(field) * spread(0...0.75)
            let goal = CGPoint(x: center.x + CGFloat(cos(angle) * reach), y: center.y + CGFloat(sin(angle) * reach * 0.55))
            let height = Double(field) * spread(5...7)
            let drift = Double(field) * spread(-0.8...0.8)
            let spin = spread(-8...8)
            animate(stone, delay: start, duration: land - start, end: .recycle) { node, t in
                let s = Ease.quadIn(t)
                node.position = CGPoint(x: goal.x + CGFloat(drift * (1 - s)), y: goal.y + CGFloat(height * (1 - s)))
                node.zRotation = CGFloat(spin * t)
                node.alpha = CGFloat(min(1, t * 4))
            }
        }
    }

    /// Einschlag: Lichtblitz, Druckwelle, Staub, fliegende Splitter, Wackeln.
    /// Das Mondmal leuchtet auf und sprüht kühle Funken.
    func strikeImpact(at center: CGPoint, radius: Double, moon: Bool) {
        stats.impacts += 1
        glowPoint(at: center, color: moon ? FxStyle.moon : .white, size: CGFloat(radius * 2.2), duration: 0.22)
        ring(at: center, radius: radius * 1.15, color: moon ? FxStyle.moon : FxStyle.dust, duration: 0.45,
             flatten: 0.55, additive: moon)
        if moon {
            sparks(at: center, count: FxStyle.moonSparks, color: FxStyle.moon, speed: 2.6, size: 0.3)
            return
        }
        dust(at: center, count: FxStyle.impactDust, radius: radius, size: 0.75)
        for _ in 0..<FxStyle.impactShards {
            guard let shard = sprite(.stone, essential: false) else { break }
            tinted(shard, FxStyle.stone)
            let side = field * CGFloat(spread(0.12...0.22))
            shard.size = CGSize(width: side, height: side)
            shard.zPosition = 3
            let angle = spread(0.2...(Double.pi - 0.2))
            let velocity = Vec(x: cos(angle), y: sin(angle)) * (spread(2.0...3.6) * Double(field))
            let spin = spread(-12...12)
            let life = spread(0.4...0.6)
            let start = vec(center)
            let gravity = 10 * Double(field)
            animate(shard, duration: life, end: .recycle) { node, t in
                node.position = CGPoint(x: 0, y: 0) + FxMath.ballistic(start: start, velocity: velocity, gravity: gravity, at: t * life)
                node.zRotation = CGFloat(spin * t)
                node.alpha = CGFloat(t > 0.7 ? (1 - t) / 0.3 : 1)
            }
        }
        shake(FxStyle.shakeImpact)
    }

    /// Lawine (R2-D, D-415): Das Schneebrett rutscht von oben auf den Weg, Staub
    /// stiebt, das Bild ruckt. Es bleibt liegen; nach neuem Aufbau oder Laden steht
    /// es ohne Auftritt da (`animated: false`).
    func avalanche(texture: SKTexture?, at position: CGPoint, side: CGFloat, animated: Bool) {
        layer.childNode(withName: Self.avalancheName)?.removeFromParent()
        let slab = texture.map { SKSpriteNode(texture: $0) } ?? SKSpriteNode(color: FxStyle.avalancheFallback, size: .zero)
        slab.name = Self.avalancheName
        slab.size = CGSize(width: side, height: side * FxStyle.avalancheAspect)
        slab.position = position
        slab.zPosition = FxStyle.avalancheZ
        layer.addChild(slab)
        guard animated else { return }
        stats.avalanches += 1
        let drop = side * FxStyle.avalancheDrop
        slab.position = CGPoint(x: position.x, y: position.y + drop)
        slab.alpha = 0
        animate(slab, key: "avalanche", duration: FxStyle.avalancheSlide) { node, t in
            let s = Ease.cubicOut(t)
            node.position = CGPoint(x: position.x, y: position.y + drop * (1 - CGFloat(s)))
            node.alpha = CGFloat(min(1, t * 3))
        }
        after(FxStyle.avalancheSlide * 0.6) { [weak self] in
            self?.dust(at: position, count: FxStyle.avalancheDust, radius: 1.4, size: 0.9)
            self?.shake(FxStyle.shakeAvalanche)
        }
    }

    static let avalancheName = "avalanche"

    /// Ein Stück im Effektlayer, für Tests (Schneebrett, Mauer).
    func layerChild(named name: String) -> SKNode? { layer.childNode(withName: name) }

    /// Bollwerk: Die Mauer schießt federnd aus dem Boden, mit Staub und einem
    /// Ruck im Bild. Sie bleibt, bis `lowerWall` sie versenkt.
    func raiseWall(named name: String, at position: CGPoint, angle: CGFloat) {
        lowerWall(named: name)
        stats.walls += 1
        let wall = SKSpriteNode(texture: FxTextures.texture(.wall))
        wall.name = name
        wall.size = CGSize(width: BattleStyle.wallThickness * field, height: BattleStyle.wallLength * field)
        wall.position = position
        wall.zRotation = angle
        wall.setScale(0.2)
        layer.addChild(wall)
        animate(wall, key: "wall", duration: FxStyle.wallRise) { node, t in
            node.setScale(CGFloat(0.2 + 0.8 * Ease.backOut(t)))
        }
        ring(at: position, radius: 0.8, color: FxStyle.dust, duration: 0.35, flatten: 0.45)
        dust(at: position, count: FxStyle.dustPuffs, radius: 0.55, size: 0.5)
        shake(FxStyle.shakeWall)
    }

    /// Ende des Bollwerks: Die Mauer verliert sofort ihren Namen (für die
    /// Szene ist sie weg) und versinkt in Staub.
    func lowerWall(named name: String) {
        guard let wall = layer.childNode(withName: name) else { return }
        wall.name = nil
        animate(wall, key: "wall", duration: FxStyle.wallFall, end: .remove) { node, t in
            node.setScale(CGFloat(1 - 0.6 * Ease.quadIn(t)))
            node.alpha = CGFloat(1 - Ease.quadIn(t))
        }
        dust(at: wall.position, count: FxStyle.dustPuffs / 2, radius: 0.4, size: 0.45)
    }

    func rejected(at position: CGPoint, text: String) {
        if let tile = sprite(nil, essential: true) {
            tile.color = FxStyle.reject
            tile.size = CGSize(width: field * 0.92, height: field * 0.92)
            tile.position = position
            animate(tile, duration: FxStyle.rejectLife * 1.4, end: .recycle) { node, t in
                node.alpha = CGFloat(0.55 * abs(sin(t * 3 * Double.pi)) * (1 - t))
            }
        }
        label(text, at: CGPoint(x: position.x, y: position.y + field * 0.6), color: FxStyle.reject, wiggle: true)
    }

    /// Kurzer Hinweis am Turm, ohne Warnfarbe (Zielwahl, P2-6).
    func hint(at position: CGPoint, text: String) {
        label(text, at: position, color: .white)
    }

    /// Wellenbanner: springt mit Überschwingen ein, bleibt, steigt und verblasst.
    func banner(_ text: String, size: CGSize) {
        layer.childNode(withName: "banner")?.removeFromParent()
        let node = outlinedLabel(text, fontSize: field * 0.9, color: .white)
        node.name = "banner"
        let base = CGPoint(x: size.width / 2, y: size.height * 0.72)
        node.position = base
        node.setScale(0.4)
        node.alpha = 0
        node.zPosition = 10
        layer.addChild(node)
        let total = FxStyle.bannerIn + FxStyle.bannerHold + FxStyle.bannerOut
        let inShare = FxStyle.bannerIn / total, outStart = 1 - FxStyle.bannerOut / total
        animate(node, duration: total, end: .remove) { [field = self.field] node, t in
            if t < inShare {
                let s = t / inShare
                node.setScale(CGFloat(0.4 + 0.6 * Ease.backOut(s)))
                node.alpha = CGFloat(min(1, s * 2))
            } else if t < outStart {
                node.setScale(1)
                node.alpha = 1
            } else {
                let s = (t - outStart) / (1 - outStart)
                node.position = CGPoint(x: base.x, y: base.y + field * 0.5 * CGFloat(Ease.quadIn(s)))
                node.alpha = CGFloat(1 - s)
            }
        }
    }

    func clearBanner() { layer.childNode(withName: "banner")?.removeFromParent() }

    /// Sieg: Konfetti von oben über die ganze Breite.
    func victory(size: CGSize) {
        for index in 0..<FxStyle.confetti {
            guard let piece = sprite(.confetti, essential: false) else { break }
            tinted(piece, FxStyle.confettiColors[index % FxStyle.confettiColors.count])
            piece.size = CGSize(width: field * 0.22, height: field * 0.15)
            piece.zPosition = 9
            let x = spread(0...1) * Double(size.width)
            let fall = Double(size.height) * spread(0.6...1.0)
            let sway = spread(0.2...0.5) * Double(field)
            let spin = spread(4...9)
            let phase = spread(0...(2 * Double.pi))
            let life = FxStyle.confettiLife * spread(0.8...1.2)
            let top = Double(size.height) + Double(field)
            animate(piece, delay: spread(0...0.35), duration: life, end: .recycle) { node, t in
                node.position = CGPoint(x: x + sin(t * 9 + phase) * sway, y: top - fall * t)
                node.zRotation = CGFloat(t * spin + phase)
                node.xScale = CGFloat(abs(cos(t * spin * 1.7 + phase)))
                node.alpha = CGFloat(t > 0.8 ? (1 - t) * 5 : 1)
            }
        }
    }

    // MARK: Bausteine

    private func recoil(_ tower: TowerNode, amount: Double) {
        animate(tower.pulse, key: "pulse", duration: FxStyle.recoilLife) { node, t in
            let s = sin(Double.pi * min(1, t * 1.6)) * (1 - t)
            node.yScale = CGFloat(1 - amount * s)
            node.xScale = CGFloat(1 + amount * 0.6 * s)
        }
    }

    /// Schütze drückt ab (D-185): die Schussfolge in seiner Richtung, dann
    /// zurück in den Anschlag. Bei „weniger Bewegung“ bleibt er im Anschlag.
    private func shoot(_ shooter: ShooterNode) {
        guard !reduceMotion else { return }
        let frames = shooter.shotLength
        guard frames > 0 else { return }
        stats.shots += 1
        animate(shooter, key: "shot", duration: FxStyle.guardShotFrame * Double(frames)) { node, t in
            // Bild 01 bis zum Ende, danach wieder der Anschlag (00).
            (node as? ShooterNode)?.shotFrame = t >= 1 ? nil : 1 + min(frames - 1, Int(t * Double(frames)))
        }
    }

    /// Hut des Sporenturms hebt sich beim Ausstoß und setzt federnd auf (D-188).
    /// Wie der Schütze: bei „weniger Bewegung“ nicht.
    private func liftCap(_ tower: TowerNode) {
        guard !reduceMotion else { return }
        animate(tower, key: "cap", duration: FxStyle.capLife) { [field] node, t in
            let rise = t < 0.2 ? Ease.quadOut(t / 0.2) : 1 - Ease.elasticOut((t - 0.2) / 0.8)
            (node as? TowerNode)?.capLift = t >= 1 ? 0 : CGFloat(rise) * FxStyle.capLift * field
        }
    }

    /// Ein Funke zieht in den Kristall, solange er lädt (D-187). Zier, nicht
    /// wesentlich: Unter Last fällt er zuerst weg. Höchstens einer je
    /// `chargeMoteInterval` und Turm.
    func chargeMote(_ tower: TowerNode) {
        guard !reduceMotion, time - tower.lastMote >= FxStyle.chargeMoteInterval else { return }
        tower.lastMote = time
        guard let mote = sprite(.spark, essential: false) else { return }
        stats.motes += 1
        tinted(mote, FxStyle.crystalGlow, additive: true)
        let length = 0.22 * field
        mote.size = CGSize(width: length, height: length / FxTextures.aspect(.spark))
        mote.zPosition = 2
        let core = CGPoint(x: tower.position.x, y: tower.position.y + FxStyle.crystalHeight * field)
        let angle = spread(0...(2 * Double.pi))
        let reach = Double(FxStyle.chargeMoteReach * field)
        let start = CGPoint(x: core.x + CGFloat(cos(angle) * reach), y: core.y + CGFloat(sin(angle) * reach))
        mote.zRotation = CGFloat(angle)
        animate(mote, duration: FxStyle.chargeMoteLife, end: .recycle) { node, t in
            let e = CGFloat(Ease.quadOut(t))
            node.position = CGPoint(x: start.x + (core.x - start.x) * e, y: start.y + (core.y - start.y) * e)
            node.alpha = CGFloat(sin(Double.pi * t))
        }
    }

    private func flare(_ tower: TowerNode) {
        animate(tower, key: "flare", duration: FxStyle.boltLife * 1.5) { node, t in
            (node as? TowerNode)?.flare = CGFloat(1 - Ease.quadOut(t))
        }
    }

    /// Ein gerades Stück Strahl von `a` nach `b` (Glühen oder Kern des Blitzes).
    private func beam(from a: Vec, to b: Vec, width: CGFloat, color: SKColor, delay: Double, essential: Bool) {
        guard let segment = sprite(.bolt, essential: essential) else { return }
        tinted(segment, color, additive: true)
        segment.anchorPoint = CGPoint(x: 0, y: 0.5)
        segment.position = point(a)
        segment.zRotation = CGFloat((b - a).angle)
        segment.size = CGSize(width: CGFloat((b - a).length) + width * field * 0.3, height: width * field)
        segment.zPosition = 3
        animate(segment, delay: delay, duration: FxStyle.boltLife, end: .recycle) { node, t in
            // Flackern statt gleichmäßig auszublenden: Blitze zucken.
            let flicker = 0.75 + 0.25 * sin(t * 50)
            node.alpha = CGFloat(pow(1 - t, 1.4) * flicker)
        }
    }

    private func glowPoint(at position: CGPoint, color: SKColor, size: CGFloat, duration: Double) {
        guard let glow = sprite(.glow, essential: false) else { return }
        tinted(glow, color, additive: true)
        glow.position = position
        glow.size = CGSize(width: field * size, height: field * size)
        animate(glow, duration: duration, end: .recycle) { node, t in
            node.setScale(CGFloat(0.6 + 0.6 * Ease.quadOut(t)))
            node.alpha = CGFloat(1 - t)
        }
    }

    /// Funken in alle Richtungen, in Flugrichtung gestreckt, mit Schwerkraft.
    private func sparks(at position: CGPoint, count: Int, color: SKColor, speed: Double, size: CGFloat) {
        for _ in 0..<count {
            guard let spark = sprite(.spark, essential: false) else { return }
            tinted(spark, color, additive: true)
            let length = field * size * CGFloat(spread(0.7...1.2))
            spark.size = CGSize(width: length, height: length / FxTextures.aspect(.spark))
            spark.zPosition = 4
            let angle = spread(0...(2 * Double.pi))
            let velocity = Vec(x: cos(angle), y: sin(angle) + 0.4) * (speed * spread(0.6...1.2) * Double(field))
            let life = spread(0.16...0.28)
            let start = vec(position)
            let gravity = 7 * Double(field)
            animate(spark, duration: life, end: .recycle) { node, t in
                let time = t * life
                node.position = CGPoint(x: 0, y: 0) + FxMath.ballistic(start: start, velocity: velocity, gravity: gravity, at: time)
                let moving = velocity + Vec(x: 0, y: -gravity * time)
                node.zRotation = CGFloat(moving.angle)
                node.xScale = CGFloat(1 - 0.6 * t)
                node.alpha = CGFloat(1 - Ease.quadIn(t))
            }
        }
    }

    /// Flacher Ring am Boden (Staub, Druckwelle) oder runder Ring (Sporen).
    private func ring(at position: CGPoint, radius: Double, color: SKColor, duration: Double,
                      flatten: CGFloat, additive: Bool = false) {
        guard let ring = sprite(.ring, essential: true) else { return }
        tinted(ring, color, additive: additive)
        ring.position = position
        ring.zPosition = -1
        let diameter = CGFloat(radius * 2) * field
        animate(ring, duration: duration, end: .recycle) { node, t in
            let s = CGFloat(0.25 + 0.75 * Ease.cubicOut(t))
            (node as? SKSpriteNode)?.size = CGSize(width: diameter * s, height: diameter * s * flatten)
            node.alpha = CGFloat(0.85 * (1 - Ease.quadIn(t)))
        }
    }

    /// Staubwolken am Boden, die zur Seite treiben und aufsteigen.
    private func dust(at position: CGPoint, count: Int, radius: Double, size: Double) {
        for index in 0..<count {
            guard let puff = sprite(.puff, essential: false) else { return }
            tinted(puff, FxStyle.dust)
            puff.zPosition = FxStyle.groundCloudZ
            let angle = Double(index) / Double(max(count, 1)) * 2 * Double.pi + spread(-0.3...0.3)
            let reach = radius * Double(field) * spread(0.7...1.1)
            let side = field * CGFloat(size * spread(0.8...1.2))
            puff.size = CGSize(width: side, height: side)
            let life = spread(0.35...0.55)
            animate(puff, duration: life, end: .recycle) { [field = self.field] node, t in
                let s = Ease.cubicOut(t)
                node.position = CGPoint(x: position.x + CGFloat(cos(angle) * reach * s),
                                        y: position.y + CGFloat(sin(angle) * reach * s * 0.35) + field * 0.25 * CGFloat(s))
                node.setScale(CGFloat(0.6 + 0.7 * s))
                node.alpha = CGFloat(0.8 * (1 - Ease.quadIn(t)))
            }
        }
    }

    /// Zerplatzen: Rauch steigt auf, Splitter in der Farbe des Gegners fliegen.
    private func burst(at position: CGPoint, color: SKColor, scale: CGFloat = 1) {
        glowPoint(at: position, color: .white, size: 1.1 * scale, duration: 0.14)
        let grant = cloud(at: position, radius: FxStyle.smokeRadius, life: 0.6)
        for _ in 0..<grant.count(FxStyle.deathSmoke) {
            guard let smoke = sprite(.puff, essential: false) else { break }
            tinted(smoke, SKColor(white: 0.92, alpha: 1))
            smoke.zPosition = FxStyle.groundCloudZ
            let side = field * CGFloat(spread(0.35...0.6)) * scale
            smoke.size = CGSize(width: side, height: side)
            let drift = Vec(x: spread(-0.5...0.5), y: spread(0.3...0.8)) * Double(field * scale)
            let life = spread(0.4...0.6)
            animate(smoke, duration: life, end: .recycle) { node, t in
                let s = Ease.cubicOut(t)
                node.position = CGPoint(x: position.x + CGFloat(drift.x * s), y: position.y + CGFloat(drift.y * s))
                node.setScale(CGFloat(0.6 + 0.9 * s))
                node.alpha = CGFloat(0.85 * grant.alpha * (1 - Ease.quadIn(t)))
            }
        }
        for _ in 0..<FxStyle.deathChunks {
            guard let chunk = sprite(.confetti, essential: false) else { break }
            tinted(chunk, color)
            chunk.size = CGSize(width: field * 0.16 * scale, height: field * 0.12 * scale)
            chunk.zPosition = 1
            let angle = spread(0.15...(Double.pi - 0.15))
            let velocity = Vec(x: cos(angle), y: sin(angle)) * (spread(1.6...3.0) * Double(field))
            let spin = spread(-14...14)
            let life = spread(0.45...0.65)
            let start = vec(position)
            let gravity = 9 * Double(field)
            animate(chunk, duration: life, end: .recycle) { node, t in
                node.position = CGPoint(x: 0, y: 0) + FxMath.ballistic(start: start, velocity: velocity, gravity: gravity, at: t * life)
                node.zRotation = CGFloat(spin * t)
                node.alpha = CGFloat(t > 0.7 ? (1 - t) / 0.3 : 1)
            }
        }
    }

    // MARK: Effektbudget (A-5 Teil 2)

    /// Meldet eine große Wolke beim Budget an (D-181); Ort in Szenenpunkten,
    /// Radius in Feldern.
    private func cloud(at position: CGPoint, radius: Double, life: Double) -> FxAreaBudget.Grant {
        let unit = Double(max(field, 1))
        let grant = budget.claim(x: Double(position.x) / unit, y: Double(position.y) / unit,
                                 radius: radius, now: time, life: life)
        if grant != .full { stats.damped += 1 }
        return grant
    }

    /// Beute als Zahl und Münzen. Steigt in der Nähe noch eine Zahl, die eben
    /// erst kam, zählt diese den Lohn dazu und springt neu auf (D-183): eine
    /// lesbare Zahl statt eines Haufens, und nur eine Münze mehr statt drei.
    private func gold(_ reward: Int, at center: CGPoint) {
        let position = CGPoint(x: center.x, y: center.y + field * 0.4)
        goldTags.removeAll { $0.node.parent == nil }
        let reach = FxStyle.goldMergeRadius * field
        if let index = goldTags.firstIndex(where: {
            time - $0.born <= FxStyle.goldMergeWindow
                && hypot($0.position.x - position.x, $0.position.y - position.y) <= reach
        }) {
            goldTags[index].total += reward
            stats.merged += 1
            let tag = goldTags[index]
            setText(of: tag.node, to: "+\(tag.total)")
            coins(at: center, count: 1)
            rise(tag.node, from: tag.position, pop: 0.75)
            return
        }
        coins(at: center, count: FxStyle.coinsPerKill)
        let node = label("+\(reward)", at: position, color: FxStyle.gold)
        goldTags.append(GoldTag(node: node, position: position, total: reward, born: time))
    }

    /// Text einer Zahl mit Kontur neu setzen (zeichnet das Bild neu).
    private func setText(of node: SKNode, to text: String) {
        (node as? OutlinedText)?.setText(text)
    }

    /// Gegner, deren Körpermitte unter einer großen Wolke liegt, die über ihnen
    /// gezeichnet wird (D-184). Für Tests und den Kontaktabzug.
    func occludedEnemies(_ enemies: [EnemyNode]) -> Int {
        // Nur Wolken (Sporen, Rauch, Staub): Ringe sind hohl, Funken und Blitze kurz und schmal.
        let puff = FxTextures.texture(.puff)
        let clouds = layer.children.compactMap { $0 as? SKSpriteNode }.filter { cloud in
            cloud.texture === puff && cloud.zPosition > FxStyle.enemyLayerGap && cloud.alpha >= FxStyle.occluderAlpha
                && min(cloud.frame.width, cloud.frame.height) >= FxStyle.occluderSide * field
        }
        guard !clouds.isEmpty else { return 0 }
        return enemies.filter { enemy in
            let body = CGPoint(x: enemy.position.x, y: enemy.position.y + enemy.lift + enemy.height * 0.45)
            return clouds.contains { $0.frame.insetBy(dx: $0.frame.width * 0.15, dy: $0.frame.height * 0.15).contains(body) }
        }.count
    }

    /// Münzen springen heraus, drehen sich und fallen.
    private func coins(at position: CGPoint, count: Int) {
        for index in 0..<count {
            guard let coin = sprite(.coin, essential: true) else { return }
            stats.coins += 1
            let side = FxStyle.coinSize * field
            coin.size = CGSize(width: side, height: side)
            coin.zPosition = 5
            let side0 = Double(index) - Double(count - 1) / 2
            let velocity = Vec(x: side0 * 0.9 + spread(-0.3...0.3), y: spread(2.6...3.4)) * Double(field)
            let spin = spread(10...16)
            let life = FxStyle.coinLife * spread(0.9...1.1)
            let start = vec(position)
            let gravity = 10 * Double(field)
            animate(coin, delay: Double(index) * 0.03, duration: life, end: .recycle) { node, t in
                node.position = CGPoint(x: 0, y: 0) + FxMath.ballistic(start: start, velocity: velocity, gravity: gravity, at: t * life)
                // Drehen um die Hochachse: Breite schwingt, nie ganz auf null.
                node.xScale = CGFloat(max(0.15, abs(cos(t * spin))))
                node.alpha = CGFloat(t > 0.7 ? (1 - t) / 0.3 : 1)
            }
        }
    }

    /// Zahl oder Hinweis, springt auf und steigt.
    @discardableResult
    private func label(_ text: String, at position: CGPoint, color: SKColor, wiggle: Bool = false) -> SKNode {
        let node = outlinedLabel(text, fontSize: field * 0.42, color: color)
        node.position = position
        node.setScale(0.3)
        node.alpha = 0
        node.zPosition = 8
        layer.addChild(node)
        rise(node, from: position, wiggle: wiggle)
        return node
    }

    /// Aufspringen und Steigen einer Zahl; erneut gerufen beginnt der Weg von vorn
    /// (derselbe Schlüssel ersetzt die laufende Bewegung), ab `pop` statt klein.
    private func rise(_ node: SKNode, from position: CGPoint, wiggle: Bool = false, pop start: Double = 0.3) {
        animate(node, key: "rise", duration: FxStyle.floatLife, end: .remove) { [field = self.field] node, t in
            let pop = t < 0.25 ? Ease.backOut(t / 0.25) : 1
            node.setScale(CGFloat(start + (1 - start) * pop))
            let shiver = wiggle ? CGFloat(sin(t * 50) * (1 - t)) * field * 0.08 : 0
            node.position = CGPoint(x: position.x + shiver, y: position.y + field * 0.6 * CGFloat(Ease.cubicOut(t)))
            node.alpha = CGFloat(t > 0.65 ? (1 - t) / 0.35 : 1)
        }
    }

    /// Schrift mit dunkler Kontur, wie die gemalten Figuren: lesbar auf jedem Boden.
    /// Ein Bild statt gestapelter Kopien, damit Ausblenden die Kontur nicht durchscheinen lässt (D-211).
    private func outlinedLabel(_ text: String, fontSize: CGFloat, color: SKColor) -> OutlinedText {
        OutlinedText(text: text, fontSize: fontSize, color: color)
    }
}

private extension CGPoint {
    static func + (point: CGPoint, vec: Vec) -> CGPoint {
        CGPoint(x: point.x + CGFloat(vec.x), y: point.y + CGFloat(vec.y))
    }
}
