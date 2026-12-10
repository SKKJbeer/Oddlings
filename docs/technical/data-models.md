# Datenmodelle

Status: **gilt**, Stand 0.12.0. Wer ein Feld in Konfiguration, Zustand oder Spielstand
ändert, zieht dieses Dokument im selben PR nach (D-067). Namen im Code englisch,
Begriffe im Spiel deutsch.

| Spiel | Code |
|---|---|
| Wachturm / Blitzturm / Sporenturm / Zwergenbank | `watch` / `lightning` / `spore` / `bank` |
| Plünderer / Flitzer / Panzerbestie / Schattenflieger | `raider` / `runner` / `brute` / `shadowFlyer` |
| Festung | `fortress` |
| Feld | `cell` (Raster), Strecken in `Double` Feldern |

## Konfiguration (unveränderlich, aus JSON)

```swift
struct BalanceConfig: Codable {
    var simulation: SimulationConfig        // ticksPerSecond
    var mission: MissionConfig               // fortressLives, startGold, firstWaveDelay, timeBetweenWaves, sellRefundRate,
                                             // earlyCallBonus: Double? (Gold je eingesparter Sekunde, P2-5)
    var map: MapConfig                       // width, height, path [[x,y]], minDistanceFromPath,
                                             // zones: [BuildZone]? (Bauinseln, A-4, D-141)
                                             // fords: [CellRect]? (Furten auf dem Weg, A-6, D-231)
                                             // paths: [[[x,y]]]? (weitere Wege 1, 2 …, A-9, D-244)
                                             // airPaths: [[[x,y]]]? (Fluglinien hinter den Wegen, R2-A, D-360)
                                             // snowdrifts: [CellRect]? (Schneewehen auf dem Weg, R2-B Teil 3, D-383)
                                             // avalanche: AvalancheConfig? { path, detour, wave, rect } (Lawine, R2-D, D-410)
                                             // tunnels: [TunnelConfig]? { path, from, to } (Stollen, R2-D Teil 2, D-420)
    var towers: [TowerKind: TowerConfig]     // nur Kampftürme (TowerKind.combat)
    var bank: BankConfig?                    // Zwergenbank, nur wo die Mission sie anbietet (P2-5, D-083)
    var upgrades: [TowerKind: UpgradeConfig]? // Stufe 2 je Kampfturm, ab Mission 3 (P2-6, D-084)
    var enemies: [EnemyKind: EnemyConfig]
    var waves: [WaveConfig]
    var terrain: TerrainConfig?              // Werte für Anhöhe, Furt, Schneewehe, Klippe (A-6, D-230 bis D-232; D-383, D-384)
}

// Gelände (A-6): Eine Insel mit kind `height` ist eine Anhöhe, ein Turm dort hat
// Reichweite × terrain.height.rangeFactor (≥ 1, Insel höchstens maxCells Zellen).
// Eine Furt (map.fords) liegt auf dem Weg: Tempo × terrain.ford.speedFactor (0 < f ≤ 1),
// Sprungradius des Blitzes × chainRadiusFactor (≥ 1), wenn der springende Gegner in
// der Furt steht. ConfigValidation: Gelände ohne Werte (terrainMissing), Werte ohne
// Gelände (terrainUnused), zu große Anhöhe, Furt abseits des Wegs. Wirkung an genau
// einer Stelle: Simulation.stats(of: tower) und stats(of:level:at:) für die Vorschau.
// Schneewehe (R2-B Teil 3, D-383): map.snowdrifts liegt auf einem Bodenweg, Bodengegner
// laufen dort × terrain.snowdrift.speedFactor, Flieger nie; kein Kettenbonus.
// Klippe (D-384): Insel mit kind `cliff`, höchstens terrain.cliff.maxCells Zellen; Reichweite
// am Boden × rangeFactor, gegen Flieger Grundreichweite × airRangeFactor (≥ rangeFactor),
// gerechnet in Simulation.airRange(of:). Prüfung: Wehe ohne Weg, zu große Klippe,
// Luftreichweite unter der Bodenreichweite.
// Lawine (R2-D, D-410 bis D-413): map.avalanche sperrt zu Beginn von Welle `wave` (1-basiert) den
// Bodenweg `path`; Gabel = Länge des gemeinsamen Anfangs von path und detour
// (MissionMap.avalancheFork). Bodengegner auf path mit distance ≤ Gabel und alle wartenden
// Gruppen dieses Wegs wechseln auf detour; Ereignis avalancheFell(rerouted:) direkt nach
// waveStarted. Prüfung: Weg und Umweg Bodenwege und verschieden, Welle im Bereich, keine Gruppe
// ab der Welle auf path, Gabel > 0, rect auf path zwischen Gabel+0,25 und Gabel+forkSlack,
// rect berührt den Umweg nicht. MissionMap.avalancheHasFallen(waveIndex:) für das Laden.
struct TerrainConfig: Codable { var height: HeightConfig?; var ford: FordConfig?; var snowdrift: SnowdriftConfig?; var cliff: CliffConfig?
                                var avalanche: AvalancheRule?     // forkSlack (R2-D, D-412)
                                var tunnel: TunnelRule? }         // minLength, entrySpace, exitSpace (D-422)
// Stollen (R2-D Teil 2, D-420 bis D-425): Gegner auf `path` mit from ≤ distance < to sind im Berg
// (MissionMap.isHidden, Simulation.isHidden); canHit schließt sie aus, coverage zählt nur die
// sichtbaren Stücke (PathGeometry.slice). visibility(route:distance:fade:) für das Bild. Kein Feld
// im Spielstand. Prüfung: nur Bodenwege, Länge ≥ minLength, from ≥ entrySpace,
// to ≤ Weglänge − exitSpace, keine Überlappung.

// Bauinsel (A-4): id (Kennung wie bei Ausrüstung), kind (turn, longSide, outpost,
// lastLine; nur Beschreibung, keine Regel; height = Anhöhe mit Regel, A-6; cliff = Klippe mit Regel, D-384), rects als [x, y, Breite, Höhe] in Zellen.
// Fehlt `zones`, ist jede Zelle mit Abstand zum Weg Bauplatz (wie bis 0.29) und das
// Feld wird nicht kodiert, Prüfsummen anderer Missionen bleiben gleich. Mit `zones`
// ist Bauplatz nur, was in genau einer Insel liegt; sonst `Placement.outsideZone`,
// Bauen dort `Rejection.outsideZone`. ConfigValidation prüft: Liste nicht leer, ids
// gültig und eindeutig, Rechteck ≥ 1 Zelle und in der Karte, jede Zelle mit Abstand
// zum Weg, keine Zelle in zwei Inseln.
struct BuildZone: Codable { var id: String; var kind: Kind; var rects: [CellRect] }

struct TowerConfig: Codable {               // ein Typ, optionale Felder je Rolle
    var cost: Int; var range: Double; var damage: Double; var attackInterval: Double
    var targeting: Targeting                 // .first, .aura
    var chainJumps: Int?; var chainRadius: Double?; var chainFalloff: Double?
    var slowFactor: Double?; var slowDuration: Double?
}

struct BankConfig: Codable {                // eigener Typ: keine Reichweite, kein Schaden, kein Takt (D-083)
    var cost: Int; var delay: Double; var interval: Double; var payout: Int; var cap: Int; var limit: Int
}

struct UpgradeConfig: Codable {             // Faktoren auf die Werte der Stufe 1 (D-084)
    var cost: Int; var scale: [TowerStat: Double]   // range, damage, attackInterval, chainRadius, slowFactor, slowDuration
}
// config.stats(of: tower) = Werte der Stufe des Turms; config.maxLevel(of:), config.upgradeCost(of:)
// Bauweisen der Bots (simStrategies) sind [StrategyStep]: "watch" baut, "watch+" wertet den ältesten Wachturm auf.

struct EnemyConfig: Codable { var hp: Double; var speed: Double; var reward: Int; var leakDamage: Int
                              var armor: Double?; var armorMinShare: Double? }   // Rüstung, nur M4 (P2-10)
                              // ab 0.42.0 optional: heal: HealConfig? (radius, interval, share), Moorhexe, D-175
                              //                     split: SplitConfig? (into, count, spread), Pilzbalg, D-176
                              // ab 0.71.0 optional: shield: ShieldConfig? (frontArc in Grad, frontScale 0…1,
                              //   coverRange Felder), Schildträger, D-390 bis D-394. Treffer aus einer Quelle im
                              //   Winkel ≤ frontArc zur Laufrichtung (PathGeometry.direction(at:)) × frontScale,
                              //   Bodengegner bis coverRange dahinter mitgeschützt, kein Stapeln; Quelle nil
                              //   (Fähigkeit) = voll. Schild vor Rüstung vor Verwundbarkeit. Ereignis
                              //   shieldDeflected(id:) nach enemyDamaged. Prüfung: shieldArcOutOfRange,
                              //   flyerCannotCarryShield.
                              // ab 0.80.0 optional: towerFactors: [String: Double]? – Konter (T-1, D-441, D-443):
                              //   Schlüssel watch/lightning/spore oder eine Spezialisierung (schlägt ihren Turm),
                              //   Wert 0…3 (0 = immun, beim Sporenturm auch keine Bremse), fehlt = 1. Faktor vor
                              //   Schild vor Rüstung vor Mal. Ereignis matchup(id:strong:) nach enemyDamaged, nur
                              //   bei Faktor ≠ 1. Prüfung: unknownMatchup, matchupOutOfRange, needsTwoAnswers
                              //   (jeder Bodengegner einer Welle: ≥ 2 Kampftürme mit Faktor > 0).
// TowerConfig.piercesArmor: Bool?, SpecializationConfig.hitsAir/piercesArmor: Bool? (ab 0.80.0):
// Spezialisierung setzt sie auf Stufe 3; piercesArmor umgeht Rüstung wie der Steinregen.
// Kein neues Spielstandschema: angehaltene Missionen älterer Fassungen verwirft der
// Fingerabdruck wie bisher (P2-2).
struct WaveConfig: Codable { var hpScale: Double; var groups: [SpawnGroup]
                             var role: WaveRole? }   // intro, probe, breather, peak, finale (A-6, D-233)
// Rollen: an jeder Welle oder an keiner; erste intro, letzte finale, genau eine peak
// vor dem Finale (ConfigValidation: rolesIncomplete, roleOutOfPlace, needsOnePeak).
struct SpawnGroup: Codable { var enemy: EnemyKind; var count: Int; var interval: Double; var delay: Double?
                             var path: Int? }        // Weg der Gruppe, nil = Weg 0 (A-9, D-244)

// Mehrere Wege (A-9): map.path ist Weg 0, map.paths die weiteren; map.allPaths alle in
// fester Reihenfolge. Alle Wege enden im selben Punkt (eine Torburg). ConfigValidation:
// pathTooShort, pathNotFinite, pathsEndApart, unknownPath (Gruppe nennt einen Weg, den es
// nicht gibt), pathUnused (weiterer Weg ohne Gruppe); Inseln halten Abstand zu jedem Weg,
// eine Furt muss nur irgendeinen Weg berühren. Fehlt `paths`, ist alles wie bis 0.59 und
// keine Prüfsumme ändert sich.

// Flieger (R2-A, D-360 bis D-365): map.airPaths zählt hinter den Bodenwegen weiter
// (map.groundPaths, dann Fluglinien = map.allPaths); MissionMap.groundRouteCount trennt sie.
// Fluglinien enden an der Festung, sperren keinen Bauplatz und zählen nicht für Abstand,
// Einrasten der Fähigkeit oder Mauer. EnemyConfig.flying: Bool? (nur auf Fluglinien),
// TowerConfig.hitsAir: Bool? (trifft Flieger; Stufe 2 und 3 erben es). ConfigValidation:
// flyerOnGround, walkerInAir, noAirDefense, flyerCannotSplitOrLead. Fehlen alle drei Felder,
// ändert sich keine Prüfsumme.
```

