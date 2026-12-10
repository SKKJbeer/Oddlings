# Architektur

Status: **gilt** (D-003, D-020), umgesetzt bis 0.12.0. Offen ist nur die Messung des
Technik-Spikes (WP-01) auf dem iPhone; sie kann die Stack-Wahl (D-002) noch kippen.

**Pflege (D-067):** Dieses Dokument beschreibt den Stand von `main`. Wer einen Ordner
unter `App/` oder eine Quelldatei in `OddlingsCore` anlegt, umbenennt oder einen
Datenfluss ändert, zieht es im selben PR nach. `scripts/regeln-pruefen.sh` bricht
die CI, wenn ein Ordner oder eine Kerndatei hier fehlt.

## 1. Bewertung des Stacks

| Option | Für | Gegen | Urteil |
|---|---|---|---|
| **Swift + SwiftUI + SpriteKit** | Nativ, kein Lizenz- oder Engine-Risiko, kleine App, beste iOS-Integration (Haptik, Game Center, StoreKit später), Steffen kennt den Weg Xcode → TestFlight bereits aus Zählora und Stack & Siege, Simulation als reines Swift-Paket testbar | Nur Apple-Plattformen; SpriteKit wird von Apple kaum weiterentwickelt; kein Szeneneditor auf Engine-Niveau; Partikel- und Animationswerkzeuge einfacher als in Unity/Godot | **Empfehlung** für dieses Projekt |
| Godot 4 | Kostenlos, guter 2D-Editor, Animationen, plattformübergreifend | iOS-Export mit mehr Reibung, GDScript/C# statt Swift, zweites Ökosystem | Plan B, falls der Spike bei Effekten scheitert |
| Unity | Größtes Ökosystem, starke Effekte | Lizenzrisiko, schwere App, Overkill für 2D-TD | nein |

**SpriteKit-Bewertung im Einzelnen.** Für ein 2D-TD mit wenigen hundert Objekten
reicht SpriteKit sicher: Batching über Texturatlanten, `SKEmitterNode` für
Partikel, `SKShader` und `SKLightNode` für die 2.5D-Anmutung. Die Schwäche ist
nicht Leistung, sondern Werkzeug: Animationen werden eher im Code oder über
Spritesheets gebaut als in einem Editor. Da die Spiellogik ohnehin nicht in
SpriteKit liegt, bleibt ein späterer Wechsel der Darstellung (Metal, Godot) möglich,
ohne die Simulation anzufassen.

**SwiftUI** für Menüs, HUD und Ergebnisbildschirm. Das Schlachtfeld läuft in einer
`SpriteView`. Das HUD liegt als SwiftUI-Ebene darüber.

## 2. Schichten

```
┌──────────────────────────────────────────────────────┐
│ App (SwiftUI)        Menüs, HUD, Ergebnis, Navigation │
├──────────────────────────────────────────────────────┤
│ Battle (SpriteKit)   Szene, Knoten, Effekte, Eingabe  │  liest Zustand + Ereignisse,
│                      → übersetzt Antippen in Befehle  │  schreibt nur Befehle
├──────────────────────────────────────────────────────┤
│ OddlingsCore (Swift-Paket, nur Foundation)            │
│   Config    Balancewerte laden und prüfen             │
│   Model     GameState, Tower, Enemy, Wave … (Werte)   │
│   Sim       step(state, commands) → (state, events)   │
│   Rules     Zielwahl, Schaden, Kette, Verlangsamung   │
└──────────────────────────────────────────────────────┘
```

Regeln:

1. **`OddlingsCore` importiert weder SpriteKit noch SwiftUI noch UIKit.** Ein Test
   prüft das (Quelltext-Suche).
2. **Eingaben sind Befehle**, nicht direkte Zustandsänderungen:
   `build(type, cell)`, `sell(towerID)`, `callNextWave`. Die Darstellung ruft nie
   eine Methode auf, die Gold abzieht.
3. **Die Simulation meldet Ereignisse** (`enemyKilled`, `towerFired(targets:)`,
   `enemyLeaked`, `waveStarted`, `missionEnded` …). Effekte und Ton hängen an
   Ereignissen, nicht an Zustandsvergleichen.
4. **Zustand ist ein Wert** (`struct`, `Codable`, `Equatable`). Das macht
   Speichern, Replay, Vergleich und Tests trivial – und ist die einzige
   Vorleistung für späteren Mehrspieler.

## 3. Zeit und Determinismus