`[TowerKind: …]` in der **Konfiguration** ist unbedenklich, weil nur nachgeschlagen
und nie darüber iteriert wird. Die Validierung (WP-02) prüft u. a.: alle Kosten > 0,
Reichweiten > 0, `slowFactor` in (0, 1], jede Welle hat mindestens eine Gruppe, jeder
referenzierte Gegner existiert, Weg hat ≥ 2 Punkte. Umgesetzt in
`ConfigValidation.swift`: `BalanceConfig.load(from:)` liest und prüft in einem
Schritt und meldet **alle** Verstöße mit Ort (`towers.watch.cost muss größer als 0
sein`). Jeder Turmtyp muss Werte haben; ein Gegner ohne Werte ist nur ein Fehler,
wenn eine Welle ihn ruft (die Panzerbestie ist optional). Ein unbekannter Turmtyp
lässt das Lesen scheitern; `bank` unter `towers` meldet die Prüfung als
`bankNotATower`, denn die Bank hat ihren eigenen Abschnitt `bank`. Eine Bauweise
der Bots, die eine Bank nennt, ohne dass die Mission eine hat, meldet
`strategyNeedsBank`, eine mit Aufwerten ohne Abschnitt `upgrades`
`strategyNeedsUpgrades`. `upgrades` prüft: nur Kampftürme
(`upgradeNeedsCombatTower`), Preis und Faktoren > 0, mindestens ein Faktor
(`emptyUpgrade`), jeder Faktor nennt einen Wert, den der Turm hat
(`statNotInTower`), und `slowFactor` bleibt danach in (0, 1]. `config.buildable` ist die Liste fürs Kreismenü (drei
Kampftürme, mit Bank vier), `config.cost(of:)` der Preis jeder Art. Punkte stehen
im JSON als `[x, y]`.

**Später zur Wahl:** Optionale Felder genügen für drei Türme. Kommen viele Rollen
dazu, wird `TowerConfig` zu einer Liste von Wirkungen (`effects: [Effect]`). Erst
umbauen, wenn der vierte Rollentyp es verlangt.

## Zustand (veränderlich, ein Wert)

```swift
struct GameState: Codable, Equatable {
    var tick: Int
    var gold: Int
    var fortressLives: Int
    var phase: Phase                 // .building(untilTick), .wave(index), .won, .lost
    var waveIndex: Int               // -1 vor der ersten Welle
    var pendingSpawns: [PendingSpawn]  // sortiert nach Tick
    var towers: [Tower]              // sortiert nach id
    var enemies: [Enemy]             // sortiert nach id
    var nextEntityID: Int
    var rng: SplitMix64
}

struct Tower: Codable, Equatable {
    var id: Int; var kind: TowerKind; var cell: Cell; var cooldownTicks: Int; var spent: Int
    var builtTick: Int               // ab hier zählt die Verzögerung der Bank (P2-5)
    var paid: Int                    // von der Bank ausgezahlt, höchstens `cap`
    var level: Int                   // 1 oder 2 (P2-6); ältere Stände lesen sich mit 1
    var targetMode: TargetMode       // .first, .last, .strongest; ältere Stände .first
    var specialization: Specialization?   // Stufe 3 (P3-1)
    var damageDealt: Double          // Kampfbilanz (D-131): angekommener Schaden ohne Überschuss
    var kills: Int                   // Gegner, die dieser Turm auf null gebracht hat
    var slowHits: Int                // Sporenpuls-Treffer; alle drei ältere Stände 0, nicht in der Prüfsumme
    var damageByKind: [KindDamage]   // Schaden je Gegnerart in Reihenfolge des ersten Treffers (D-455); ältere Stände leer, nicht in der Prüfsumme
}
struct Enemy: Codable, Equatable {
    var id: Int; var kind: EnemyKind
    var hp: Double; var maxHP: Double
    var distance: Double              // zurückgelegte Weglänge in Feldern
    var slow: SlowEffect?             // factor, untilTick
    var healTick: Int?                // nächste Heilung einer Moorhexe (0.42.0), sonst nil und nicht im JSON
    var route: Int?                   // Weg (A-9), nil = Weg 0; Kinder aus einem Zerfall erben ihn
}
// Barrier (Bollwerk) trägt seit A-9 route (Weg, auf dem die Stelle einrastete) und
// routeDistances: [Double?]? (Stelle auf jedem Weg, nil = Weg führt dort nicht vorbei).
// Alle drei Felder nur in der Prüfsumme, wenn gesetzt. SuspendedBattle verwirft einen
// Stand mit Weg außerhalb der Karte.
```