- **Fester Takt:** 30 Schritte je Sekunde (`ticksPerSecond` in der Konfiguration).
  Die Szene sammelt die Bildzeit und führt so viele Schritte aus, wie fällig sind
  (höchstens 8 je Bild, sonst Zeitlupe statt Absturz). Positionen werden für die
  Anzeige zwischen zwei Schritten interpoliert.
- **2× Geschwindigkeit** = doppelt so viele Schritte je Bild, nicht größere
  Schritte. Ergebnis bei 1× und 2× identisch (Test).
- **Zufall** nur über einen eigenen, gesäten Generator im Zustand (SplitMix64).
  Mission 1 braucht keinen Zufall; der Generator ist trotzdem da, damit niemand
  später `Int.random` benutzt.
- **Keine Iteration über `Dictionary` oder `Set`** in der Simulation. Swift mischt
  deren Reihenfolge je Prozess; zwei Läufe gingen still auseinander. Entitäten
  liegen in Arrays, sortiert nach fortlaufender ID.
- **Keine Uhrzeit** (`Date()`) in der Simulation. Zeit ist `tick`.
- **Fließkomma:** `Double`. Auf iPhones (alle ARM64) mit gleichem Binärstand
  reproduzierbar. Für künftigen geräteübergreifenden Lockstep-Mehrspieler wäre das
  zu prüfen; bis dahin bewusst nicht vorweggenommen.

## 4. Spätere Mehrspieler-Fähigkeit – was jetzt getan wird und was nicht

Getan: Befehle statt Direktzugriff, Zustand als Wert, Determinismus.
Damit bleiben beide üblichen Wege offen (Lockstep mit Befehlsaustausch oder ein
autoritativer Host, der Zustand verschickt).

Nicht getan: Netzcode, Spieler-IDs in Befehlen, Teamressource, Backend. Ein
`playerID`-Feld in Befehlen kommt, wenn Koop beginnt; das ist eine kleine,
mechanische Änderung.

## 5. Projektaufbau

```
Oddlings/
├── CLAUDE.md, README.md, CHANGELOG.md
├── project.yml                  XcodeGen-Beschreibung (das .xcodeproj wird erzeugt, nicht eingecheckt)
├── App/                         SwiftUI-App und SpriteKit-Szene (Module in §6)
│   ├── OddlingsApp.swift, StartView.swift   Einstieg: zeigt den Schirm, den AppFlow vorgibt
│   ├── Flow/                    Schirmfolge, Spielstand-Ort, Einstellungen
│   ├── UI/                      Hauptmenü, UITheme, Schriften, Haptik
│   ├── World/                   Weltkarte mit Wolkenflug und Aufreißen (W-1)
│   ├── Campaign/                Kampagnenkarte Region 1
│   ├── Avatar/                  Avatar-Aufbau, Avatar-Menü, Porträtkatalog
│   ├── Battle/                  Mission: Takt, Szene, Bedienung, HUD, Kreismenü
│   │   └── Fx/                  Bewegung und Effekte an Ereignissen (D-050)
│   ├── Audio/                   Klänge und Musik an Ereignissen (P2-3, D-082)
│   │   └── Sounds/              erzeugt von tools/ton/ton_bauen.py aus art/ton/klaenge.json
│   ├── Spike/                   Leistungsprobe WP-01, Wegwerfcode
│   └── Assets.xcassets/         Battle.spriteatlas, Maps, UI, Avatar, AppIcon
├── AppTests/                    Darstellungstests (XCTest, nur macOS-CI)
├── AppUITests/                  Ende-zu-Ende-Tests (XCUITest, D-029)
├── Packages/OddlingsCore/       Simulation und Spielstand, nur Foundation
│   ├── Sources/OddlingsCore/
│   │   └── Resources/
│   │       ├── Balance/         mvp-mission-01.json, races.json: die einzige Quelle der Zahlen
│   │       └── Campaign/        region-01.json, region-02.json: Knoten, Bedingungen, Sternschwellen (R2-B); world.json: Regionen der Weltkarte (W-1)
│   ├── Sources/OddlingsLab/     Balance-Labor (P2-6b): Bots, Läufe, Zielwerte, Bericht; labor.json
│   ├── Sources/oddlings-balance/ Kommandozeile des Labors, nur Dateien, kein Netz
│   └── Tests/OddlingsCoreTests/
├── art/                         Rohbilder und ENTSTEHUNG.md je Bildgruppe (nicht in der App)
├── tools/art-check/             Prüft Atlas und Bilder gegen den Asset-Vertrag (CI-Job „art")
├── scripts/                     regeln-pruefen.sh, links-pruefen.py, apple.py, swift-linux.sh
├── .claude/skills/              arbeitspaket-ausliefern, spielgrafik
└── docs/
```