**Umgesetzt seit WP-04** mit einer Abweichung: Statt `phase` stehen drei Felder im
Zustand, `waveIndex`, `nextWaveTick: Int?` (nil, wenn alle Wellen begonnen haben)
und `outcome: Outcome?` (`won`/`lost`). Das sind dieselben Informationen ohne
Aufzählungsfall je Kombination. `step` ist eine Methode von `Simulation`, die
Konfiguration und daraus berechnete Karte hält, damit die Bauzonen nicht in jedem
Tick neu entstehen; der Zustand liegt weiterhin nur in `GameState`. Sekunden aus
der Konfiguration werden gerundet in Ticks umgerechnet (`ticks(_:)`). Gegenüber dem
Prüfskript fällt die Niederlage ohne Türme 4 Ticks früher (2731 statt 2735), weil
Python mit aufsummierter Zeit statt mit ganzen Ticks rechnet; für WP-10 zählt die
Rangfolge der Bauweisen, nicht der einzelne Tick.

Gegnerposition wird aus `distance` und dem Weg berechnet, nicht gespeichert.
Das hält den Zustand klein und schließt Abweichungen zwischen Position und
Fortschritt aus.

## Befehle und Ereignisse

```swift
enum Command: Codable, Equatable {
    case build(TowerKind, Cell), sell(towerID: Int), callNextWave
    case useAbility(Point)                                // Fähigkeit des Volks, rastet am Weg ein
    case upgrade(towerID: Int), setTargetMode(towerID: Int, TargetMode)   // P2-6
}

enum Event: Equatable {
    case towerBuilt(id: Int), towerSold(id: Int, refund: Int)
    case commandRejected(Command, reason: Rejection)      // zu wenig Gold, Zelle belegt, außerhalb Zone
    case waveStarted(index: Int), enemySpawned(id: Int)
    case towerFired(towerID: Int, targets: [Int])         // Kettenreihenfolge
    case enemyDamaged(id: Int, amount: Double), enemySlowed(id: Int)
    case armorAbsorbed(id: Int, amount: Double)           // Rüstung schluckte etwas (P2-10), nur wenn sie griff
    case enemyKilled(id: Int, reward: Int), enemyLeaked(id: Int, damage: Int)
    case missionEnded(won: Bool)
    case abilityCast(center: Point, impactTick: Int)      // Schatten bis zum Einschlag
    case abilityImpact(center: Point, hits: [Int])       // Steinregen oder Mondmal
    case barrierRaised(distance: Double, untilTick: Int), barrierFell   // Bollwerk (R-4)
    case bankPaid(towerID: Int, gold: Int, paid: Int), bankEmptied(towerID: Int)   // Zwergenbank (P2-5)
    case earlyCallBonus(gold: Int)                        // frühes Rufen der nächsten Welle
    case towerUpgraded(id: Int, level: Int), targetModeChanged(id: Int, mode: TargetMode)   // P2-6
    case enemiesHealed(healerID: Int, healed: [Int], amount: Double)   // Moorhexe (0.42.0), nur mit Geheilten
    case enemySplit(id: Int, into: [Int])                 // Pilzbalg zerfiel (0.42.0), dazu enemySpawned je Sporling
}

func step(_ state: inout GameState, commands: [Command], config: BalanceConfig) -> [Event]
```

**Reihenfolge innerhalb eines Schritts** (festgeschrieben, weil sie Ergebnisse
ändert): Befehle → Mauer fällt, Einschlag von Stein oder Mal → Wellen/Spawns → Türme feuern (nach ID) → Bosse
→ Moorhexen heilen (nach ID, 0.42.0) → Tote auswerten, Gold gutschreiben, Pilzbälge zerfallen (Sporlinge hinten in der Liste) → Banken zahlen (nach ID) → Bewegung (Angehaltene stehen, niemand läuft durch die Mauer)
→ Durchbrüche → Sieg/Niederlage.
Fähigkeit im Zustand: `GameState.ability { readyTick, strike, barrier }`, am
Gegner `stunUntilTick` und `vulnerable { factor, untilTick }`; alles zählt in
die Prüfsumme. Jeder Treffer läuft durch `Simulation.strike` (`hurt` gibt nur den
Schaden zurück), damit Mondmal und Rüstung für Türme und Stein an einer Stelle
gelten.

Rüstung (P2-10): Ein Turmtreffer verliert `armor`, behält aber mindestens
`armorMinShare` von sich: `max(Treffer − armor, Treffer × armorMinShare)`. Danach
vervielfacht das Mondmal. Der Steinregen durchschlägt Rüstung. Beide Felder nur
zusammen (`armorNeedsBothValues`), `armor` ≥ 0, `armorMinShare` in (0, 1]. Kein
neues Feld im Zustand; Spielstände bleiben gleich. `config.hasArmoredEnemies`
sagt Bots und Szene, ob die Mission gepanzerte Gegner hat. Neuigkeit des Knotens
`m4` heißt `armor` (vorher `ability`, nur in der Regionsdatei benutzt).