Begründung **XcodeGen**: Projektdateien werden aus einer lesbaren YAML erzeugt,
neue Dateien landen nur im Ordner, keine Merge-Konflikte im `.pbxproj`. Zählora
arbeitet genauso (`project.yml`, Skill `xcode-workflow`).

Begründung **eigenes Paket**: `swift test` für die Simulation läuft in Sekunden,
ohne Simulator, und auch unter Linux (CI-Job `core-linux`, Cloud-Sitzungen).

### Kern: wer was weiß

| Datei | Aufgabe |
|---|---|
| `BalanceConfig.swift`, `ConfigValidation.swift` | Werte einer Mission aus JSON lesen und **vollständig** prüfen, mit Ort jedes Verstoßes |
| `Veteran.swift` | Veteran-Stufe (A-10, D-260): `VeteranConfig`, `MissionStage`, `veteranStage()`/`stage(_:)` rechnen die Faktoren in eine gewöhnliche Konfiguration; die Simulation kennt keine Stufe. Fortschritt (`recording(veteranStars:)`) in `Campaign.swift`, Stufe der laufenden Mission in `SuspendedBattle.stage`; in der App setzt `AppFlow.stage` die Stufe, `battleMission(for:)` wendet sie vor Volk und Ausrüstung an |
| `MissionMap.swift`, `PathGeometry.swift` | Raster, Bauinseln (`zones`, `zone(of:)`, A-4), Weg als Polylinie; Position aus zurückgelegter Strecke. Seit A-9 `routes` (alle Wege, Weg 0 = `path`), `routeWeights` (Anteil der Gegner je Weg, gewichtet `coverage` und `bestCell`), `route(_:)`, `position(of:)`, `distanceToPaths(from:)`, `nearestOnPaths(to:)` |
| `GameState.swift`, `Simulation.swift` | Zustand als Wert, `step` mit fester Reihenfolge (siehe [Datenmodelle](data-models.md#befehle-und-ereignisse)); Zwergenbank zahlt in `payBanks`, Bonus fürs frühe Rufen in `callNextWave` (P2-5); Aufwerten und Zielwahl in `apply`, Türme feuern mit `config.stats(of: tower)` und `target(…mode:)` (P2-6); jeder Turmtreffer schreibt dem Schützen Schaden und Erledigte gut (`damage(… tower:)`, D-131); jeder Treffer über `strike` mit Mondmal und Rüstung, Ereignis `armorAbsorbed` (P2-10); Moorhexe heilt in `runHealers`, Pilzbalg zerfällt in `collectKills`, neue Gegner entstehen nur über `spawn` (0.42.0, D-175, D-176); Werte eines Turms nur über `stats(of: tower)` bzw. `stats(of:level:at:)` (Stufe plus Gelände, A-6, D-230; App und Labor fragen dort, nie `config.stats` direkt); Furt in `move` und `chainTargets` (D-231); mehrere Wege (A-9, D-244 bis D-246): jede Stelle, die einen Gegner auf dem Weg sucht, fragt `map.route(enemy.route)` bzw. `map.position(of:)`, Steinregen und Bollwerk rasten über `map.nearestOnPaths` am nächsten Punkt irgendeines Wegs ein, die Mauer hält auf jedem Weg, der dort vorbeiführt (`Barrier.distance(onRoute:)`), Zielwahl über Wege hinweg nach Restweg (`isAhead`); reine Abfragen für die Darstellung zielender Türme: `aim(of:in:)` (Ziele des nächsten Schusses, dieselbe Zielwahl wie `fireTowers`) und `charge(of:)` (Ladung 0…1), A-5 Teil 3, D-186, D-187; Konter über `matchup(of:against:)` (T-1, D-443), jede Zielsuche (`target`, `targets`, `chainTargets`, `enemiesInRange`) bekommt den Turm und lässt Gegner aus, gegen die er immun ist (`hurts`, T-2, D-446) |
| `SplitMix64.swift`, `Checksum.swift` | Einziger Zufall; Prüfsumme für Determinismus und Replays |
| `Autoplayer.swift` | Mitspieler für Vorführung, Oberflächen- und Balancetests |
| `Races.swift` | Passive Volksboni aus `races.json` (z. B. Turmfaktoren) und Kampagnenränge; der aktive Held überschreibt die Volksfähigkeit mit seiner eigenen Fähigkeit |
| `BattleSetup.swift` | Die Mission, wie sie gekämpft wird (T-5, D-456): Stufe, Volksbonus, Heldenfähigkeit mit Meisterschaft. `AppFlow.battleMission(for:)` und das Balance-Labor rufen dieselbe Funktion; `HeroDefinition.mastered` (alle Fertigkeiten V) für das Profil „erfahren“ |
| `HeroRoster.swift`, `Resources/Balance/heroes.json` | Sechs feste Helden, unveränderliche Identitäten, Stern-Freischaltungen, Signaturfähigkeiten und je drei Fertigkeiten mit fünf Meisterschaftsstufen; prüft Skill-Felder, eindeutige IDs und monotone Verbesserungen; `HeroDefinition.ability(progress:)` skaliert die konkrete Fähigkeit, `HeroTable` vergibt Meisterschaftsfunken und verwaltet Upgrades |
| `Talents.swift`, `Avatar.swift` | Fähigkeitsfelder und Skalierung; `Avatar` speichert feste `HeroID`, getrennte `HeroProgress` je Held und Meisterschaftsfunken. Alte Talent- und Erscheinungsfelder bleiben ausschließlich zum Lesen alter Spielstände erhalten |
| `Equipment.swift` | Alte Ausrüstungs- und Schmiededaten ausschließlich für die Migration bereits vorhandener Spielstände; keine aktive UI, keine kampfwirksame Anwendung |
| `Campaign.swift` | Region, Knoten, Sterne (`StarRating`), Fortschritt; Prüfung der Region beim Laden; `CampaignConfig.world()` lädt alle Regionen in Weltreihenfolge, `[CampaignConfig]` sucht Knoten über alle (`node`, `campaign(containing:)`, `maximumStars`, R2-B, D-367) |
| `World.swift` | Weltkarte (W-1, D-355): `WorldConfig` aus `world.json` (Regionen mit Rechteck im Weltbild, `after`, `purchase`, `expansion`, goldener Weg), `state(of:campaigns:progress:)` leitet je Region offen, erobert, bald oder gesperrt aus dem einen Fortschritt ab; `pendingReveals` nennt Regionen, deren Wolken aufgehen sollen. Prüft beim Laden Lage, Überdeckung, Reihenfolge, eindeutige Knoten über alle Regionen und das Seitenverhältnis gebauter Regionen (Match-Cut) |
| `SaveGame.swift`, `SaveStore.swift` | Spielstand Schema 7, atomar geschrieben, vorige Fassung bleibt; Migration von Schema 5/6 auf feste Heldenidentität, Meisterschaft und dauerhaft besessene Alt-Helden (D-022) |
| `TowerSheet.swift` | Wertetafel eines Turms (UI-02, D-130): Kennzahlen aus `TowerConfig` (Schaden/s, Schaden, Tempo, Reichweite, Kette, Bremse …) und der Vergleich zweier Stände (`TowerChange`); keine eigene Zahl, nur Rechnung auf `BalanceConfig.stats(of:)` |
| `SuspendedBattle.swift` | Laufende Mission im Spielstand (P2-2): Zustand, Knoten, Fingerabdruck der Regeln, Prüfung des Zustands gegen die Mission vor dem Fortsetzen |

Missionen liegen je als Datei in `Resources/Balance/` (`mvp-mission-01.json`,
`mission-02.json`, `mission-03.json`), die Regionsdatei nennt sie je Knoten. Die Bank hat einen
eigenen Abschnitt `bank` mit eigenem Typ `BankConfig` statt `TowerConfig`
(D-083); `TowerKind.combat` sind die drei Kampftürme, `config.buildable` was das
Kreismenü anbietet. Stufe 2 steht als Abschnitt `upgrades` mit Faktoren auf die
Werte der Stufe 1 (D-084); so wirken Volk, Talente und Ausrüstung, die die
Grundwerte ändern, auf beide Stufen, ohne dass die Simulation sie kennt.

### Balance-Labor (P2-6b, D-073)

`OddlingsLab` hängt von `OddlingsCore` ab, nie umgekehrt; die App bindet es nicht ein.
Es spielt Missionen wie ein Spieler, nur über Befehle, und liest seine Bot-Eigenschaften
und Zielwerte aus `labor.json` (geprüft beim Laden). Neben Foundation lädt es nur die
eigenen Module des Pakets (`regeln-pruefen.sh`).

| Datei | Aufgabe |
|---|---|
| `LabConfig.swift` | `labor.json`: Gewichte des gierigen Bots, Eigenschaften von Menschen- und Zufallsbot, Stufen, Zielwerte, bekannte Befunde; `issues()` prüft alles |
| `LabBot.swift` | Ein Bot für alle Profile: gierig (sofort, bester Platz) oder menschenähnlich (Reaktionszeit, Streuung, späte Fähigkeit), gesät; mit mehreren Wegen gewichtet er Abdeckung, Sporen und Mauer nach dem Anteil der Gegner je Weg (A-9) |
| `Play.swift` | `Simulation.play`, Reserve-Suche, Invarianten je Tick; die festen Bauweisen der Balancetests |
| `Lab.swift` | `FirstPlay` (was ein Spieler vor Mission N hat, D-071), parallele Läufe, Bewertung der Zielwerte, Sperrklinke für bekannte Befunde |
| `Report.swift` | Bericht als Markdown und CSV |

Regel dahinter: **Alles, was ein Ergebnis ändert, liegt im Kern und ist rein.** Volk,
Talent und künftig Ausrüstung (D-066) wirken nur als Konfiguration, die vor dem
Missionsstart entsteht. So bleiben Simulation, Balancetests und Determinismus
unberührt, und jede Kombination ist eine geprüfte Konfiguration.

## 6. Darstellung und App

### Module

| Ordner | Was | Darf | Darf nicht |
|---|---|---|---|
| `Flow/` | `AppFlow` (Schirme `menu`, `world`, `setup`, `map`, `avatar`, `battle`; Weltkarte mit `showWorld`, `enterRegion`, `leaveRegion`, nach dem Bosssieg führt `leaveBattle` auf die Welt, W-1), Spielstand laden und schreiben über `SaveStore`, `AppSettings` getrennt vom Spielstand; beim Start eine gesicherte Mission prüfen und direkt in sie öffnen (`ResumePlan`, P2-2) | Schirm wechseln, Fortschritt nach einem Sieg eintragen, Talentwahl speichern, laufende Mission sichern und verwerfen | Sterne oder Rang selbst rechnen (kommt aus dem Kern) |
| `UI/` | `MainMenuView`, `UITheme` (Farben, Schriften, Formen, die eine Holzhaut `WoodSkin`), `AppFonts` (D-032), `FeedbackPlayer` (Haptik je Ereignis) | aussehen, rückmelden | Spielzustand ändern |
| `World/` | `WorldMapView`: gemaltes Weltbild, Regionen als Knöpfe mit Holzschild, Wolkenbänke über Gesperrtem, Fahrt hinein und heraus, Aufreißen nach dem Bosssieg (W-1); `WorldFlight` rein: Einpassen, Meer-Leinwand um das Weltbild (`canvasRect`, D-470), Kamera auf die Regionskarte (Match-Cut), Zeitleisten der Fahrt und des Aufreißens; `WorldMemory`: gezeigte Aufreißen in den Voreinstellungen (D-356); `WorldTexts`, `WorldStyle` | Region wählen, Fahrt zeigen (über `AppFlow`) | entscheiden, was offen ist (kommt aus `WorldConfig`) |
| `Campaign/` | `CampaignMapView`: gemalte Karte der Region des gewählten Knotens (`AppFlow.campaigns`, D-367), Kopf mit Regionsname und Sternen der Region (D-374), Knoten, Missionstafel als Blatt über der randlosen Karte; `RegionCamera` rein: Bildgröße, Grenzen der Bildecke, Lage beim Öffnen, Gleiten zum Knoten (D-472), die Lage hält nur die Ansicht; kommt sie aus der Fahrt, klärt sich das Weiß und die Knoten fallen versetzt (W-1) | Knoten wählen, Mission starten (über `AppFlow`) | Freischaltung entscheiden |
| `Avatar/` | `AvatarSetupView`: einmalige Wahl eines festen Starthelden; `AvatarScreen`: Helden-Sammlung mit gesperrten Figuren und persönlichem Fähigkeitenbaum; `AvatarPortraits`: feste Charakterporträts | freigeschalteten Helden wählen und dessen Fertigkeiten mit Meisterschaftsfunken verbessern (über `AppFlow`) | Helden, Sterne, Skill-Level oder Kampfwerte selbst berechnen; Namen, Volk, Porträt und Aussehen verändern |
| `Battle/` | `BattleModel` (Takt), `BattleScene`, `BattleController` (Tippen → Befehle), `BattleHUD`, `RingMenu` (Infotafel mit Turmwerten: `TowerStatsView`, Texte `TowerStatTexts`, UI-02; Konterreihe `MatchupStrip` aus `BattleController.matchups`, T-3; Hauptziel `MainTargetChip` aus `Tower.damageByKind` über `BattleController.mainTarget(of:)`, D-455), `WaveForecast` mit `Entry.counter` aus `EnemyConfig.strongestCounter` (T-3), `BoardLayout`, `HudLayout` (hohe Tafel oder Leiste, `statPanel`; meidet Weg und Festung über `HudLayout.Avoid`, A-2), `WaveForecast` (Wellenvorschau aus der Missionsdatei; mit mehreren Wegen je Art und Eingang, `Entrance` aus dem Kartenrand am Anfang des Wegs, A-9, D-243), `BuildZoneFocus` (Deckkraft der Bauplätze um den Finger), `PathCoverage` (Weg im Kreis, gleiche Rechnung wie `PathGeometry.coverage`), `BattleGuide` (stille Zeichen des Einstiegs, P2-8, mit `GuideMemory` in den Voreinstellungen), `BattlefieldLight` (Lichtton je Kampfplatz aus `kampfplatzlicht.json`, D-120), `GroundMarks` (gemalter Ring für Auswahl und Reichweite aus dem Streifen `mark_ring`, A-5), `PathView` (der gezeichnete Weg mit Bögen an den Ecken, bildet die Simulationsstrecke auf Ort, Richtung und Krümmung ab, A-1, D-144; die Szene hat je Weg einen, `pathViews`, und einen Pfeil je Eingang, der leuchtet, solange die nächste Welle dort wartet, A-9), `TowerCrown` (was am Turm lebt, A-5 Teil 3: `ShooterNode` und `GuardFacing` für den Schützen auf dem Wachturm, `GuardFigure` wählt ihn nach dem Volk, `CapWarp` für den Hut des Sporenturms, `TowerCrownTable` liest `turmkronen.json`; die Szene fragt Ziel und Ladung bei der Simulation ab, D-185 bis D-188; der Schütze steht über `stand`). `WorldGrounding` (Grafik 11): `FortressPlacement` rechnet Tor und Fuß der Torburg aus dem Wegende mit den Werten `festung` des Asset-Vertrags (gleiche Rechnung wie `tools/kampfplatz-3d/plan.py`, art-check hält beide gleich); `TowerNode` legt den Schatten `tower_<bild>_shadow` in die Schattenebene (Sockel und Kontaktbild entfallen seit D-196) und pflanzt den Turm mit `plant(in:)` ins Gras: ein `grass`-Knoten (`SKCropNode`, Maske `tower_<bild>_grass`) in `stand` zeigt den Ausschnitt des gemalten Kampfplatzbodens samt Schatten vor dem Fuß; Aufwerten tauscht die Maske mit (D-202). `BoardLayout.battle` hält oben den Rand der Kopfleiste frei (D-180); `BattleTopBar` zeigt Schilder (`HudPlaque`) über der Karte | Befehle erzeugen, Zustand und Ereignisse lesen | Gold, Leben oder Gegner direkt ändern (Regel 2) |
| `Battle/` Leistung (L-1) | `FrameProfile` misst jedes Bild in Phasen (Simulation, Ereignisse, Abgleich, Effekte, Oberfläche) und meldet sie als Signposts (Kategorie `Bild`, D-301); `FrameMeter`/`FrameMeterView` zeigen mit dem Schalter „Bildrate“ fps und Ruckler (D-303); `BattleSprites.preload(for:)` lädt beim Aufbau alle Bilder der Mission (D-304); `GrassBake` setzt das Gras am Turmfuß als fertiges Bild (D-308) | messen, vorladen | Zustand ändern; die Messung schreibt keine Spieldaten |
| `Battle/Fx/` | `FxDirector` spielt Effekte an Ereignissen auf eigener Uhr (Konterfunken `matchup(_:strong:)` am Ereignis `matchup`, T-3), Wucht zäher Gegner aus `BalanceConfig.toughness` über `EnemyNode.heft` (weniger Rückstoß, schwerer Sturz, D-466), dazu Treffer- und Sturzbilder (FX 02); `FxMath` rein, auch die Bildwahl je Strecke (`walkFrame`), Spur, Blickrichtung und Aufsetzen (A-1); `FxAreaBudget` rein: höchstens zwei volle Wolken je Bereich (D-181); Wolken unter den Figuren, Gold gebündelt, `occludedEnemies` misst verdeckte Gegner (D-182 bis D-184); `OutlinedText` Schrift mit Kontur als ein Bild (D-211); `FxProbe` (Leistungsprobe mit Rucklern und Ursache, D-302), `ContactSheetProbe` (Kontaktabzug, D-151), `FxStatsOverlay` nur für Messung und E2E; Bewegungen mit Schlüssel ersetzen sich über eine Fassungsnummer (D-309) | gepoolte Sprites, Tweens im Bildtakt | `SKAction`/`SKShapeNode` für flüchtige Effekte, Zustand anfassen (D-050) |
| `Audio/` | `AudioDirector` nimmt `SoundMoment`s aus Szene und Bedienung und Lagen aus den Schirmen, `SoundMap` (rein: Moment → Klang, Lage), `SoundLimiter` (rein: Stimmen und Abstand je Klang), `AudioStyle` (Mischung), `AudioEngine` (AVAudioEngine für Klänge, AVAudioPlayer für Musik, Audiositzung `.ambient`), `AudioStatsOverlay` nur für E2E | Klänge und Musik spielen, Lautstärke aus `AppSettings` | Spielzustand lesen oder ändern, Netz, Fremdbibliotheken ([Konzept](../konzepte/p2-3-ton-und-musik.md)) |
| `Spike/` | Leistungsprobe WP-01 | – | wird nach der Messung gelöscht |

### Datenfluss beim Missionsstart

```
Spielstand (SaveStore) ──▶ AppFlow: feste HeroID, Meisterschaft je Held, Fortschritt (Sterne)
                                 │
     heroes.json ──▶ HeroTable: aktive Heldenfähigkeit + Skill-Level
                                 │
     mvp-mission-01.json ──▶ BalanceConfig ── passive Volksboni + Heldenfähigkeit ──▶ BalanceConfig der Mission
                                                                          │
                       BattleModel ── Befehle ──▶ Simulation.step ──▶ Zustand + Ereignisse
                            ▲                                              │
                 BattleController (Tippen)     BattleScene, FxDirector, AudioDirector, HUD, FeedbackPlayer
                                                                          │
                                         Sieg ──▶ AppFlow trägt Sterne ein ──▶ SaveStore
```

### Einstieg ohne Erklärtext (P2-8)

```
BattleController.afterFrame ── Türme, Welle, Knopf, Pause ──▶ BattleGuide ◀──▶ GuideMemory (UserDefaults)
        ▲ tap: überspringen                                       │ shown: none / build(Zelle) / wave
        │ callNextWave: gelernt                     BattleScene ──┤──▶ FxDirector.guideTap (Hand)
FxDirector.bolt ── onCombo(Ort) ──▶ BattleScene ──▶ sparkCallout   └──▶ BattleTopBar (Pfeil am Welle-Knopf)
```

Die Zelle der Hand kommt aus `MissionMap.bestCell` im Kern, derselben Suche wie beim
Mitspieler. Ob eine Mission die Zeichen hat, entscheidet `AppFlow.showsIntro`
(erste Mission, nie gewonnen). [Konzept](../konzepte/p2-8-synergie-sichtbar.md)

### Fortsetzen nach Neustart (P2-2)

```
Hintergrund ──▶ BattleView ── Startwert, Zustand ──▶ AppFlow.suspend ── Fingerabdruck ──▶ SaveStore
App-Start  ──▶ AppFlow.restoreBattle: Knoten spielbar? Fingerabdruck gleich? problems leer?
                 ja ──▶ BattleModel(resume:) angehalten, Hinweis auf der Pausentafel
                 Regeln anders / Zustand kaputt ──▶ Mission neu, Hinweis
Ergebnis oder „Zurück“ ──▶ AppFlow verwirft die gesicherte Mission
```

### Szene

- Für jede Entität ein Knoten, verwaltet über ein Wörterbuch `ID → SKNode`
  (nur in der Darstellung; dort ist die Reihenfolge egal). Neue IDs erzeugen
  Knoten, verschwundene werden zurückgegeben (Knoten-Pool).
- Koordinaten: Simulation in Feldern, `BoardLayout` rechnet einmal in Punkte um;
  Szene, Kreismenü und Oberflächentests nutzen dieselbe Rechnung.
- **HUD-Anbindung:** `BattleController` ist `@Observable` und setzt nur geänderte
  Werte (Gold, Leben, Welle, Zustand). Nie den ganzen Zustand je Bild
  veröffentlichen (Risiko T3).
- **Bilder** kommen aus dem Atlas unter den Namen des
  [Asset-Vertrags](../art/asset-vertrag.md); fehlt ein Bild, zeichnet `BattleStyle`
  einen Platzhalter. Der Kampfplatz ist eine gemalte Lichtung aus Teilen der
  Kampagnenkarte ([Grafik 05](../konzepte/grafik-05-kampfplatz.md)).
- **Bewegung (FX 01, D-050):** Laufen aus der zurückgelegten Strecke, Treffer, Tod,
  Turmangriffe und Fähigkeiten hängen an Ereignissen. Echte Gliedmaßen kommen als
  vorgerenderte Bildfolgen aus 3D-Modellen (FX 02, D-051,
  [Konzept](../konzepte/fx-02-figuren-in-3d.md)); ohne Bildfolge bleibt das
  gemalte Standbild. Der Moorkönig spielt dazu Schild und Ruf als Folge
  (FX 03, [Konzept](../konzepte/fx-03-moorkoenig.md)): `FxDirector.raiseShield`,
  `summon` und `lowerShield` hängen an `bossShieldRaised`, `bossSummoned` und
  `bossShieldDropped`; `EnemyNode.guardFrame` hält die Schildhaltung, bis der
  Schild fällt.
- **Flieger (R2-A, D-366):** Die Node eines Fliegers steht wie jede andere auf dem
  Punkt der Regel (auf der Fluglinie), nur `EnemyNode.lift` hebt Figur, Lebensleiste und
  Schild um `BattleStyle.flyAltitude`; der Schatten bleibt am Boden. Effekte rechnen mit
  `position + lift`, Schützen zielen auf `aimPoint`. Flieger liegen eine Tiefe über allen
  Läufern derselben Ebene.
- **Lawine (R2-D, D-415):** Am Ereignis `avalancheFell` legt `FxDirector.avalanche` das
  Schneebrett (`prop_avalanche`) mitten auf die Sperre von `map.avalanche`, animiert mit
  Rutschen, Staub und Beben. Beim Laden eines Stands, in dem die Lawine schon fiel
  (`MissionMap.avalancheHasFallen`), liegt es ohne Animation da; der Zustand selbst kennt
  keine Lawine, er folgt aus der Wellennummer.
- **Stollen (R2-D Teil 2, D-424):** `EnemyNode.veil` hüllt Figur, Schatten, Aura und Leiste ein;
  `BattleScene` setzt je Bild `exposure` aus `MissionMap.visibility(route:distance:fade:)` mit
  `BattleStyle.tunnelFade`. Das Erscheinen bleibt am Knoten selbst (`alpha`), beides stört sich
  nicht. Ob ein Gegner getroffen werden kann, entscheidet allein der Kern (`Simulation.canHit`).

### Testschalter

Die App kennt Startargumente nur für Tests (`--e2e-*`, `--play`, `--fx-messung`).
Sie stellen einen Zustand her (frischer Speicher, fertiger Avatar, gehaltene erste
Welle), ändern aber keine Regel. Liste und Zweck:
[Teststrategie](testing-strategy.md#ende-zu-ende-tests-d-029).

## 6a. Grafik und Werkzeuge

Bilder entstehen außerhalb der App und werden fertig eingecheckt:
Skill `spielgrafik` (FLUX lokal, Freistellen, Atlas, Karte, Kampfplatz, Turmlicht und Grasmaske mit `turmlicht.py`, Turmschatten am Grundriss mit `turmboden.py`) für
Gemälde, `tools/figuren-3d` (FX 02) für Bildfolgen aus 3D: `trellis.py` (Modell), `figur.py` (Skelett, Comic-Look, Render), `folge.py` (Atlas), `kette.py` (alles in einem Aufruf; Knie, Standfuß und gemessene Schrittlänge nach `App/Battle/gangarten.json`, G-1), dazu `tools/figuren-2d/schnitt.py` für Figuren ohne Modell (Flügelschlag, Marsch aus dem Gemälde, D-553, D-554). `BattleSprites.frames` lädt eine Folge bis zum ersten fehlenden Bild. Die Szene schaltet Laufbilder nach `Gangarten.weg(kind)` weiter (D-551) und legt unter jeden Läufer einen Kontaktschatten (`EnemyNode.contactShadow`, D-555). Jede
Bildgruppe hat eine `ENTSTEHUNG.md` mit Herkunft; `tools/art-check` prüft Namen,
Maße und Anker in der CI. Kein Werkzeug davon landet in der App.

## 7. Mindestanforderungen [ENTSCHIEDEN D-006]

iOS 17, iPhone, Querformat. iOS 17 bringt `@Observable` und läuft auf allen
iPhones ab XS/XR. Ältere Geräte verdoppeln den Testaufwand für wenige Nutzer.
iPad: nicht gezielt, aber nicht verhindern; Kampfplatz und Menüs werden auf dem
iPad mitgeprüft (Oberflächentests).

## 8. Technische Risiken

Siehe [phase-0-analyse.md](../production/phase-0-analyse.md#technik), T1–T6.