Zwergenbank (P2-5): Die erste Auszahlung kommt `delay + interval` nach
`builtTick`, danach alle `interval`; die letzte wird auf den Rest bis `cap`
gekürzt und meldet zusätzlich `bankEmptied`. Ältere Spielstände ohne `builtTick`
und `paid` lesen sich mit 0. Bau über der Höchstzahl lehnt die Simulation mit
`Rejection.limitReached` ab, vor der Goldprüfung. Der Bonus fürs frühe Rufen ist
eingesparte Sekunden mal `earlyCallBonus`, abgerundet;
`Simulation.earlyCallBonus(in:)` liefert dieselbe Zahl für den Knopf.

**Abfragen für die Darstellung (A-5 Teil 3, D-186, D-187):** `Simulation.aim(of:in:)` gibt die
IDs der Gegner, die ein Turm jetzt treffen würde, in Schussreihenfolge (Wachturm nach
Zielwahl und `targets`, Blitz das erste Glied, Spore alle in Reichweite, Bank keine).
`Simulation.charge(of:)` gibt die Ladung 0 (eben geschossen) bis 1 (bereit) aus
`cooldownTicks` und dem Takt der Stufe. Beide sind rein: Sie ändern den Zustand nicht
und gehen nicht in die Prüfsumme.

Aufwerten (P2-6): `upgrade` lehnt mit `notUpgradable` ab, wenn die Mission
keine Stufe 2 für den Turm kennt oder er schon oben ist, sonst mit
`notEnoughGold`; der Takt läuft weiter, `spent` wächst um den Preis.
`setTargetMode` lehnt auf Stufe 1 und beim Sporenturm mit `targetModeLocked` ab;
dieselbe Wahl noch einmal meldet nichts. Die Zielwahl rechnet
`Simulation.target(in:around:range:mode:)`, ohne Iteration über ein Wörterbuch.

**Völker (R-4):** `RaceTable` aus `Balance/races.json` liefert die passiven Volksboni
(z. B. Turmreichweite und -kosten) sowie den Kampagnenrang. Diese Boni werden vor
der Heldenfähigkeit auf die Missionskonfiguration angewendet; die aktive Fähigkeit
kommt ausschließlich vom gewählten Helden.

**Helden-Sammlung und Meisterschaft (AV-3, Schema 7):** `HeroTable` aus
`Balance/heroes.json` enthält sechs feste `HeroID`-Einträge mit unveränderlichem
Namen, Titel, Volk, Porträt und Sternschwelle. Brokk und Lyra starten frei;
Thora, Durin, Faelan und Miriel werden mit 3, 6, 12 und 18 Kampagnensternen
freigeschaltet. `HeroDefinition` trägt die individuelle Signaturfähigkeit und
drei benannte Fertigkeiten. Jede Fertigkeit hat fünf Stufen; die Faktoren für
Stufe II bis V werden auf ein konkretes Feld der Fähigkeit angewendet
(Abklingzeit, Reichweite, Radius, Dauer, Schadensverstärkung, Schaden,
Wirktempo oder Betäubungsdauer). `HeroTable.issues()` prüft die Werte und
die monotone Verstärkung vor dem Einsatz.

`Avatar` speichert `heroID`, `unlockedHeroes`, `masteryPoints` und
`heroProgress: [HeroProgress]`. Die Stufen werden pro `HeroID` und Skill-ID
gespeichert; ein Heldenwechsel setzt sie nicht zurück. Siege geben Funken,
neu erreichte Sterne geben zusätzliche Funken. `HeroTable.upgrade` prüft
Freischaltung, Kosten und Maximalstufe und verändert nur die Fertigkeit des
zugehörigen Helden. Der resultierende `AbilityConfig`-Wert wird vor der
Simulation in die Missionskonfiguration eingesetzt.

**Migration vorhandener Spielstände:** Alte Namen, Völker und Porträtkennungen
werden auf eine feste `HeroID` normalisiert. Der bisherige Charakter wird in
`unlockedHeroes` dauerhaft als besessen geführt, auch wenn er nach der neuen
Sternökonomie erst später freigeschaltet würde. Vorhandenes Schmiede-Erz wird
als Meisterschaftsfunken übernommen; gespeicherte Fähigkeitsstufen werden
normalisiert. Alte Talent-, Ausrüstungs- und Kosmetikdaten werden nur noch
gelesen, haben aber keine aktive UI- oder Kampfwirkung.

## Kampagne (R-2)

`Resources/Campaign/region-01.json`, `region-02.json` → `CampaignConfig { id, nodes: [CampaignNode] }`.
`CampaignConfig.world()` lädt alle Regionen, die `world.json` nennt, in Weltreihenfolge; Spielstand,
Ausrüstung und Helden prüfen gegen diese Liste (R2-B, D-367). Kennungen sind weltweit eindeutig,
in Region 2 heißen sie „2-1“ bis „2-7“ (D-368).
Ein Knoten hat `id`, `kind` (`main`/`side`/`boss`), optional `mission` (Datei der
Mission; fehlt sie, ist der Knoten „in Vorbereitung“), `position`, `requires`
(oder `requiresAny` an der Gabelung), optional `stars` (Sternschwelle der
Nebenmissionen), `novelty` (was die Mission neu einführt) und `banner` (nur an
Nebenmissionen: Kennung des Banners, das der erste Sieg bringt, D-323). Beim Laden
geprüft (`CampaignIssue`): doppelte IDs, unbekannte Bedingungen, Kreise, kein Start,
Lage außerhalb der Karte, Banner an einer Hauptmission, ein Banner doppelt.
`CampaignConfig.banners(progress:)` leitet die errungenen Banner aus dem Fortschritt ab
(Knoten mit Banner und mindestens einem Stern); im Spielstand steht dafür nichts.

**Sonderregel (P3-5, D-320, D-321):** `MissionConfig.specialRule` ist `twoTowers` oder
`emptyPurse` (fehlt = keine). Sie ist eine Kennzeichnung für Prüfung und Tafel, keine
neue Regel der Simulation: Bei `twoTowers` fehlt in `towers` ein Kampfturm,
`BalanceConfig.buildable` bietet nur die vorhandenen an; bei `emptyPurse` ist
`enemies.*.reward` überall 0 und eine Bank Pflicht. `ConfigValidation` weist ab: weniger
als zwei Kampftürme (`tooFewTowers`), Belohnung 0 ohne `emptyPurse` oder ungleich 0 mit
ihr (`rewardNeedsRule`), `emptyPurse` ohne Bank (`emptyPurseNeedsBank`), eine Bauweise
im Labor, die einen fehlenden Turm baut (`missingTower`).

`CampaignProgress { records: [MissionRecord { mission, bestStars, veteranStars? }] }` hält nur die
besten Sterne je Mission (Veteran-Sterne seit A-10 getrennt, `totalVeteranStars`; sie heben den Rang nicht, D-261, zählen aber in `unlockStars` für die Nebenmissionen, D-283), sortiert, ohne Wörterbuch. Daraus rechnet der Kern
`state(of:)` (`completed`/`open`/`inPreparation`/`locked(Grund)`), `totalStars` und
den Avatarrang. `StarRating` vergibt 1 bis 3 Sterne aus übrigen Leben.

## Welt (W-1)

`Resources/Campaign/world.json` → `WorldConfig { id, aspect, regions: [WorldRegion], road, roadStops }`.
Eine Region hat `id`, optional `campaign` (Datei der Regionskarte, fehlt sie: „bald“), `rect`
(Lage im Weltbild in Anteilen, Seitenverhältnis wie die Regionskarte, 1,6) und Sperren: `after`
(Kennung einer früheren Region, deren Boss besiegt sein muss), `purchase` (bis Phase 5 erfüllt,
D-352), `expansion` (immer gesperrt). `state(of:campaigns:progress:)` → `open`/`completed`
(mit Sternen)/`comingSoon`/`locked(after | expansion)`; `pendingReveals` → Regionen, deren Sperre
fiel und die noch nicht aufgerissen sind. Beim Laden geprüft (`WorldIssue`): doppelte Kennung,
Rechteck außerhalb oder überlappend, unbekannte oder spätere `after`, erste Region gesperrt,
unbekannte Kampagne, Knotenkennung in zwei Regionen, falsches Seitenverhältnis, Straße außerhalb.
Ein `CampaignProgress` gilt für alle Regionen (D-355); „Aufreißen gesehen“ steht nicht im
Spielstand, sondern in `UserDefaults` (`WorldMemory`, Schlüssel `world.revealed`, D-356).

## Gangarten (G-1, App, keine Spielregel)

`App/Battle/gangarten.json` → `[EnemyKind: Gangart { schritt?, weg }]` (`Gangarten.parse`).
`schritt` (Felder) schreibt `tools/figuren-3d/folge.py` aus der Messung des Standfußes, `weg`
(Felder je Schritt, nach denen die Szene das Laufbild weiterschaltet) steht von Hand da.
Unbekannte Arten und `weg ≤ 0` fallen beim Laden weg, ohne Eintrag gilt `FxStyle.frameStride`.
`gleiten = 1 − schritt/weg` (D-551).

## Speicherstand (umgesetzt R-1, R-5, R-6, P2-2)

`SaveGame { schemaVersion = 7, progress: CampaignProgress, avatar: Avatar?, battle: SuspendedBattle? }` als
JSON in Application Support (`SaveLocation`). `SaveStore` schreibt atomar, behält die
vorige Fassung und prüft beim Laden: Ein kaputter Teil kostet nur diesen Teil (Avatar oder Heldenfortschritt), nie den Kampagnenfortschritt. Migrationen 5 → 6 → 7 normalisieren die feste Heldenidentität, übernehmen Meisterschaftsfunken und markieren bereits besessene Alt-Helden als weiterhin freigeschaltet. Einstellungen (Lautstärke Klänge und Musik 0…1, beim Laden begrenzt; Vibration) liegen
getrennt in `AppSettings`, weil sie dem Gerät gehören.

**Laufende Mission (P2-2, Schema 3, D-074):** `SuspendedBattle { node, rules, seed,
state: GameState }`. `rules` ist `BalanceConfig.fingerprint` der gespielten
Konfiguration (Mission mit passiven Volksboni und aktiver Heldenfähigkeit samt Meisterschaft): FNV-1a über JSON mit sortierten
Schlüsseln, 16 Hexziffern. Geschrieben, wenn die App in den Hintergrund geht; verworfen,
wenn die Mission endet oder verlassen wird. Beim Lesen prüft der Codec nur, ob der
Knoten zur Region gehört (`Dropped.unknownBattleNode`) und ob der Zustand lesbar ist
(`Dropped.unreadableBattle`); den Zustand gegen die Mission prüft
`SuspendedBattle.problems(for:)`, aufgerufen von `AppFlow` mit der gespielten
Konfiguration. Migration 2 → 3 ohne Inhalt.

**Veteran-Stufe (A-10, Schema 4, D-260 bis D-263):** `MissionRecord.veteranStars` (fehlt = nie
gewonnen, außerhalb 0…3 fällt nur dieser Wert weg, `Dropped.starsOutOfRange`) und
`SuspendedBattle.stage` (fehlt = Normal). Die Stufe selbst ist keine Regel der Simulation:
`BalanceConfig.veteran { hpScale ≥ 1, countScale ≥ 1, startGold in (0, 1] }` wird über
`veteranStage()` bzw. `stage(_:)` zu einer gewöhnlichen Konfiguration ohne Veteran-Block
gerechnet; ihr Fingerabdruck unterscheidet sie von Normal. Migration 3 → 4 ohne Inhalt. Grenze der Datei 512 KB (vorher 64 KB).
[Konzept](../konzepte/p2-2-fortsetzen.md)

### Ursprünglicher Entwurf (Phase 0)

`SaveGame { schemaVersion, settings, campaignProgress, suspendedMission: GameState? }`
als JSON. `schemaVersion` von Anfang an, damit spätere Migrationen möglich sind.
