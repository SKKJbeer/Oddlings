# Änderungsprotokoll

Jede Auslieferung auf `main` bekommt hier einen Eintrag, neueste oben.

- **Version** = `MARKETING_VERSION` in `project.yml`. Neue Funktion oder neues
  Arbeitspaket: zweite Stelle (0.2.0 → 0.3.0). Korrektur, Doku, Werkzeug: dritte
  Stelle (0.2.0 → 0.2.1).
- **Bau** = Laufnummer von `testflight.yml`, wird beim Archivieren als
  `CURRENT_PROJECT_VERSION` gesetzt. Ein Bau zählt erst, wenn Apple ihn als VALID
  meldet. Gescheiterte Bauten stehen mit Grund dabei, weil ihre Nummer verbraucht ist.
- Ein Eintrag, der nichts an der App ändert (nur Dokumente), hebt die Version
  nicht und löst keinen Bau aus. Dort steht „Dokumente, kein Bau“ (D-023).

## 0.91.0 – 10.12.2026 (G-1: Gegner gehen auf dem Boden, Flieger schlagen mit den Flügeln)

Steffen nach Bau 112: Fledermäuse bewegen die Flügel nicht, die Gegner laufen eher schwebend als auf
der Straße. Bestandsaufnahme aller neun Gegner und Umsetzung im
[Konzept G-1](docs/konzepte/g-1-gegner-natuerlich-bewegen.md), D-550 bis D-555.

### Geändert
- **Füße auf der Straße**: Plünderer, Flitzer, Panzerbestie, Moorkönig, Moorhexe, Pilzbalg und
  Sporling sind neu gerendert, mit Knie und Standfuß. Keine Figur sinkt mehr in den Boden oder
  hebt als Ganzes ab; nur Flitzer und Sporling rennen mit kurzer Flugphase.
- **Schritt passt zur Figur**: Das Laufbild schaltet nach der gemessenen Schrittlänge weiter statt
  nach festen 0,24 Feldern. Der Fuß des Plünderers gleitet noch 36 % statt 62 % der Strecke.
- **Kontaktschatten** unter jedem Läufer.
- **Schattenflieger schlägt mit den Flügeln**, **Schildträger marschiert**: beide bewegt aus ihrem
  Gemälde, acht Bilder je Zyklus.

### Technik
- `figur.py`: Knie (`knie`, `beugen`, Richtung automatisch), Boden-Fang je Bild, Bodenpunkte nach
  `gang_walk.json`; `gang.py` rechnet die Schrittlänge, `folge.py` schreibt sie nach
  `App/Battle/gangarten.json`; `kette.py` fährt die ganze Kette.
- `tools/figuren-2d/schnitt.py` mit `art/figuren-2d/*.json`.
- App: `Gangarten` (Weg je Art), `FxStyle.framedGait` ohne Heben, `EnemyNode.contactShadow`,
  Zähler `grounded` in `fx.stats`.

### Tests
- `GangartenTests`: Einlesen, Messung je 3D-Figur, Gleiten, Takt in jeder Mission der Welt, kein
  Heben, Kontaktschatten nur am Boden. `BattleSpritesTests`: Flieger und Schildträger mit acht
  Laufbildern. `test_gang.py`: Schrittlänge aus dem Fußabdruck. `WalkE2ETests`: jeder Läufer der
  Vorführung erscheint mit Kontaktschatten.
## 0.90.0 – 10.12.2026 (Kontaktabzug schneller, Werkzeug, kein Bau)

Der Job „Simulator-Probe und Kontaktabzug“ brauchte 47 Minuten und riss auf PR-Läufern
das Limit ([Konzept](docs/konzepte/werkzeug-kontaktabzug-schnell.md), D-540 bis D-543).
Die App ändert sich nicht, deshalb bleibt `MARKETING_VERSION` und es gibt keinen Bau.

### Werkzeug
- Kontaktabzug ohne Clip: Er kam in keiner Mission an, die Aufnahme lief aber im Simulator
  weiter und füllte das Artefakt mit 4 GB. Bilder und Messung bleiben unverändert.
- Aufnahme als Skript `scripts/kontaktabzug-aufnehmen.py` mit Zeitgrenze je Bild und Dauer
  je Mission in der Zusammenfassung.
- Jede Mappe bekommt nur die Messung ihrer Mission; vorher landete die Messung der vorigen
  Mission mit in der Mappe und wurde bewertet.
- Die Bildwerkzeuge werden neben dem Bauen installiert. Kontaktabzug 24 statt 32 Minuten,
  Artefakt hochgeladen in 38 s statt bis zu 6 Minuten.

## 0.87.0 – 10.12.2026 (V-1: den ganzen Bildschirm nutzen)

Steffen sah auf dem iPhone 15 überall Ränder. Jetzt reicht jedes Bild bis an den Rand, Knöpfe und
Tafeln bleiben in der sicheren Fläche ([Konzept V-1](docs/konzepte/v-1-ganzer-bildschirm.md),
D-470 bis D-473).

### Geändert
- **Hauptmenü**: Bild und Verlauf reichen bis unter die Home-Leiste, kein brauner Streifen mehr.
- **Weltkarte**: keine dunklen Balken; das gemalte Meer geht links und rechts weiter (neues Bild
  `map_world_sea`). Die Welt bleibt ganz zu sehen. Der Kopf zeigt nur „Menü“ und die Sterne.
- **Regionskarte**: Die Karte füllt den ganzen Schirm, die Missionstafel liegt rechts als Blatt
  darüber. Beim Öffnen steht der gewählte Knoten frei, beim Antippen gleitet die Karte so weit wie
  nötig, mit dem Finger lässt sie sich ziehen. Der Wolkenflug landet genau auf diesem Bild.
  So hat Steffen es auf Karte S54 entschieden.

### Technik
- `RegionCamera` rechnet Lage, Grenzen und Gleiten der Regionskarte rein; `AppFlow.arrivalNode`
  ist die eine Stelle für den Knoten beim Betreten.
- `art/karten/welt/meer.py` erzeugt das verlängerte Meer aus dem Weltbild.

### Tests
- `FullScreenTests`: fünf iPhone-Formate, Weltkarte, jeder Knoten jeder Region, jeder Kampfplatz.
- `FullScreenE2ETests`: Kantenprüfung an Bildschirmfotos von Menü, Weltkarte und Regionskarte,
  Ziehen bis zum Moorkönig; alle Knoten-Taps laufen über `E2EApp.tapNode`.
- art-check: Meer ohne Naht und ohne Wolke.

### CI (D-474)
- UI-Shards bauen die Tests, während der Simulator hochfährt, statt nacheinander; die App startet
  vor dem ersten Fall einmal kalt, und `scripts/simulator-ruhe.py` wartet höchstens 3 min auf
  ruhige Last. Anlass: ein Fall verlor bei Last 500 bis 700 die Verbindung zur App.

## 0.86.0 – 10.12.2026 (UI-Tests ohne Zufallsausfälle)

Seit iOS 27 fiel in fast jedem CI-Lauf ein anderer Oberflächentest aus
([Konzept](docs/konzepte/werkzeug-ui-tests-stabil.md), D-510 bis D-519). Bau 111 VALID.

### Geändert
- **Ton startet im Hintergrund**: Die Tonmaschine aktiviert die Audiositzung und lädt die
  Klänge nicht mehr auf dem Hauptfaden. iOS 27 meldete dort Hängegefahr, und die App war in
  den ersten Sekunden nach dem Start nicht bedienbar. Klänge kommen ab dem Moment, in dem
  die Maschine steht, bestellte Musik beginnt dann.

### Werkzeug
- Jede UI-Testklasse erbt von `E2ETestCase`: Die App endet nach jedem Test, statt mit
  laufender Mission in den nächsten zu gehen; `tapWhenReady` steht allen Tests zur Verfügung.
- CI fährt den Simulator vor den UI-Tests hoch, misst während der Tests Last und App-CPU und
  schreibt die langsamsten Fälle und jeden Ausfall mit Art (Infrastruktur/Prüfung) in die
  Zusammenfassung.
- Regeln: keine UI-Testklasse direkt auf `XCTestCase`, kein Wiederholen roter Tests.
- Leistungsprobe im Simulator: das erste Bild der Szene (Vorladen, im Simulator mehrere
  Sekunden) zählt zum Anlauf statt zur Messung (D-516).
- Jeder UI-Fall hat eine Zeitgrenze von 4 Minuten: ein Hänger wird ein roter Fall mit
  Spindump, statt den ganzen Shard ohne Bericht abbrechen zu lassen (D-517).
- Nach Bau 111 (Werkzeug, kein Bau): Die CI prüft vor dem Kontaktabzug, ob der Simulator
  noch läuft, meldet einen Absturz als Warnung und fährt ihn wieder hoch (D-518). Der Bericht
  der UI-Shards nennt einen Stillstand des Läufers (Lücke in der Lastprobe über 60 s, D-519).

## 0.84.2 – 09.12.2026 (T-5: weniger Masse, trotzdem Tempo) · Bau 110 VALID

Steffen: weniger Masse, Schwierigkeit nie über mehr Gegner, und trotzdem ein cooles, schnelles
Spielgefühl ([Konzept T-5](docs/konzepte/t-5-schwer-und-taktisch.md#0842-weniger-masse-trotzdem-tempo-d-464-bis-d-467),
D-464 bis D-467). Bau 110 VALID (mit 0.84.1).

### Geändert
- **Mission 2** beginnt wieder mit 4, 6 und 5 Plünderern statt 6, 8 und 6; die Gegner der ersten
  drei Wellen sind dafür zäher.
- **Weniger Plünderer im Finale** von Mission 1, 3, N1 und N2, jeder zäher; nirgends mehr als
  25 Gegner gleichzeitig.
- **Schnellerer Einstieg**: die erste Welle kommt nach 20 statt 25 Sekunden, in Mission 6b nach 10.
- **Wucht**: zähe Gegner wanken bei Treffern weniger und fallen schwer, mit größerer Wolke, Staub
  und kurzem Beben (nicht bei „Bewegung reduzieren“).
- Feinabstimmung nach den Kerntests: N2 späte Wellen und 2-3 etwas leichter, M2-Veteran etwas
  leichter.

### Balance-Labor
- Mehr als 25 Gegner gleichzeitig (M7 40) ist **rot** und hält die CI auf.
- Neu gemessen: Leerlauf, längste Pause ohne Gegner, erster Treffer (Warnungen).
- „Von allem etwas“ muss erst ab Mission 4 verlieren (Karte S57, Empfehlung).
- Die Kerntests spielen wie die App mit Volk und Startheld statt mit Talenten und Ausrüstung.

## 0.84.1 – 09.12.2026 (T-5: Labor misst Taktik, Mission 2 und 3 schwerer) · Bau 110 VALID

Steffen nach Bau 108: Mission 2 zu leicht (Karte S55 „Anfang und Ganzes schwerer“), das Spiel soll
schwierig und taktisch sein, und das Labor soll genau das in jeder CI prüfen
([Konzept T-5](docs/konzepte/t-5-schwer-und-taktisch.md), D-456 bis D-463). Bau 110 VALID (mit 0.84.2; der eigene TestFlight-Lauf brach mangels Läufer ab).

### Geändert
- **Mission 2** schwerer: mehr Plünderer in den Wellen 1 bis 3 (6, 8, 6 statt 4, 6, 5), alle
  Gegner ×1,08 Leben. **Mission 3**: Wellen 1 und 2 zäher (×1,12 und ×1,05).
- **Ziele der Siegquote** nach Karte S56 „etwa jedes zweite Mal“: M2 60 %, M3 55 %, M4 bis M6
  45 %, M7 35 %, N1 50 %; mit vollem Helden höchstens 85 % (D-460).

### Neu (Balance-Labor)
- Das Labor spielt **wie die App**: Volksbonus und Heldenfähigkeit mit Meisterschaft über
  `BattleSetup`, keine Talente und keine Ausrüstung mehr, die seit der Heldenliste im Kampf
  nicht wirken (D-456).
- **Bots**: „Masse“ baut von allem etwas reihum; der Menschenbot spielt zusätzlich mit vollem
  Helden (alle Fertigkeiten V); Monokultur jetzt auch mit der Wache (D-457).
- **Kennzahlen**: Masse verliert ab M2 (rot), Denkprämie bester Mix gegen Masse, Frühreserve der
  Wellen 1 bis 3, Decke für den Zufallsbot, Menschenbot im Band statt nur Untergrenze, Decke für
  den erfahrenen Spieler (Warnungen bis zum Spieltest, D-458 bis D-462).
- **Befund**: In M2, M3 und N1 gewinnt „von allem etwas“ noch (M2: Masse 1,64 gegen bester Mix
  1,20); ab M4 liegt überlegtes Bauen 0,5 bis 1,4 Reserve vorn. Die sechs Masse-Befunde stehen
  als bekannt in `labor.json`, 0.84.2 stimmt Region 1 danach ab.

### Technik
- Kern: `BattleSetup` (neu), `HeroDefinition.mastered`, `HeroTable.unlocked(race:stars:)`.
- App: `AppFlow.battleMission` ruft `BattleSetup`.
- Labor: `FirstPlay.Profile`, `Lab.massOrder`, `Simulation.earlyReserve(_:waves:)`, `play(untilWave:)`,
  `targets.tactics`, Bericht mit Spalten „mit vollem Helden“, „Masse“ und „Frühreserve“.
- Tests: `TacticsLabTests` (7 neu), `LabTests.runIsDeterministic` mit den neuen Bots; 558 Kerntests.

## 0.82.2 – 09.12.2026 (Hauptziel in der Kampfbilanz) · Bau 108 VALID

Letzter Teil von T-3 ([Nachtrag](docs/konzepte/t-3-lesbarkeit.md)). Bau folgt.

### Neu
- **Turmtafel**: Hinter der Kampfbilanz steht die Gegnerart, die der Turm am meisten getroffen
  hat, mit ihrem Anteil am Schaden. Grüner Ring: Der Turm ist gegen sie stark, grauer Ring:
  schwach. VoiceOver: „62 % des Schadens gegen Plünderer, stark“ (D-455).

### Technik
- Kern: `Tower.damageByKind` (`[KindDamage]`, alte Spielstände lesbar), `Tower.mainTarget`.
- App: `MainTargetChip`, `BattleController.mainTarget(of:)`, `TowerStatTexts.mainTarget`/`percent`.
- Tests: `TowerTallyTests.tallyByKind`, Rundreise mit Bilanz je Art, `MatchupAppTests.testTallyNamesTheMainTarget`; AppTests 356.

## 0.82.1 – 09.12.2026 (Wache entlasten über die Gegner, Karte S53) · Bau 108 VALID

Steffens Antwort auf Karte S53: Die Werte des Wachturms bleiben, die Gegner und das Umfeld sollen
ihn ausbremsen. Bau folgt.

### Geändert
- **M5b bis M7**: Ein Teil der Panzerbestien wird zu Plünderer-Trupps. Gegen Plünderer ist die
  Wache schwach (×0,5) und der Blitz stark, also muss der Blitz mitarbeiten. Reine Panzerwellen
  bleiben. In M7 werden auch Flitzer zu Plünderern (D-454).
- **Plünderer sind dort zäher** (140 Leben in M5b und M6a, 180 in M6b und M7, statt 70) und kommen
  dafür seltener, mit derselben Beute je Leben. Das hält die Zahl der Gegner unter der Grenze
  aus S50: M5b 101 statt 114, M6a 159 statt 173, M7 131 statt 150, M6b bleibt bei 133.
- Gemessen im Labor: Die Wache macht in der besten Bauweise 56 bis 63 % des Schadens statt
  72 bis 86 % (M6a mit Elfen 77 % statt 80 %). Der Menschenbot gewinnt M6a und M6b zu 67 % statt 25 %.
- „Mix mit freier Wahl“ nimmt in M6a das Moorherz statt der Fäulnis. Gegen die Plünderer-Trupps
  bremst es mehr, als die Fäulnis an Schaden bringt.

### Tests
- `MissionSixTests`: In M6b muss „Mix nach Kontern, Blitz vorn“ gewinnen, die wachlastige
  Kombination darf verlieren. `MissionFiveBTests`: Falkenhorst vor reiner Wache um 0,1 statt 0,2.

## 0.82.0 – 09.12.2026 (T-3: Konter lesbar) · Bau 108 VALID

Dritter Schritt des Rebalancings ([Konzept T-3](docs/konzepte/t-3-lesbarkeit.md)). Bau folgt.

### Neu
- **Wellenzettel**: Am Bild jeder Gegnerart steht der Turm, der gegen sie stark ist, klein im
  goldenen Ring. VoiceOver liest „8 Plünderer (Blitzturm stark)“ (D-451).
- **Turmtafel**: In der Titelzeile stehen die Gegner der Mission, gegen die der Turm stark ist
  (grün gerahmt), und die, gegen die er nichts ausrichtet (grau, durchgestrichen) (D-452).
- **Treffer**: Ein starker Treffer funkelt golden und klingt hell, ein schwacher grau und dumpf,
  gedrosselt je Gegner wie Panzerung und Schild (D-453).

### Technik
- Kern: `EnemyConfig.strongestCounter(among:)`.
- App: `WaveForecast.Entry.counter`, `CounterBadge`, `MatchupStrip`, `BattleController.matchups(for:specialization:)`,
  `FxDirector.matchup(_:strong:)` mit Zählern `strongHits`/`weakHits`, `SoundMoment.strongHit`/`weakHit`.
- Tests: `MatchupTests.strongestCounter`, `MatchupAppTests` (6), E2E in `HUDE2ETests` und
  `TablesE2ETests`. AppTests 349 → 355.

## 0.81.0 – 08.12.2026 (T-2: Region 1 taktisch statt Masse) · Bau 108 VALID

Zweiter Schritt des Rebalancings ([Konzept T §9a](docs/konzepte/t-taktik-statt-masse.md)). Bau folgt.

- **Weniger Gegner, dichtere Trupps:** M1 bis M7, N1 und N2 schicken 109 bis 173 statt 218
  bis 429 Gegner; Leben je Welle und Gold gleichen aus. Plünderer laufen im Trupp (D-440, D-448).
- **Konter in allen Missionen von Region 1:** Blitz stark gegen Plünderer, Wache gegen Flitzer
  und Moorhexe, Panzerbestie immun gegen Blitz, Pilzbalg immun gegen Sporen, Sporlinge immun
  gegen Bolzen; der Falkenhorst durchschlägt Rüstung (D-441, D-448, D-449).
- **Zielregel:** Ein Turm zielt nie auf einen Gegner, gegen den er immun ist; der Kettenblitz
  springt über ihn hinweg (D-446).
- **Mission 1** beginnt mit zwei leichten Wellen; Mission 7 bringt mehr Pilzbälge.
- Neue Bauweisen „Mix nach Kontern“ für Labor und Vorführung in M4 bis M7 und N1.
- Labor: Warnungen für Masse (`masse`) und einseitigen Schaden (`schaden`), die alten bekannten
  Befunde aus M1 sind behoben (D-450).
- Tests: Missions- und Balancetests sagen das neue Design (keine Monokultur gewinnt, auch der
  Wachturm nicht), Grenzen für Fähigkeit und Volk 0,2 (D-447), neue `MatchupTests` und
  `LabTests` zur Zielregel und den Warnungen.

## 0.80.1 – 08.12.2026 (R2-D Teil 3: Mission 2-6a „Eisbruch“) · Bau 107 VALID

### Neu
- **Mission 2-6a „Eisbruch“**: Der Weg aus dem Westen gabelt sich am Gletscherabbruch. Der kurze Ast
  fällt durch den Eisbruch und läuft unten zum Tor, der Umweg bleibt oben am Grat. Ab Welle 3 kommen
  Läufer zusätzlich aus einer Schlucht im Süden, der Zettel sagt „von Süden“. In Welle 6 sperrt die
  Lawine den kurzen Ast, der Süden bleibt offen. Schattenflieger und Schildträger kommen mehrmals in
  derselben Welle (D-430 bis D-433).

### Technik
- Keine neue Regel im Kern. `mission-2-6a.json`, Knoten 2-6a in `region-02.json`. Labor:
  Zielreserve 1,20, Menschenbot 0,5, jede Monokultur verliert (D-434).
- Kampfplatz `map_mission26a_ground`, Ort `tools/kampfplatz-3d/orte/mission-2-6a.json`, Licht.
- Tests: `IceFallTests` (6), `IceFallAppTests` (3), E2E `IceFallE2ETests` (Zettel nennt den Süden,
  danach die Lawine).

## 0.80.0 – 08.12.2026 (T-1: Konter als Regel, Labor misst Masse) · Bau 106 VALID

Erster Schritt des Rebalancings „Taktik statt Masse“ ([Konzept T](docs/konzepte/t-taktik-statt-masse.md)).
Im Spiel ändert sich noch nichts: Keine Missionsdatei setzt einen Konterfaktor. Die Werte und
weniger Gegner kommen mit T-2 (Region 1) und T-4 (Region 2).

### Neu
- **Konter (Schere, Stein, Papier)**: Jeder Gegner kann je Turm oder Spezialisierung einen Faktor
  tragen, stark ×1,5, schwach ×0,5, **immun ×0** (D-441). Der Faktor wirkt vor Schild und Rüstung,
  ein immuner Gegner nimmt keinen Schaden und, beim Sporenturm, keine Bremse.
- **Fairness**: Jeder Bodengegner einer Welle muss von mindestens zwei Kampftürmen getroffen
  werden, sonst lädt die Mission nicht (`needsTwoAnswers`). Flieger haben mit Absicht nur die
  Wachturm-Linie (D-442).
- **Labor**: Der Bericht zeigt je Bauweise, wie viele Gegner höchstens gleichzeitig lebten und
  welchen Anteil am Schaden Wach-, Blitz- und Sporenturm hatten (D-444).

### Technik
- Kern: `EnemyConfig.towerFactors` und `factor(against:specialization:)`,
  `TowerConfig.piercesArmor`, `SpecializationConfig.hitsAir`/`piercesArmor`,
  `Simulation.matchup(of:against:)`, Ereignis `matchup(id:strong:)` nach `enemyDamaged`,
  `TowerMatchups` (stark, schwach, immun je Turm für Tafel und Wellenzettel),
  Prüfungen `unknownMatchup`, `matchupOutOfRange`, `needsTwoAnswers`.
- Labor: `BotRun.maxAlive`, `damageShare`; Spalten im Bericht.
- App: Ereignis `matchup` angeschlossen (Bild und Klang folgen mit T-3).
- Tests: `MatchupTests` (13), Labortest für Masse und Anteile.
- E2E: `E2EApp` wartet vor jedem Start, bis eine alte Instanz beendet ist, und nach dem Start
  auf den Prozess; Neustarts im Test über `quit()`. Behebt die Simulator-Aussetzer „Failed to
  terminate“ und „does not have a process ID“ in UI-Shard 1, die auch `main` trafen.

## 0.72.1 – 08.12.2026 (R2-D Teil 2: Mission 2-5b „Tiefenhalle“ mit Stollen)

### Neu
- **Stollen**: Ein Stück des Wegs führt durch den Berg. Dort ist kein Gegner zu sehen und nicht zu
  treffen: kein Turm zielt hinein, die Kette springt nicht hinein, Sporen, Einschläge und Steinregen
  erreichen niemanden. Eine Bremse läuft im Berg weiter, ein Schildträger im Berg deckt niemanden
  (D-420 bis D-423).
- Gegner verblassen am Mundloch über ein halbes Feld und tauchen am anderen Ende wieder auf, mit
  Schatten und Lebensleiste (D-424).
- **Mission 2-5b „Tiefenhalle“**: Der Weg kommt links oben herein, verschwindet nach drei Feldern
  durch ein Mundloch mit Balkenrahmen im Felsrücken, kommt rechts wieder heraus und biegt hinab zum
  Tor. Fünf Inseln, keine über dem Berg; Tafel und Knoten sagen „Neu: Stollen“ (D-426, D-427).
  Wachtürme, die nur den Berg sehen, erlegen nichts (D-429).

### Technik
- Kern: `MapConfig.tunnels` (`TunnelConfig { path, from, to }`), `TerrainConfig.tunnel`
  (`minLength`, `entrySpace`, `exitSpace`), `MissionMap.isHidden(route:distance:)` und
  `visibility(route:distance:fade:)`, `Simulation.isHidden`, `canHit` schließt den Berg aus,
  `PathGeometry.slice(from:to:)`, Abdeckung nur über sichtbare Wegstücke, vier neue Prüfungen.
  `mission-2-5b.json`, Labor: Zielreserve 1,22, Menschenbot 0,5, jede Monokultur verliert (D-428).
- App: `EnemyNode.veil` hüllt alle Teile der Figur ein, `exposure` blendet sie aus, ohne das
  Erscheinen zu stören; `scene.art` zählt `imberg` und `imbergbisher`.
- Werkzeug: `plan.py` legt über einen Stollen Felsrücken und zwei Mundlöcher und lässt den Weg darunter
  weg, `diorama.py` kennt `mundloch` und gespiegelte Höhlen. Kampfplatz `map_mission25b_ground`.
- Tests: `TunnelTests` (13 Regeln), `DeepHallTests` (5), `TunnelAppTests` (4),
  E2E `TunnelE2ETests` (Läufer verschwinden im Berg).

## 0.72.0 – 08.12.2026 (R2-D Teil 1: Mission 2-5a „Gletscherweg“ mit Lawine) · Bau 104 VALID

### Neu
- **Lawine**: Mission 2-5a hat eine Gabelung. Bis Welle 6 nehmen Bodengegner den kurzen Weg übers
  Eisfeld, zu Beginn von Welle 7 geht ein Schneebrett nieder und sperrt ihn. Wer noch vor der Gabel
  ist und alle, die noch kommen, nehmen den Umweg unter dem Hang; wer schon hinter der Gabel ist,
  läuft weiter. Flieger merken nichts (D-410 bis D-413).
- Der Zettel der Wellenvorschau sagt in Welle 7 „Lawine!“, über der Wellenleiste steht dazu ein
  Schild (D-414). Das Schneebrett rutscht vom Hang auf den Weg, mit Staub, Beben, tiefem Grollen
  und kräftigem Ruck (D-415).
- **Mission 2-5a „Gletscherweg“**: Eisfeld mit Gletscherspalten, Weggabel nach dem Eingang, der
  Umweg läuft lang unter dem Hang zum Tor. Tafel und Knoten sagen „Neu: Lawine“ (D-416, D-417).
  Wer nur für den kurzen Weg baut, verliert nach der Lawine fast alle Treffer (D-419).

### Technik
- Kern: `MapConfig.avalanche` (`AvalancheConfig { path, detour, wave, rect }`),
  `TerrainConfig.avalanche` (`forkSlack`), `MissionMap.avalancheFork` und
  `avalancheHasFallen(waveIndex:)`, Ereignis `avalancheFell(rerouted:)` direkt nach `waveStarted`,
  sechs neue Prüfungen (Gabel, Lage der Sperre, Umweg frei, Welle, keine Gruppe auf dem gesperrten
  Weg). `mission-2-5a.json`, Labor: Zielreserve 1,22, Menschenbot 0,5, jede Monokultur verliert (D-418).
- App: `FxDirector.avalanche` (Schneebrett, beim Laden ohne Animation), Klang `.avalanche`,
  Ruck `.heavy`, Vorschau und Schild, `--e2e-ab-welle` verschiebt die Lawinenwelle mit.
- Tests: `AvalancheTests` (12 Regeln), `GlacierPathTests` (5), `AvalancheAppTests` (4),
  E2E `AvalancheE2ETests` (Vorschau nennt die Lawine, Effektzähler `avalanches`).
- Auslieferung: `scripts/apple.py` sieht nach einem 409 beim Anlegen der Gruppe „Team“ noch einmal
  nach, statt den Lauf rot zu machen. Bau 103 war VALID, der Lauf scheiterte nur daran.

## 0.71.0 – 08.12.2026 (R2-C: Schildträger und Mission 2-4 „Runentor“) · Bau 103 VALID

### Neu
- **Schildträger**: ein gedrungener Eiskobold mit einem Schild aus Gletschereis. Was ihn von vorn
  trifft (bis 60° zur Laufrichtung), macht nur ein Viertel Schaden; von der Seite und von hinten
  trifft es voll. Wer bis ein Feld dicht hinter ihm läuft, ist von vorn mitgeschützt, Flieger nie
  (D-390 bis D-392). Der Kettenblitz springt hinter den Schild, der Steinregen kommt von oben
  (D-393). Am Schild sprühen Funken, dazu ein heller Klang (D-396).
- **Mission 2-4 „Runentor“**: Der Weg fällt in einen Kessel, läuft lang unter der Hangkante entlang
  und biegt auf das Torfeld. Schildträger gehen ab Welle 3 vorn, Plünderer dicht dahinter; Flieger
  und Schneewehe kennt man schon (D-395). Tafel und Knoten sagen „Neu: Schildträger“ (D-397).
- Diorama „Runentor“ im Winterlicht.

### Technik
- Kern: `EnemyKind.shieldBearer`, `ShieldConfig { frontArc, frontScale, coverRange }`,
  `PathGeometry.direction(at:)`, `Simulation.shieldScale(for:in:from:)` mit Quelle je Treffer,
  Ereignis `shieldDeflected(id:)`, Prüfungen für Winkel, Anteil, Deckung und Schild an Fliegern.
  Schild vor Rüstung vor Verwundbarkeit (D-394). `mission-2-4.json`, Labor: Zielreserve 1,24,
  Menschenbot 0,5, jede Monokultur verliert (D-398).
- App: Funken am Schild (gedrosselt, `FxDirector.deflect`), Klang `.deflected`, Texte, Licht 2-4,
  Standbild `enemy_shieldBearer` (D-399).
- Tests: `ShieldBearerTests` (13 Regeln), `RunegateTests`, `ShieldBearerAppTests` (4),
  E2E `ShieldBearerE2ETests` (Wachtürme am Eingang, Effektzähler `deflects`).

## 0.70.2 – 08.12.2026 (R2-B Teil 3: Mission 2-3 „Frostwehr“) · Bau 102 VALID

### Neu
- **Mission 2-3 „Frostwehr“**: Der Weg kommt oben herein, biegt zweimal und läuft über einen
  verschneiten Sattel zum Tor. Schattenflieger kommen ab Welle 2 in jeder zweiten Welle (D-382).
- **Schneewehe**: Wo frischer Schnee über dem Weg liegt, laufen Bodengegner langsamer (× 0,85).
  Flieger merken nichts davon (D-383).
- **Klippe**: Ein Turm auf der Klippe reicht am Boden weiter wie auf der Anhöhe und gegen Flieger
  noch weiter. Die Tafel sagt „Reichweite · Klippe“ (D-384, D-386). Tafel und Knoten sagen
  „Neu: Schneewehe und Klippe“ (D-387).
- Diorama mit Felsklippe, Felszacken auf ihrer Kante und einer Schneewehe über dem Weg.

### Technik
- Kern: `MapConfig.snowdrifts`, `TerrainConfig.snowdrift` und `.cliff`, Inselart `cliff`,
  `Simulation.airRange(of:)` (Luftreichweite auf der Klippe), Prüfungen für Wehe ohne Weg, zu große
  Klippe und Luftreichweite unter der Bodenreichweite. `mission-2-3.json`, Labor: Zielreserve 1,26,
  Menschenbot 0,5, jede Monokultur verliert (D-388).
- App: `BattleController.terrainName(_:)` ersetzt `isRaised` und nennt Anhöhe oder Klippe.
- Tests: `SnowAndCliffTests`, `FrostWeirTests`, App-Test für die Tafel auf der Klippe, E2E
  `FrostWeirE2ETests` (Wachturm auf die Klippe, Tafel nennt sie in Vorschau und nach dem Bau).
- Werkzeug: `plan.py` und `diorama.py` kennen `cliff` und `snowdrifts` (D-389).

## 0.70.1 – 07.12.2026 (R2-B Teil 2: Mission 2-2 „Krähenschlucht“) · Bau 101 VALID

### Neu
- **Mission 2-2 „Krähenschlucht“**: Eine tiefe Felsschlucht teilt den Kampfplatz. Der Weg läuft an
  ihrer Westkante hinab, quert sie unten auf einer Seilbrücke und steigt an der Ostkante zum Tor.
  In der Schlucht wird nicht gebaut (D-375, D-377).
- **Erste Schattenflieger im Spiel**: Ab Welle 3 ziehen sie auf einer geraden Fluglinie über die
  Schlucht zum Tor, erst allein, dann mit den Läufern. Die Fluglinie kreuzt den Weg dreimal, an
  jeder Kreuzung liegt eine Insel. Wach- und Blitzturm treffen sie, der Sporenturm nicht
  (D-376, D-378, D-379). Tafel und Knoten sagen „Neu: Schattenflieger“ (D-381).
- Diorama mit Schlucht, Felskanten, Nebel in der Tiefe und Seilbrücke, kühles Winterlicht.

### Technik
- Kern: `mission-2-2.json` (eine Boden-, eine Fluglinie), `CampaignNovelty.flyers`, Region 2 öffnet
  2-2 nach 2-1. Labor: Zielreserve 1,28, Menschenbot 0,5; jede Monokultur verliert (D-380).
- Tests: `CrowGorgeTests` (Wege, Kreuzungen neben Inseln, keine Insel in der Schlucht, Flieger ab
  Welle 3, Sporenturm allein verliert), App-Tests für das Öffnen von 2-2 und Bodenbild und Licht
  jeder gebauten Mission, E2E `FlyerE2ETests`: Flieger erscheinen über der Schlucht und
  Wachtürme treffen sie (Effektzähler `airHits`, Szene meldet `flieger=`).
- Werkzeug: `plan.py` kennt `schluchten` (kein Bauland, Felsrand, Brücke über jedes Wegstück, das
  die Schlucht quert), `diorama.py` baut die `bruecke` aus Planken, Pfosten und Seilen.

## 0.70.0 – 07.12.2026 (R2-B Teil 1: Eisengipfel und Mission 2-1 „Passfuß“) · Bau 100 VALID

### Neu
- **Region 2 Eisengipfel** ist betretbar: Nach dem Moorkönig fliegt man von der Weltkarte hinein und
  landet auf der gemalten Regionskarte mit Kiefern, Felsen, Gletscher und Eistor. Alle neun
  Hauptknoten stehen auf der Karte, gebaut ist 2-1, der Rest zeigt „in Arbeit“ (D-367 bis D-369).
- **Mission 2-1 „Passfuß“**: Der Weg quert den verschneiten Hang in vier Hangstücken mit drei
  Haarnadelkehren. Jede Insel am Hang sieht zwei Hangstücke; die Tafel sagt „Neu: Kehren am Hang“.
  Zehn Wellen mit der Mischung aus Region 1, viele Flitzer in lockeren Reihen (D-370).
- **Winter im Diorama**: Schnee, Fels, verschneite Kiefern, kühles Winterlicht, die Torburg
  im Schnee (`map.fortressSkin`, Bild `fortress_snow`), die Höhle unten am Wegeingang (D-372).
- Die **Weltkarte** zeigt den Eisengipfel als Teil der Insel: Sein Rand endet an der Küste, die
  gemalten Wolken liegen darüber (D-373).
- Der Kopf der Regionskarte nennt die Region („Region 2 · Eisengipfel“) und zählt nur ihre Sterne
  (D-374). Im Knoten steht nur die Mission („1“, „5A“), D-368.

### Technik
- Kern: `CampaignConfig.world()` lädt alle Regionen aus `world.json`; `[CampaignConfig].node(_:)`,
  `campaign(containing:)`, `maximumStars`; Spielstand, Ausrüstung und Helden prüfen gegen die ganze
  Welt. `CampaignNovelty.serpentine`.
- App: `AppFlow.campaigns`, die aktive Region folgt dem gewählten Knoten; `isPlayable` verlangt eine
  betretbare Region; `CampaignStyle.mapImage(for:)`.
- Labor spielt die Welt: vor 2-1 ist Region 1 mit drei Sternen gewonnen; die beste Bauweise gewinnt
  2-1 auch ohne Fortschritt (D-371).
- Werkzeug: `diorama.py` kann `kiefer` und dreht die Höhle zum Eingang, `plan.py` erkennt einen
  Eingang unten oder oben, `regionscollage.py` nimmt einen Satz (`SATZ=`), Region 1 bleibt Bild für
  Bild gleich; `weltkarte.py` lässt Meer und Wolken stehen.

### Tests
- Kern `RegionTwoTests` (10), `WorldTests` angepasst; alle Kerntests grün.
- art-check: Höhle am Wegeingang, Schneeboden (Inselmitte Schnee, Weg Kies), Region 2 im Weltbild.
- App `RegionTwoAppTests` (5): 334 App-Unit-Tests. E2E `testEnterEisengipfelAndStartPassFoot`
  (Shard 1: 31).

## 0.69.1 – 07.12.2026 (Werkzeug: Xcode 27 und iOS-27-SDK) · Bau 98 VALID

### Technik
- Alle macOS-Abläufe (CI und TestFlight) laufen auf dem GitHub-Bild `xcode-27`. Anlass: Apple
  meldete zu Bau 97 ITMS-90725 (gebaut mit dem iOS-26.2-SDK, ab April 2027 ist das iOS-27-SDK
  Pflicht).
- `scripts/xcode-waehlen.sh` prüft das iOS-SDK statt der Xcode-Nummer (Xcode 26.3 brachte SDK 26.2)
  und verlangt mindestens 27; `scripts/regeln-pruefen.sh` hält Bild, Grenze und Aufruf fest.
- Die CI wählt den Simulator an einer Stelle (`scripts/simulator-waehlen.py`): das neueste
  gewöhnliche iPhone, nie das neue „iPhone Duo“ mit zwei Bildschirmen, an dem das
  Bildschirmfoto im Probelauf scheiterte.
- Kontaktabzug: Hängt die Videoaufnahme im Simulator, fehlt nur der Clip (Warnung), der Lauf
  bleibt grün; Bilder und Messungen sind weiter Pflicht.
- Deployment-Target bleibt iOS 17.0. Am Spiel ändert sich nichts (D-400 bis D-404,
  [Konzept](docs/konzepte/werkzeug-ios-27-sdk.md)).
- Bau: folgt.

## 0.69.0 – 07.12.2026 (R2-A: Schattenflieger) · Bau 97 VALID

### Neu
- **Schattenflieger**, der erste Gegner, der nicht auf dem Weg läuft: ein Fledermaus-Kobold mit
  Laterne, der eine eigene Fluglinie zur Festung nimmt. Er schwebt 0,9 Felder über seinem Schatten
  und über allen Läufern, ein heller Flügelschlag kündigt ihn an. Eingesetzt wird er ab Mission 2-2
  (R2-B); Region 1 bleibt unverändert.
- **Luftabwehr**: Nur Türme mit `hitsAir` treffen Flieger (Wach- und Blitzturm in Region 2), Aufwertung
  und Spezialisierung erben es. Sporen, Steinregen, Mondmal, Mauer und Furt wirken nicht auf Flieger,
  der Heiler heilt sie. Der Kettenblitz springt zwischen Boden und Luft (D-360 bis D-366,
  [Konzept](docs/konzepte/r2-a-schattenflieger.md)).

### Technik
- Kern: `map.airPaths` (gezählt hinter den Bodenwegen), `EnemyConfig.flying`, `TowerConfig.hitsAir`,
  `MissionMap.groundRouteCount`, eine Stelle `Simulation.canHit`. Prüfung beim Laden: `flyerOnGround`,
  `walkerInAir`, `noAirDefense`, `flyerCannotSplitOrLead`. Bot und Labor zählen Fluglinien nur für Türme,
  die sie treffen (D-365).
- App: `EnemyNode.lift` und `aimPoint`, Schatten blass am Boden, kein Staub; Klang `flyerArrived` aus
  dem Sporenpuls, höher gestimmt (D-082).

### Tests
- Kern `FlyerTests` (13, davon eine Laborprobe: sechs Sporentürme verlieren, sechs Wachtürme gewinnen),
  alle Prüfregeln einmal rot gesehen; die übrigen 467 Kerntests unverändert grün.
- App `FlyerAppTests` (4), `SoundMapTests` (+1): 329 App-Unit-Tests. E2E folgt mit der ersten Mission,
  die Flieger schickt (R2-B).

## 0.68.0 – 06.12.2026 (W-1: Weltkarte) · Bau 96 VALID

### Neu
- **Weltkarte**: „Spielen“ führt auf eine große gemalte Welt mit fünf Regionen (Flüsterwald,
  Eisengipfel, Sturmklamm, Glutschlund, Mondsee), verbunden durch eine goldene Straße. Die
  Kopfzeile zeigt die Sterne der ganzen Welt.
- **Wolkenflug mit Match-Cut** (D-350): Ein Tipp auf den Flüsterwald fliegt in 1,6 s durch die
  Wolken und landet ohne Schnitt auf der Regionskarte, die Knoten fallen gestaffelt ein. „Welt“ auf
  der Regionskarte fliegt in 1,1 s hinaus. Ein Tipp während des Flugs überspringt ihn.
- **Gesperrte Regionen** liegen entsättigt unter Wolken. Ein Tipp rüttelt kurz und öffnet eine Tafel
  mit Boss und dem Satz, was die Region öffnet. Kein Kaufknopf (D-351).
- **Aufreißen**: Nach dem Sieg über den Moorkönig führt „zurück“ auf die Welt, die Straße wächst,
  die Wolken über dem Eisengipfel reißen auf, „Neue Region“ erscheint. Genau einmal, auch nach
  Neustart (D-356). Bis R2-A steht dort „bald“.
- Klänge für Einflug, Sperre und Aufreißen aus vorhandenen Klängen, tiefer gestimmt (D-358).
- „Bewegung reduzieren“: Überblendung statt Flug (D-359). VoiceOver liest jede Region mit Zustand.

### Technik
- Kern: `WorldConfig` aus `Campaign/world.json` mit Prüfung beim Laden (`WorldIssue`, zwölf Regeln),
  Zustand je Region aus dem vorhandenen Fortschritt, kein neues Spielstand-Schema (D-355).
- App: `App/World/` (`WorldMapView`, `WorldFlight`, `WorldMemory`, `WorldTexts`, `WorldStyle`),
  Schirm `.world` in `AppFlow`.
- Bild: Weltbild 2732×1708 als Collage mit eingesetzter Regionskarte, drei freigestellte Wolken (D-357,
  [Entstehung](art/karten/welt/ENTSTEHUNG.md)).

### Tests
- Kern `WorldTests` (12), App `WorldMapTests` (13) und `SoundMapTests` (+1), E2E `WorldE2ETests` (3),
  `art-check` Klasse `Weltkarte` (2). Vorhandene E2E-Tests gehen über die Welt in die Region.

Konzept: [W-1](docs/konzepte/w-1-weltkarte.md). Bau folgt.

## 0.67.0 – 06.12.2026 (L-1: Flüssig spielen) · Bau 95 VALID

### Behoben
- Ruckler beim ersten Auftritt einer Gegnerart: Alle Bilder einer Mission (Gegner samt
  Boss-Gefolge und Sporlingen, Türme, Spezialisierungen, Schützen, Torburg, Effekte) liegen
  vor der ersten Welle auf der Grafikkarte (D-304). Vorher lud SpriteKit sie mitten in der
  Welle, beim Moorkönig 90 Bilder auf einmal.
- Ruckler zur letzten Welle und am Ende: Die Musik für Schlusswelle, Sieg und Niederlage
  wird beim Start der Schlacht vorbereitet (D-305).
- Goldzahlen werden je Text einmal gezeichnet statt bei jeder Beute (D-306).
- Weniger Zeichenaufrufe in vollen Wellen: Schatten und Lebensleisten aller Gegner werden
  gebündelt, das Panzerschild ist ein Bild (D-307); das Gras am Turmfuß ist ein fertiges
  Bild statt eines Maskenschnitts je Turm (D-308); ersetzte Effektbewegungen kosten kein
  Durchsuchen mehr (D-309).

### Neu
- Einstellungen → „Bildrate“: unten links Mission, Welle, Bilder je Sekunde, Ruckler,
  längstes Bild und Rechenzeit der Szene (D-303). Damit lässt sich ein Ruckeln am Gerät
  einer Stelle zuordnen.
- Messung in Phasen als Signposts für Instruments (D-301); die Leistungsprobe schreibt
  p95/p99, Stocker, Ruckler und je Ruckler die Ursache; Lastprobe M6a und M7 auf der
  Veteran-Stufe in der CI (D-302). Konzept: `docs/konzepte/l-1-fluessig-spielen.md`.

### Tests
- `PerformanceTests` (10): Vorladen je Mission, Gefolge und Zerfall, Texturvorrat,
  Schriftvorrat, Tiefen der Gegnerteile ohne `SKShapeNode`, Ersetzen von Bewegungen,
  Bildratenanzeige, Phasenmessung, Rechenzeit M6a und M7 Veteran bei 2×.
- `FxMathTests` (Ruckler und Perzentile), `AudioDirectorTests` (Musik vorbereitet),
  `TowerGroundingTests` (Gras ohne `SKCropNode`), E2E `HUDE2ETests` (Bildrate ein und aus).

## 0.66.0 – 06.12.2026 (P3-5: Nebenmissionen N1 und N2) · Bau 94 VALID

### Neu
- **N1 „Zwei Türme“** (ab 6 Sternen): der Ort von Mission 1 mit neu gelegtem Weg und
  eigenem Diorama. Gebaut werden nur Wachturm und Sporenturm (D-320, Karte S21/S22).
- **N2 „Leere Kasse“** (ab 15 Sternen): der Pilzhain von Mission 3 mit neuem Weg. Gegner
  bringen kein Gold, es gibt nur das Startgold und die Zwergenbank (D-321).
- Der erste Sieg einer Nebenmission bringt ein **Banner**: kleiner Wimpel neben dem
  Helden auf der Kampagnenkarte, Zeile in der Missionstafel, Ansage auf der
  Ergebnistafel. Sterne und Meisterschaftsfunken wie jede Mission (D-323, D-324, Karte S23).
- Die Missionstafel nennt die Sonderregel jeder Nebenmission in einer Zeile.

### Geändert
- Sonderregeln stehen als Daten in der Missionsdatei (`specialRule`), die Simulation
  bekommt keine neue Regel: N1 bietet zwei Türme an, N2 hat Belohnung 0 je Gegner. Die
  Prüfung beim Laden hält beides zusammen (D-320, D-321).
- Die Region hat 33 Sterne. Helden öffnen sich weiter bis 27, Nebenmissionen haben
  keine Veteran-Stufe (D-326). „Weiter“ führt nach dem Boss zur offenen Nebenmission.
- Das Balance-Labor spielt Nebenmissionen mit dem frühesten Fortschritt, mit dem sie
  sich öffnen (D-325).

### Tests
- Kern: `SideMissionTests` (zwei Türme, leere Kasse, gute Mischung gewinnt beim ersten
  Spielen, „Mix ohne Bank“ verliert N2, Determinismus), neue Prüfregeln in
  `BalanceConfigTests`, Banner in `CampaignTests`.
- App: Banner beim ersten Sieg und Sonderregel in `AppFlowTests`, N1/N2 in allen
  Missionslisten (Boden, Licht, Kopfleiste, Wellenvorschau, Textlängen), Tafel im
  E2E-Test der Kampagnenkarte.

## 0.64.2 – 06.12.2026 (Avatarporträts)

### Geändert
- Alle zehn Heldenporträts wurden als konsistente, hochauflösende stilisierte 3D-Renderings erneuert und direkt in die iOS-Asset-Kataloge eingebunden.
- Die vorhandenen Portrait-IDs, Freischaltungen, Fähigkeiten, Spielstände und Fortschritte bleiben unverändert.

### Herkunft und Prüfung
- PNG-Master, Kontaktbogen und Byte-/SHA-256-Manifest liegen unter `art/avatar/hero-portrait-refresh/`.
- iPhone-Simulator, Unit-Tests und Simulator-Probelauf sind erfolgreich. TestFlight-Bau 92 ist bei Apple VALID und der internen Gruppe „Team“ zugewiesen.

## 0.64.1 – 02.12.2026 (Nachtrag A-10: Karte S45) · Bau 87 VALID (mit 0.64.0)

### Geändert
- Veteran-Sterne zählen in die Summe, die die Nebenmissionen N1 und N2 öffnet (D-283, Karte
  S45). Die Tafel nennt bei „Ab N Sternen, du hast …“ diese Summe. Für den Rang zählen
  weiter nur die normalen Sterne, neue Veteran-Sterne geben kein Erz.

### Tests
- `VeteranTests.veteranStarsOpenSideMissions` (rot gesehen mit der alten Sperre),
  `AppFlowTests.testVeteranStageOpensAfterWinAndKeepsItsOwnStars` erweitert.

## 0.64.0 – 02.12.2026 (A-3 Rest: Figuren im Zielmaßstab) · Bau 87 VALID

### Geändert
- Alle Gegner stehen im Zielmaßstab aus dem Asset-Vertrag (D-166, D-280): Die Panzerbestie
  ist jetzt 1,15 Felder hoch statt 0,96 und damit deutlich schwerer als ein Plünderer, der
  Pilzbalg 0,84 statt 0,65, der Flitzer 0,70 statt 0,60, die Moorhexe 0,79 statt 0,72, der
  Sporling 0,51 statt 0,54. Dieselben Modelle und Bewegungen, nur neu gerendert und in
  anderer Größe eingesetzt. Plünderer und Moorkönig lagen schon im Maßstab.

### Tests
- `art-check` misst die sichtbare Höhe jedes Gegners (höchstes Laufbild je Richtung,
  gemittelt) gegen `massstab`, höchstens 10 % Abweichung (D-281); rot gesehen am alten
  Atlas mit Panzerbestie, Pilzbalg, Flitzer und Moorhexe. `BattleStyle.enemyHeight` muss der
  Bildseite im Vertrag entsprechen (D-282, rot gesehen).

## 0.63.0 – 02.12.2026 (A-10: Veteran-Stufe) · Bau 85 VALID

### Neu
- Veteran-Stufe für jede Hauptmission (D-148): Nach dem ersten Sieg zeigt die Missionstafel
  die Wahl „Normal“ oder „Veteran“. Veteran ist dieselbe Karte mit mehr Druck: Gegner mit
  mehr Leben und je Gruppe etwa ein Zehntel mehr Gegner, ein Boss bleibt einer (D-260,
  Empfehlung zu Karte S44). Die Faktoren stehen in jeder Missionsdatei unter `veteran` und
  sind so abgestimmt, dass die beste Mischung mit Rang und Ausrüstung nach drei Sternen
  knapp hält.
- Eigene Veteran-Sterne je Mission, die Tafel zeigt die Sterne der gewählten Stufe. Sie
  öffnen nichts und geben kein Erz für neue Sterne; ein Veteran-Sieg zählt fürs Erz wie
  ein wiederholter Sieg (D-261, Empfehlung zu Karte S45).
- Eine laufende Veteran-Mission übersteht das Beenden der App auf ihrer Stufe.

### Geändert
- Spielstand Schema 4: Veteran-Sterne je Mission und die Stufe der laufenden Mission.
  Schema 3 wird ohne Verlust gelesen; eine ältere App liest Schema 4 nicht und
  überschreibt es nicht.

## 0.62.0 – 02.12.2026 (A-9 Teil 3: Mission 7 mit zweitem Eingang) · Bau 85 VALID (mit 0.63.0; der eigene Lauf fand keinen macOS-Läufer)

### Neu
- Mission 7: Ein zweiter Weg kommt von Norden, windet sich durch die Mitte der Lichtung um
  eine neue Insel und mündet unten in den langen Weg vor der Furt. Ab Welle 7 kommen
  einzelne Gruppen als Vorboten von dort, im Finale der Moorkönig mit seinen Begleitern
  (Karte S43, D-249). Zettel und Pfeil nennen den Eingang wie in M6a und M6b. Der
  Kampfplatz ist neu gemalt, mit der Öffnung im Wald im Norden.

### Geändert
- M7: Die Wellen sind neu abgestimmt, weil die Verteidigung jetzt zwei Wege decken muss:
  Welle 5 und 6 etwas schwerer, Welle 7 bis 9 leichter (Spitze Leben ×1,6 statt ×1,91).
- Balance-Labor: Der Bot gewichtet jeden Weg gegen den vollsten statt mit der Zahl der
  Wege (D-250). Ein Weg mit wenigen Gegnern hob vorher das Gewicht des Hauptwegs auf das
  Doppelte. Missionen mit einem Weg bleiben bitgleich, M6a und M6b behalten ihre Ergebnisse.

## 0.61.0 – 02.12.2026 (A-9 Teil 2: Mission 6b mit Kreuzung) · Bau 83 VALID

### Neu
- Mission 6b: Ein zweiter Weg kommt von Norden, kreuzt die obere und die mittlere Gasse
  der Ruinen und mündet vor der letzten Linie in den alten Weg. Die Inseln zwischen den
  beiden Kreuzen sehen beide Wege; der Kampfplatz ist neu gemalt, mit der Straße über
  beide Kreuze.
- Der Zettel nennt in M6b den Eingang jeder Gruppe, am wartenden Eingang leuchtet der
  Pfeil (wie seit 0.60.0 in M6a).

### Geändert
- M6b: Inseln am Kreuz halten Abstand zum neuen Weg (obere Gasse und Nord schmaler,
  untere Gasse geteilt in „untere Gasse“ und „Kreuz Süd“), die nie bebaute Insel
  „Tempel Ost“ entfällt; acht Inseln.
- M6b: Wellen auf beide Wege verteilt, Panzerbestien laufen den langen Weg (D-248), das
  Finale bringt Plünderer, Panzerbestien und Pilzbälge (ohne Flitzer). Leben je Welle neu:
  Reserve der besten Bauweise 1,32 (Kurve 1,20), Menschenbot 58 %; die Ruinenformen liegen
  vorn, der Zerfall des Pilzbalgs kostet weiter Reserve, jede Monokultur verliert.
- Werkzeug: Der Plan des Dioramas zeichnet einen weiteren Weg bis dorthin, wo er endgültig
  in den Hauptweg mündet, auch über eine Kreuzung hinweg.

## 0.60.0 – 01.12.2026 (A-9: mehrere Wege, Mission 6a mit zweitem Eingang) · Bau 82 VALID

### Neu
- Eine Mission kann mehrere Wege haben (`map.paths`), jede Wellengruppe nennt ihren
  (`SpawnGroup.path`); alle Wege enden in derselben Torburg. Gegner bleiben auf ihrem Weg,
  Kinder aus einem Zerfall auch. Steinregen und Mondmal treffen an einer Stelle der Welt,
  das Bollwerk hält jeden Weg, der dort vorbeiführt (D-244 bis D-246,
  [Konzept](docs/konzepte/a-9-mehrere-wege.md)).
- Mission 6a: Ein zweiter Weg kommt ab Welle 4 von Süden und trifft den alten vor der
  östlichen Kehre. Der Kampfplatz zeigt den zweiten Weg mit eigener Öffnung im Wald.
- Wellenvorschau (Karte S41, D-243): Der Zettel nennt je Gruppe ihren Eingang mit einem
  kleinen Pfeil, VoiceOver sagt „von Süden“; am Eingang der wartenden Welle leuchtet ein Pfeil
  auf dem Weg. Mit einem Weg ändert sich nichts.
- Labor: Prüfung `wege|<Mission>` (jeder Weg hat in Siegen einen Turm in Reichweite); der
  gierige Bot gewichtet Abdeckung nach dem Anteil der Gegner je Weg.

### Geändert
- M6a: Leben ×0,85, Wellen 1 bis 6 darauf ×1,03; Reserve der besten Bauweise 1,29 → 1,19
  (Kurve 1,20), Menschenbot 50 % → 58 %. Mit zwei Eingängen liegen die Ruinenformen vor den
  Sumpfformen; M6a lehrt Teilen (Karte S42, D-247).
- Der Zettel der Wellenvorschau zeigt in Missionen mit zwei Eingängen bis zu vier Einträge; mit einem Weg bleibt es bei drei, damit die Turmtafel nicht auf die Festung rutscht.
- Missionen ohne zweiten Weg laufen bitgleich zu 0.59.1 (gleiche Prüfsummen).

## 0.59.1 – 01.12.2026 (A-8: M6a und M7 an der Kurve, Karte S40) · Bau 81 VALID

### Geändert
- Steffen hat auf Karte S40 die Zielkurve aus D-146 gewählt (D-240). Die Wellen 7 bis 10
  haben in M6a noch einmal ×1,1 mehr Leben, in M7 ×1,15. Reserve der besten Bauweise:
  M6a 1,39 → 1,29, M7 1,38 → 1,25; der Menschenbot gewinnt weiter 50 % und 42 %. Die
  bekannten Befunde `kurve|m6a` und `kurve|m7` entfallen.
- Am Moorkönig reicht die freie Mischung nicht mehr; er verlangt die Ruinen-Formen oder
  Fäulnis mit Falkenhorsten.
- Tests: In M7 gelten Sieg, Niederlage und Boss für das erste Spielen mit jedem Volk; in M6a
  liegt die passende Spezialisierung mindestens 0,02 (statt 0,05) vor Stufe 2; die beste
  Mischung beim ersten Spielen braucht Kurve minus 0,1, höchstens 1,1.

## 0.59.0 – 01.12.2026 (A-8: Schwierigkeit und Wellenbogen) · Bau 80 VALID

### Geändert
- Die Wellen 7 bis 10 haben mehr Leben: M2 ×1,10, M3 ×1,05, M4 ×1,15, M5a ×1,30,
  M5b ×1,35 (dort Wellen 2 bis 4 ×0,9), M6a ×1,04, M7 ×1,25; M6b bleibt. Die Reserve der
  besten Bauweise sinkt in M5a von 1,51 auf 1,29, in M7 von 1,65 auf 1,38; der Menschenbot
  gewinnt M4 nur noch zu 75 % statt 92 %, M5b zu 67 % statt 83 %
  ([Konzept](docs/konzepte/a-8-schwierigkeit-und-wellenbogen.md), D-241).
- Labor: Der Höhepunkt eines Wellenbogens ist die Spitze oder das Finale danach; Schwerpunkt
  eines Siegs ist die Insel mit dem meisten Gold (D-242). `targets.focusShare` entfällt.

### Neu
- Labor-Prüfung `kurve`: Reserve der besten Bauweise im Mittel der Völker gegen die
  Zielkurve aus D-146 (`targets.difficultyCurve`, Abweichung höchstens
  `targets.curveTolerance` = 0,15), sonst rot. M1, M6a und M7 stehen mit Grund unter
  `known` (D-240, Karte S40).

### Tests
- `LabTests.difficultyCurveHolds`, `focusIsTheRichestZone`, `finaleCountsAsClimax`, alle
  einmal rot gesehen.
- Missionstests M4, M5a, M5b: Die naive Mischung ohne die Neuheit der Mission muss nicht
  mehr gewinnen (D-146); alle übrigen Regeln unverändert. 423 Tests grün.

## 0.58.1 – 01.12.2026 (Korrektur: Namen auf der Regionskarte) · Bau 79 VALID

### Behoben
- Auf der Regionskarte stand in den Knoten von Mission 5a, 5b, 6a und 6b der ganze Name
  („Sumpfpfad II“) in voller Größe. Er lief über den Kreis und über den Nachbarknoten.
  Im Kreis steht jetzt die Kennung wie bei den anderen Missionen („5a“, „6b“), der Name
  steht in der Tafel rechts und bleibt der Name für VoiceOver. Als Netz schrumpft die
  Kennung, falls sie doch einmal nicht passt.

### Tests
- `TextFitTests.testCampaignNodeLabelsFitTheCircle`: Jede Kennung passt mit der echten
  Schrift in den inneren Kreis ihres Knotens. Mit den alten Namen rot (gemessen mit
  Lilita One: „Sumpfpfad II“ braucht 127 pt, „Ruinen“ 65 pt, der Kreis hat 44 pt).

## 0.58.0 – 30.11.2026 (A-7: Gelände in Region 1) · Bau 78 VALID

### Neu
- **Anhöhe und Furt stehen in den Missionen** (A-7,
  [Konzept](docs/konzepte/a-7-gelaende-in-region-1.md), D-237 bis D-239, Steffen hat auf
  Karte S39 „Anhöhe und Furt“ gewählt):
  - **Mission 4 „Ruinenrand“:** eine Anhöhe auf dem alten Turmfundament oben im Ruinenhof
    (zwei Felder). Ein Turm dort reicht 1,2-mal so weit. Die Insel `torweg`, die nie bebaut
    wurde, entfällt; zwischen Anhöhe und Ruinenhof bleibt eine Reihe frei.
  - **Mission 5a „Sumpfpfad“:** eine Furt am Abstieg zwischen Kehre und Steg. Gegner laufen
    dort 0,9-mal so schnell, der Blitz springt 1,3-mal so weit.
  - **Mission 7 „Der Moorkönig“:** die Anhöhe rückt ans Ufer über der langen Geraden, die
    Furt liegt darunter. `lichtung-sued` entfällt.
- **Das Bild zeigt das Gelände** (D-238): Die Anhöhe ist ein Grashügel, 2,5-mal so hoch wie
  die anderen, mit einer Stirn aus gesetztem Stein; die Furt ist helles, flaches Wasser mit
  Trittsteinen über dem Weg. Die Kampfplätze M4, M5a und M7 sind neu gerendert und mit FLUX
  übermalt (`art/karten/ENTSTEHUNG.md`).

### Geändert
- Die Furt bremst auf 0,9 statt 0,85 (D-239): Mit 0,85 gewann in M5a „Nur Blitz,
  spezialisiert“, das bricht D-075.

### Tests
- `RegionTerrainTests`: jede Anhöhe in M4 und M7 sieht mit ihrem Faktor mehr Weg, in jeder
  Furt von M5a und M7 läuft ein Gegner langsamer, die anderen sechs Missionen haben kein
  Gelände; einmal rot gesehen mit Faktor 1,0.
- Missionstests von M4, M5a und M7 halten mit dem Gelände; Labor Stufe `pr` ohne neue
  Verletzung (Menschenbot M4 92 %, M5a 75 %, M7 42 %, alle Inseln in Siegen bebaut).

## 0.57.0 – 30.11.2026 (A-6: Gelände mit Regel und Wellenbogen) · Bau 77 VALID

### Neu
- **Gelände mit Regel** (A-6, [Konzept](docs/konzepte/a-6-gelaende-und-wellenbogen.md),
  D-230 bis D-233). Eine Bauinsel der Art `height` ist eine **Anhöhe**: Ein Turm dort
  reicht 1,2-mal so weit, auch nach Aufwerten und Spezialisieren. Eine **Furt**
  (`map.fords`) liegt auf dem Weg: Gegner laufen darin 0,85-mal so schnell, und der
  Blitz springt dort 1,3-mal so weit. Die Werte stehen in `terrain` der
  Missionsdatei, die Simulation rechnet sie an genau einer Stelle (`Simulation.stats`).
  Im Spiel steht Gelände erst ab A-7 (0.58.0, D-235); diese Version bringt die Regel.
- **Jede Welle hat eine Rolle im Bogen** (D-233): Auftakt, Probe, Atempause, Spitze,
  Finale. Die Prüfung beim Laden verlangt die Rolle an jeder Welle, Auftakt vorn,
  Finale hinten und genau eine Spitze.
- **Der Zettel der Wellenvorschau hebt Spitze und Finale hervor** (D-236): roter Rand
  statt mehr Text, VoiceOver sagt „Welle 9, Spitze“. Auf der Tafel heißt die Reichweite eines Turms auf der
  Anhöhe „Reichweite · Anhöhe“.
- **Das Balance-Labor misst Leveldesign** (D-234): welche Inseln in Siegen bebaut
  werden, wie viele Inseln einen Sieg als Schwerpunkt tragen und ob die Spitze die
  meisten Leben kostet. Vorerst nur Warnungen.

### Tests
- `TerrainTests` (Anhöhe, Furt, Prüfung beim Laden, Determinismus) und
  `WaveRoleTests`; beide einmal rot gesehen. Labor: `levelDesignWarns`,
  `runMeasuresZonesAndWaves`. App: Zettel markiert Spitze und Finale, Tafel zeigt die
  Anhöhe, E2E: die erste Welle trägt keine Markierung.

## 0.56.0 – 30.11.2026 (Review 2, R2-4: Tafeln in der Haut der Holzschilder) · Bau 76 VALID

### Geändert
- **Alle Tafeln haben die Haut der Holzschilder** (R2-4, Befunde U6 und U7,
  [Konzept](docs/konzepte/r2-4-tafeln.md)). Avatar, Talente, Ausrüstung, Schmiede, Volkswahl,
  Pause und Ergebnis haben jetzt Licht von oben, eine Innenkante und Dicke, wie die Schilder
  der Kopfleiste. Vorher waren sie flaches Braun. Die großen Tafeln werfen einen weichen
  Schatten.
- **Das Band über Sieg und Niederlage** ist ein Schild derselben Art statt einer grauen Fläche.
- **Der Avatar-Schirm** steht auf dem abgedunkelten Kampfplatz von Mission 1 statt auf einem
  braunen Verlauf.

### Tests
- Regeln: Keine eigene Holzfläche außerhalb von `UITheme.swift`. Mit dem alten Stand war die
  Prüfung rot (vier Stellen in Avatar und Volkswahl).

## 0.55.0 – 30.11.2026 (Review 2, R2-3: Zwergenbank wie die Türme) · Bau 75 VALID

### Geändert
- **Die Zwergenbank passt zu den Türmen** (R2-3, Befund K6): Sie war ein eckiges Haus in scharfer
  Draufsicht aus Phase 2 und stand daneben wie aus einem anderen Spiel. Jetzt ist sie ein runder
  Turm aus warmem grauem Stein mit Messingkuppel und Goldkessel. Sie ist aus derselben Malerei
  und Kamera wie Wach-, Blitz- und Sporenturm, mit Schattenseite, Schatten und Gras am Fuß.
  Das Baumenü zeigt dasselbe Bild. Vergleich: `art/spielfeld/vorher-nachher-tower_bank.jpg`.

### Tests
- art-check: Alle Grundtürme kommen aus `art/spielfeld` mit Herkunftszeile, das Baumenü aus
  demselben Bild. Mit der alten Bank war der Test rot.

## 0.54.0 – 30.11.2026 (Review 2, Teil 5: Mission 6b und 7, alle Kampfplätze wie Mission 1) · Bau 74 VALID

### Geändert
- **Mission 6b und 7 sind Dioramen wie Mission 1** (R2-2, D-210): Boden aus der gemeinsamen
  Kamera, Wald im Rand, Torburg am Wegende, gebaut wird nur auf Grashügeln (M6b acht, M7
  sieben). Die Ruinen II (M6b) haben Tempelmauern und Säulen im Saum, die Bosslichtung (M7)
  stehende Steine und Schilf. Damit stehen alle Kampfplätze von Region 1 auf dem Stand von
  Mission 1. Vergleich: `art/karten/diorama/vorher-nachher-mission06b.jpg` und
  `…-mission07.jpg`.

### Tests
- Simulation: `RegionZoneTests` prüft auch M6b und M7, also alle Missionen 2 bis 7.
- art-check: Diorama-Prüfungen laufen über die neuen Ortsdateien von M6b und M7.

## 0.53.0 – 29.11.2026 (Review 2, Teil 4: Mission 5b und 6a) · Bau 73 VALID

### Geändert
- **Mission 5b und 6a sind Dioramen wie Mission 1** (R2-2, D-210): Boden aus der gemeinsamen
  Kamera, Wald im Rand, Torburg am Wegende, gebaut wird nur auf Grashügeln (M5b fünf, M6a
  sieben). Die Ruinen (M5b) haben zerfallene Mauern und stehende Säulen im Waldsaum, das Tiefe
  Moor (M6a) türkise Pilze und einen dunklen Tümpel. Vergleich:
  `art/karten/diorama/vorher-nachher-mission05b.jpg` und `…-mission06a.jpg`.

### Tests
- Simulation: `RegionZoneTests` prüft auch M5b und M6a.
- art-check: Diorama-Prüfungen laufen über die neuen Ortsdateien von M5b und M6a.
- E2E: `AvatarE2ETests` wartet nach dem Tippen auf das zweite Talent, bis es ausgewählt ist;
  sofort gelesen stand die Auswahl in einem CI-Lauf noch auf A.

## 0.52.0 – 29.11.2026 (Review 2, Teil 3: Mission 4 und 5a, Mission 3 mit Pilzen) · Bau 72 VALID

### Geändert
- **Mission 4 und 5a sind Dioramen wie Mission 1** (R2-2, D-210): Boden aus der gemeinsamen
  Kamera, Wald im Rand, Torburg am Wegende, gebaut wird nur auf Grashügeln (M4 acht, M5a
  sieben). Vergleich: `art/karten/diorama/vorher-nachher-mission04.jpg` und `…-mission05a.jpg`.
- **Jeder Ort ist wieder zu erkennen**: Der Pilzhain (M3) hat große Pilze im Waldsaum, der
  Ruinenrand (M4) zerfallene Mauern und Säulen, der Sumpfpfad (M5a) Tümpel und Schilf. In
  0.51.0 waren die Pilze von M3 beim Übermalen verschwunden; jetzt stehen sie als 3D-Teile im
  Diorama (`ortsteile` in `tools/kampfplatz-3d/orte/`). Das Gras von M4 ist nicht mehr gelb
  wie ein Stoppelfeld (`grastoene`).

### Tests
- Simulation: `RegionZoneTests` prüft auch M4 und M5a.
- art-check: Diorama-Prüfungen laufen über die neuen Ortsdateien von M4 und M5a.

## 0.51.0 – 29.11.2026 (Review 2, Teil 2: Mission 2 und 3 auf dem Stand von Mission 1) · Bau 71 VALID

### Geändert
- **Mission 2 und 3 sind Dioramen wie Mission 1** (R2-2, D-210, Karte S38 „Bildstand wie
  Mission 1“): derselbe Boden aus der gemeinsamen Kamera, Wald im Rand, Torburg am Wegende,
  Höhle am Wegbeginn. Vergleich: `art/karten/diorama/vorher-nachher-mission02.jpg` und
  `…-mission03.jpg`. Die Wege bleiben, wie sie waren.
- **Gebaut wird nur noch auf Bauinseln** (D-141, D-212): Mission 2 hat sieben, Mission 3
  sechs Grashügel mit Trockenmauer. Vorher war jede Zelle mit Abstand zum Weg Bauland, auch
  (0, 0) unter dem Lebensschild der Kopfleiste. Die Inseln sind im Balance-Labor so gelegt,
  dass alle Bauweisen ihre Reserve behalten (keine Warnung, Abweichung höchstens 0,02).

### Tests
- Simulation: `RegionZoneTests` (5 bis 8 Inseln, keine Zelle unter der Kopfleiste, Kehre,
  lange Seite und letzte Linie, zwei Inseln berühren sich nicht), mit den alten Feldern rot.
- art-check: Die Diorama-Prüfungen von Mission 1 gelten für jede Mission mit Ortsdatei
  (nichts Hohes auf Weg oder Insel, Bodenplan deckt die Zellen, Inseln sind Grashügel mit
  grauer Mauer); mit dem alten Boden von Mission 2 rot.
- E2E: `RegionIslandsE2ETests` (Mission 2: auf der Wiese öffnet kein Baumenü, auf der Insel
  schon). `SpecializationE2ETests` und `AvatarE2ETests` warten vor dem zweiten Tippen auf die
  Bestätigung; ein zu schnelles Tippen ging einmal verloren (170 statt 135 Gold).

## 0.50.0 – 24.11.2026 (Review 2, Teil 1: Oberfläche) · Bau 70 VALID

### Neu
- **Review 2, Gesamtstand** ([Konzept](docs/konzepte/aaa-review-2-gesamtstand.md),
  [Bild](art/review/f-stand-region-1.jpg)): alle neun Missionen und 23 Oberflächenbilder
  gegen Mission 1 geprüft, 14 Befunde (K1 bis K7, U1 bis U7), Plan R2-1 bis R2-4.
  Grundsatzfrage S38 (D-210) an Steffen: wie weit „gleicher Stand“ für M2 bis M7 geht.

### Geändert
- **Wellenschild und schwebende Zahlen bleiben weiß** (U1, D-211): Schatten, Kontur und
  Füllung sind ein Bild (`OutlinedText`, CoreText) statt fünf dunkler Kopien unter der
  Schrift. Vorher schienen die Kopien beim Ein- und Ausblenden durch, „Welle 3 von 10“
  wurde braun. Die Kontur umläuft die Buchstaben jetzt gleichmäßig mit runden Ecken.
- **Weltkarte füllt den Schirm** (U2, D-213): Um die eingepasste Karte liegt dasselbe Bild
  weich und abgedunkelt statt leeres Dunkelgrün, die Kante läuft weich hinein.
- **Missionstafel passt ganz** (U3, D-213): Sterne neben der Art, knappere Abstände,
  Avatar-Abzeichen ohne eigene Überschrift. Auf niedrigen Schirmen fällt zuerst die Zeile
  zum Volk weg, nie Titel, Stand und „Starten“. Vorher war oben die Art angeschnitten und
  die Fähigkeit endete mit „…“.
- **„Leistungsprobe“ steht in den Einstellungen** (U5, D-214) statt im Hauptmenü neben
  „Spielen“.

### Tests
- App: `FxDirectorTests` (Wellenschild ist ein Bild ohne Kinder, Füllung hell; Goldzahl
  zeichnet neu), `CampaignPanelTests` (neu: Tafel passt für jede Mission auf 393 pt, die
  knappe Fassung auf 375 pt).
- E2E: `GuideE2ETests` (Leistungsprobe nur in den Einstellungen, Tafel passt),
  `AvatarE2ETests` (Art der Mission liegt ganz im Bild).

## 0.49.0 – 24.11.2026 (Türme stehen im Licht der Welt und im Gras) · Bau 69 VALID

### Geändert
- **Türme haben eine Schattenseite** (D-200): Die gemalten Türme waren von vorn gleichmäßig
  hell, Bäume, Inseln und Torburg aus 3D haben eine Licht- und eine Schattenseite. Jetzt
  rechnet `turmlicht.py` jedes Turmbild aus seiner unveränderten Malerei
  (`art/tuerme-in-der-welt/quelle/`): links bis 20 % heller, rechts bis 34 % dunkler, am Fuß
  Umgebungsdunkel. Der Umriss bleibt Pixel für Pixel gleich, Schützen und Kronen sitzen wie
  in 0.48.0.
- **Schatten wie die Bäume** (D-201): dunkler und schärfer am Fuß (72 % statt 62 % Deckung,
  Weichheit halbiert), damit Turmschatten und Baumschatten aus derselben Sonne kommen.
- **Der Turm steht im Gras, nicht darauf** (D-202): Vor dem Fuß liegt der gemalte Boden des
  Kampfplatzes mit einer Kante aus Halmen über der Fußlinie (`tower_<name>_grass` als Maske).
  Ursachen und Bilder im
  [Nachtrag zum Konzept](docs/konzepte/grafik-11-kampfplatz-in-der-welt.md#nachtrag-2-0490-licht-und-gras-d-200-bis-d-203).
- **Sockel, Kontaktbild und Fundament entfallen** (D-196, hebt D-190 und D-193 auf). Der
  Sockel war in einer anderen Kamera gerechnet und breiter als jeder Turmfuß; das Dunkel saß
  vor dem Turm statt unter ihm. Ursachen und Bilder im
  [Nachtrag zum Konzept](docs/konzepte/grafik-11-kampfplatz-in-der-welt.md#nachtrag-0490-der-sockel-war-der-falsche-weg-d-196).
- **Der Schatten wächst aus dem gemalten Fuß**: `turmboden.py` misst den Grundriss in jedem
  Turmbild und setzt Kontaktdunkel und Schlagschatten in seine Mitte, am Fuß dunkel und
  scharf, zur Spitze heller und weich, 45° wie die Torburg. Bauvorschau und gebauter Turm
  stehen gleich.

### Tests
- art-check: kein Sockel und kein Fundament mehr im Atlas, Dunkel unter dem Turm statt
  davor, Schatten nach unten rechts, jeder Kampfplatz hat Licht.
- App: `TowerGroundingTests` (nur der Schatten in der Schattenebene, Turm nicht angehoben),
  `WorldGroundingTests.testPreviewStandsOnTheGround`.
- art-check `TuermeImLicht` (D-203): jedes Turmbild hat Quelle und Grasmaske, Umriss
  pixelgenau wie die Quelle, rechts dunkler als links, Gras deckt die Fußlinie und nur sie,
  das Skript rechnet bei gleicher Eingabe gleich.
- App: `TowerGroundingTests.testTowerStandsInTheGrass` (Gras in `stand`, Ausschnitt des
  Kampfplatzbodens unter dem Fuß, Maske folgt Aufwerten und Spezialisieren),
  `testEveryTowerPictureHasGrass`.

## 0.48.0 – 24.11.2026 (A-5 Teil 3: Türme zielen) · Bau 68

### Neu
- **Schütze auf dem Wachturm** (D-185, D-186): Auf der Plattform steht ein Schütze nach
  dem Volk des Avatars, bei Zwergen ein Zwerg mit Armbrust, bei Elfen ein Elf mit Bogen,
  je eine eigene 3D-Figur in acht Blickrichtungen aus der gemeinsamen Kamera. Er
  dreht sich zum Gegner, den der Turm als Nächstes trifft (dieselbe Zielwahl wie die
  Simulation, `Simulation.aim`), drückt beim Schuss sichtbar ab, und der Pfeil fliegt von
  seiner Armbrust. Die Salve hat zwei Schützen mit je eigenem Ziel, der Falkenhorst einen.
  Die gemalte Armbrust ist aus den vier Wachturmbildern verschwunden.
- **Kristall lädt** (D-187): Der Schein über dem Blitzturm wächst mit der Ladung bis
  zum nächsten Sprung (`Simulation.charge`), kurz davor ziehen Funken zum Kristall.
- **Hut hebt sich** (D-188): Beim Ausstoß hebt der Sporenturm seinen Hut über ein
  Verzerrungsgitter und setzt federnd wieder auf.
- **Stein atmet nicht** (D-189): Wachturm, Blitzturm und Bank stehen still; nur der Pilz
  atmet. Kein Turm staucht mehr beim Schuss.
- Mit „Weniger Bewegung“ springt der Schütze sofort in die richtige Richtung, ohne
  Schussbilder und ohne Hut.

### Tests
- Simulation: `AimTests` (neu), Ziel gleich Schussziel über alle Zielwahlen und die Salve,
  Ladung, Abfragen ändern den Zustand nicht.
- App: `TowerAimTests` (neu), Blickrichtung mit Drehtempo und Hysterese, Schützen je
  Gestalt, Salve mit zwei Zielen, Schein und Hut, über ganz Mission 1 sieht kein Schütze
  länger als 0,6 s daneben.
- E2E: `TowerAimE2ETests` (neu), Wachturm bauen, Schütze blickt aufs Ziel und schießt,
  verkauft ist er weg; bei Elfen steht der Bogenschütze da.
- Kontaktabzug: Schüsse und längste Zeit daneben je Mission, Warnung ab 0,6 s.
- art-check: acht gleiche Schützenrichtungen, Schützen stehen auf dem Turm, Hutlinie
  trennt Hut und Stiel.

## 0.47.0 – 24.11.2026 (Grafik 11: Kampfplatz in der Welt) · Bau 67

### Neu
- **Review „Kampfplatz in der Welt“** mit zehn Befunden aus dem Simulatorbild, markierten
  Vorher-Bildern und Ursachen ([Konzept](docs/konzepte/grafik-11-kampfplatz-in-der-welt.md)).
- **Türme stehen auf Steinsockeln** (D-190): runde Steinplatte aus der Vertragskamera, der
  Turm steht um ihre Höhe höher; das unsichtbare Fundament aus Wegerde entfällt. Die
  Bauvorschau steht ebenso auf dem Sockel, damit beim Bezahlen nichts springt.
- **Kontaktdunkel unter dem Fuß** (D-193): eng und dunkel genau unter jedem Turm, getrennt
  vom Schlagschatten. Der Turm schwebt nicht mehr.
- **Torburg am Wegende** (D-191): die Festung ist neu in der Kamera von Türmen und Lichtung
  gebaut, schräg gestellt mit dem Tor zum ankommenden Weg, auf Zielmaßstab. Der Weg endet
  im Tor, Mauerstücke mit Ecktürmen laufen in den Wald, vor dem Tor liegt Pflaster.
  Durchbrüche laufen ins Tor.
- **Bauinseln als Grashügel mit Trockenmauer** (D-192): gerundet, höher, mit sichtbarer
  Stirnseite statt leerer Erdflächen.
- **Kein Lichthof, weicher Wegrand** (D-194): Die Festung steht im selben Nachmittagslicht
  wie alles; Grasbüschel säumen den Weg.

### Werkzeug
- `tools/kampfplatz-3d/bauten.py` rendert Sockel und Torburg mit Alpha in Vertragskamera
  und -sonne; `plan.py` legt Torburg, Mauern, Vorplatz und Grashügel aus `festung` im
  Asset-Vertrag; `turmboden.py` rechnet `tower_contact`.

### Tests
- App: `WorldGroundingTests` (neu): Sockel und Kontakt im Katalog, Turm auf dem Sockel,
  Kontakt unter dem Fuß, Rückfall aufs Fundament, Licht auf dem Sockel, Lage der Torburg,
  Festungsknoten im Tor, Vorschau auf dem Sockel, gebauter Turm in der Szene.
  `TowerGroundingTests` erwartet den Sockel statt des Fundaments.
- art-check: `KampfplatzInDerWelt` (neu): Festungswerte gleich in Vertrag und App, Sockel
  und Kontakt im Atlas, Kontakt in der Mitte am dunkelsten, Sockel flach um die Mitte, Weg
  endet im Tor, Mauern frei von Weg und Inseln.

## 0.45.0 – 23.11.2026 (A-5 Teil 2: Kopfleiste und Effektbudget) · Bau 66

### Neu
- **Kopfleiste als Schilder** (D-180): Das grüne Band ist weg. Die Karte reicht bis an
  den oberen Rand, darüber schweben einzelne Holzschilder im Material der Tafeln, mit
  weichem Schatten und den gemalten Symbolen (Herz, Gold, Fahne, Pause, Horn). „Welle
  rufen“ ist ein goldenes Schild mit Horn und ablaufendem Ring. Das Spielfeld liegt
  genau wie vorher; kein Bauplatz rückt unter ein Schild.
- **Effektbudget** (D-181): Am Turmhaufen überlappen sich höchstens zwei volle Wolken,
  jede weitere spielt gedämpft.
- **Wolken unter den Figuren** (D-182): Sporen, Rauch und Staub liegen unter den
  Gegnern; wer in der Wolke läuft, bleibt zu sehen.
- **Gold gebündelt** (D-183): Fallen mehrere Gegner dicht beieinander, steigt eine Zahl
  mit der Summe („+9“) statt vieler kleiner, mit weniger Münzen.

### Tests
- App: `FxAreaBudgetTests` (neu), Budget, Wolkenebene, Goldbündel und „keine Gegner
  unter Wolken über eine ganze Mission“ in `FxDirectorTests`, Rand der Kopfleiste in
  `HudLayoutTests` und `BattleSpritesTests`. E2E: `HUDE2ETests.testBoardReachesUnderThePlaques`.
- Kontaktabzug misst verdeckte Gegner, gedämpfte Wolken und gebündeltes Gold (D-184).

## 0.44.0 – 22.11.2026 (A-2: Bauen und Tafeln) · Bau 65

### Neu
- **Vorschau vor dem Kauf** (D-155, Steffens Karte S33): Nach dem ersten Tippen auf
  einen Turm steht er blass an seinem Platz, im Licht des Kampfplatzes. Beim
  Aufwerten zeigt die Vorschau das Bild der nächsten Stufe, vor einer Spezialisierung
  ihr eigenes Bild (A-5).
- **Weg im Kreis** (D-156): Der Wegabschnitt in Reichweite leuchtet im gemalten Ring
  (A-5). Gleiche Rechnung wie die Simulation.
- **Bauplätze um den Finger** (D-157): voll an der gewählten Zelle, weich auslaufend.
- **Wellenvorschau** (D-159): Zettel unter „Welle n" mit Gegnerbildern und Anzahl,
  neue Arten mit Ausrufezeichen.
- **Errichten statt Abwerfen**: Der Turm wächst aus dem Boden, ein Gerüst steht kurz
  und fällt weg. Kein Bildschirmstoß mehr beim Bauen.
- **Aufwerten** mit Lichtsäule und Strecken, **Spezialisieren** mit eigenem Auftritt
  (Wirbel, Sinken, neue Gestalt).

### Geändert
- Die Infotafel meidet Weg und Festung und lässt Fähigkeitsknopf und Wellenzettel frei
  (D-158); kleine Tafel 240 statt 214 pt breit.
- Tafeltexte passen in voller Größe: „Nochmal tippen: aufwerten (75)", „100 Gold
  fehlen dir vorerst.", kürzere Sätze für die Spezialisierungen.

### Tests
- App: `BuildAidsTests`, `TextFitTests`, neue Fälle in `HudLayoutTests`,
  `BattleSceneTests`, `FxDirectorTests`. E2E: Wellenvorschau in `HUDE2ETests`,
  Bank-Warnung in `BankE2ETests`.

## 0.43.0 – 18.11.2026 (Pilzbalg und Sporling als 3D-Figuren) · Bau 64

- **Pilzbalg und Sporling** laufen jetzt als eigene 3D-Figuren statt als gemaltes
  Standbild (D-178), nach der Kette von A-3: TRELLIS-Modell aus der gemalten Vorlage,
  Skelett, Bildfolgen `walk`, `walkFront`, `walkBack` (je 8), `hit` (3), `die` (6),
  angeglichen und mit Kontur. Der Balg watschelt, der Sporling trippelt mit
  zurückgekipptem Hut, damit sein Gesicht frei bleibt.
- **Größe auf dem Feld** gleich der Seite im Asset-Vertrag, wie bei den übrigen
  3D-Figuren: Moorhexe 0,85, Pilzbalg 0,8, Sporling 0,65 Felder (vorher 1,0, 1,1 und
  0,6).
- **Werkzeug:** `drehungZ` in `figur.py` dreht jetzt wirklich das Netz; vorher blieb es
  ohne Wirkung (gemessen am Pilzbalg, dessen Gesicht TRELLIS nach hinten legt).
- **Tests:** `BattleSpritesTests` verlangt die Bildfolgen für Pilzbalg und Sporling,
  jedes Bild so groß wie das Standbild. Art-Check mit Herkunft je Folge.
- Keine Regeländerung, Simulation und Balance unverändert.

## 0.42.0 – 17.11.2026 (Moorhexe und Pilzbalg: Heiler und Teiler) · Bau 63

- **Moorhexe** (D-143, D-175): heilt alle 2 s jeden anderen verletzten Gegner im Umkreis
  von einem Feld um 6 % seines Höchstlebens. Nicht sich selbst, keine Bosse, betäubt nicht.
  Antwort: Zielwahl „Stärkster“, Falkenhorst, Steinregen. Neu in M6a ab Welle 2.
- **Pilzbalg** (D-176): zerfällt beim Tod in drei schnelle Sporlinge am Todesort und
  dahinter, mit der Stärke seiner Welle. Bricht er durch, zerfällt er nicht. Antwort: Blitz
  und Salve über den Sporlingen. Neu in M6b ab Welle 2.
- **Mission 7** stellt beide früh einzeln vor und mischt sie danach, weil sie nur eine der
  beiden Gabeln voraussetzt (D-177, Entscheidungskarte S33).
- Simulation: `EnemyConfig.heal`, `.split`, `Enemy.healTick` (optional, alte Spielstände
  laden), Ereignisse `enemiesHealed`, `enemySplit`, Prüfung beim Laden. Missionen ohne die
  beiden bleiben bitgleich.
- App: grüner Heilring mit Funken über den Geheilten, Sporenwolke beim Zerfall, je ein
  gedrosselter Klang, einmaliger Hinweis „Heilt ihre Nachbarn: zuerst sie“.
- Figuren (D-178): Die Moorhexe ist eine 3D-Figur nach der Kette von A-3 (drei
  Blickrichtungen, Treffer, Sturz), mit eigenem Knochen für den Stab. Pilzbalg und
  Sporling haben vorerst ein gemaltes Standbild und laufen mit ihrer Gangart; ihre
  3D-Figuren folgen, sobald das Rechenkontingent für TRELLIS wieder frei ist.
- Labor: alle Mischungen gewinnen, Monokulturen verlieren; Heilung trifft Salven hart,
  Falkenhorste kaum (Zahlen in 04).
- Tests: `HealerSplitterTests` (15), neue Fälle in `MissionSixTests`, `MissionSevenTests`;
  App: `HealerSplitterAppTests`, `SoundMapTests`, `BattleSpritesTests`.

## 0.41.0 – 17.11.2026 (A-1: Laufen) · Bau 62

- **Bögen statt Knicke:** Gegner laufen an jeder Ecke einen Kreisbogen (Radius ein
  halbes Feld). Die Simulation bleibt unverändert; `PathView` legt nur das Bild auf
  den Bogen, auf den Geraden sind Bild und Regel deckungsgleich (höchstens 0,21 Felder
  Abstand in der Ecke, D-144).
- **Eigene Spuren:** Jeder Gegner läuft auf einer festen seitlichen Spur aus seiner
  Kennung, Flitzer und Plünderer breiter, Panzerbestie schmal, der Moorkönig mittig.
  Kein Gänsemarsch mehr.
- **Blickrichtung:** Seitenansicht, von vorn und von hinten nach der Laufrichtung, mit
  kurzem Überblenden. Fehlen die Bilder von vorn oder hinten, bleibt die Seitenansicht
  (D-150). Die neuen Ansichten liefert A-3.
- **Gewicht:** Schatten wird beim Auftreten breiter, Staub an den Füßen, Neigung in die
  Kurve, kurzer Anlauf nach dem Erscheinen. Mit „Bewegung reduzieren“ entfallen Staub,
  Neigung und Anlauf.
- **Kontaktabzug in der CI (D-151):** Jede Mission läuft im Simulator im Zeitraffer, fünf
  Bilder und ein kurzer Film je Mission landen im Artefakt `kontaktabzug`;
  `scripts/kontaktabzug.py` setzt sie zu Bögen zusammen und warnt bei Abweichung vom Weg,
  gestapelten Figuren oder fehlenden Bögen.
- Alle vier Gegner zeigen jetzt wirklich Vorder- und Rückansicht (Bilder aus A-3,
  0.32.0, 0.39.0, 0.40.0).
- Tests: `PathViewTests`, `EnemyLaneTests`, `FacingTests`, `WalkSceneTests`, erweiterte
  `FxMathTests`, E2E `WalkE2ETests`, Skripttest `scripts/tests/test_kontaktabzug.py`.
## 0.40.0 – 17.11.2026 (A-3, Teil 2: die Panzerbestie in 3D)

- **Die Panzerbestie läuft auf vier Beinen:** eigene 3D-Figur nach dem Gemälde (dunkler
  Keiler, Hauer, stahlblaue Platten, goldene Rückenplatte). Die Beine gehen diagonal
  paarweise, der Kopf nickt; beim Treffer ruckt der Kopf hoch, beim Sturz kippt sie auf
  die Seite (D-162). Folgen `walk`, `walkFront`, `walkBack` (je 8), `hit` (3), `die` (6),
  gemeinsame Kamera und Außenlinie. Damit hat jeder Gegner Bildfolgen; die gemalten
  Standbilder bleiben als Rückfall.
- Tests: `BattleSpritesTests` verlangt die Bildfolgen der Panzerbestie (8/3/6, gleich groß
  wie ihr Standbild); `check_assets.py` über den Atlas grün.

## 0.39.0 – 17.11.2026 (A-3, Teil 2: der Flitzer in 3D)

- **Der Flitzer läuft mit Armen und Beinen:** eigene 3D-Figur nach dem Gemälde (lange
  Fühler, roter Schal, Rucksack), vorgekippt und mit weitem Schritt. Folgen `walk`,
  `walkFront`, `walkBack` (je 8 Bilder), `hit` (3, Rumpf knickt zurück), `die` (6, fällt
  vornüber), aus der gemeinsamen Kamera und mit derselben Außenlinie wie Plünderer und
  Moorkönig (D-161). Das gemalte Standbild bleibt als Rückfall.
- Werkzeug: `trellis.py` lädt nur noch das GLB; das Vorschauvideo der Space kommt
  inzwischen mit 403 zurück und brach den Abruf ab.
- Tests: `BattleSpritesTests` verlangt die Bildfolgen des Flitzers (8/3/6, gleich groß wie
  sein Standbild); `check_assets.py` über den Atlas grün.

## 0.38.0 – 17.11.2026 (Kampfplatz Mission 1 als Diorama mit Bauinseln, A-4)

- **Bauinseln** (D-141): Mission 1 baut nur noch auf sechs gestalteten Inseln mit
  41 Feldern statt auf 114 freien Feldern. Neu in der Simulation: `map.zones` mit
  Rechtecken je Insel, `Placement.outsideZone`, `Rejection.outsideZone`
  („Hier ist kein Bauplatz“), `MissionMap.zone(of:)`. Ohne `zones` gilt alles wie bisher;
  die übrigen Missionen und ihre Prüfsummen bleiben unverändert. Eine angehaltene
  Mission 1 aus 0.29 öffnet nicht wieder (Fingerabdruck der Konfiguration), Sterne und
  Fortschritt bleiben.
- **Labor:** Der erste Entwurf der Inseln ließ Blitz allein gewinnen; die ausgelieferten
  Inseln halten alle Balancetests (Zahlen in 04).
- **Eine Kamera** (D-165): 40° orthografisch mit Kabinettstreckung, Sonne 135°/45°, im
  Asset-Vertrag. **Zielmaßstab** (D-166) im Vertrag mit Maßstabsbild.
- **Neuer Kampfplatz Mission 1** aus dem Werkzeug `tools/kampfplatz-3d` (Blender-Diorama aus
  der Missionsdatei, mit FLUX übermalt): Inseln aus Erde mit Steinkante, Landschaft
  zwischen den Inseln, Wald mit Seiten im Winkel der Türme.
- Tests: `BuildZoneTests`, Prüfregeln für Inseln, Mission-1-Budget, App-Test für
  Landschaft, `art-check` für Kamera, Maßstab, Plan und Inselboden.
- [Konzept A-4](docs/konzepte/a-4-diorama-mission-1.md)

## 0.34.0 – 17.11.2026 (A-5, Teil 1: Spezialisierungen als Bilder, gemalte Ringe) · Bau 58

- **Die größte Entscheidung ist auf dem Feld zu sehen:** Salve und Falkenhorst, Gewitterkrone
  und Funkensäule, Moorherz und Fäulnis haben je ein eigenes Turmbild. Gemalt aus dem Bild der
  Stufe 2 (Bild-zu-Bild, Stärke 0,82), damit Stein, Kupferringe und Pilzstiel bleiben und
  oben die Silhouette wechselt. Schatten wie bei jedem Turm aus `turmboden.py` (D-170).
- **Kein Schild „II“/„III“ mehr am Turm:** Stufe 2 zeigt ihr Bild, die Stufe steht auf der Tafel.
- **Gemalter Ring statt Linien** (D-171): Auswahl und Reichweite sind ein goldener Ring aus dem
  Streifen `mark_ring`, zur Laufzeit um den Kreis gewickelt, Rand bei jeder Reichweite gleich
  breit, innen ein leiser Schein. Fehlt der Streifen, zeichnet die Szene die alten Linien.
- Tests: `GroundMarksTests` (kachelbar, Randbreite, Mitte frei, Zwischenspeicher, Szene malt),
  Bild und Schatten je Spezialisierung, kein Schild, E2E meldet `towers=tower_watch_volley`
  und `selection=gemalt`.
- Werkzeug: `ringstreifen.py` (Ring abwickeln), `schatten_schneiden.py` (mitgemalten
  Bodenschatten rechts am Fuß abschneiden), `turmboden.py` kennt Spezialisierungsnamen.

## Dokumente, kein Bau – 16.11.2026 (Gamedesign als Gesamtbild)

- `docs/konzepte/gamedesign-gesamtbild.md`: Kampagne über drei Regionen, Komplexitätsleiter,
  Schwierigkeitskurve aus dem Labor (gemessen gegen Ziel), Wege und Routen, Wiederspielwert.
- Entscheidungen D-146 (fallender Sägezahn), D-147 (mehrere Wege ab M6), D-148 (Veteran-Stufe);
  Roadmap-Pakete A-8 bis A-10.

## Dokumente, kein Bau – 16.11.2026 (Review auf AAA-Niveau)

- **Review von Mechanik, Leveldesign und Grafik** an echten Bildern aus dem Simulator und
  allen Missionsdateien: 28 Befunde nach Gewicht, mit markierten Bildern unter
  `art/review/`. Kern: Karte, Türme und Figuren stehen nicht im selben Raum (mehrere
  Blickwinkel, zwei Malweisen, kein gemeinsamer Maßstab), Figuren laufen nur seitlich und
  im Gänsemarsch, vor dem Kauf ist kein Turm zu sehen, und Bauland ist in jeder Mission
  fast die ganze Karte. [Review](docs/konzepte/aaa-review.md)
- **Konzepte** [Bewegung, Bauen, Stimmigkeit](docs/konzepte/aaa-bewegung-und-bauen.md) und
  [Leveldesign](docs/konzepte/aaa-leveldesign.md) mit Missionsblättern für Region 1,
  Bauinseln, Gelände, Gegnerrollen, Wellendramaturgie und Labor-Kennzahlen.
- **Plan „AAA-Schnitt“** A-1 bis A-7 in der Roadmap; D-140 bis D-143 als Karten an Steffen
  (S26 bis S29), D-144 und D-145 gelten. Neuer Skill `aaa-pruefung`.

## 0.32.0 – 16.11.2026 (A-3, Teil 1: Gegner in drei Blickrichtungen)

- **Plünderer und Moorkönig schauen, wohin sie gehen:** Neben dem Lauf zur Seite gibt es
  jetzt `walkFront` (kommt auf den Betrachter zu) und `walkBack` (geht weg), je 8 Bilder
  mit derselben Schrittfolge. Der Lauf-Code aus A-1 wählt sie nach Wegrichtung; bis dahin
  ändert sich im Spiel nur das Seitenbild.
- **Eine Kamera, ein Licht** (D-140): Die Figuren werden aus 30° statt 12° von oben
  gerendert, im Sonnenstand aus dem Asset-Vertrag (`kamera`, `sonne`). Damit die Mütze des
  Plünderers das Gesicht nicht verdeckt, ist sie nach hinten geschoben.
- **Konturpass:** Jede Figur trägt dieselbe dunkle Außenlinie, 1 Punkt breit
  (`konturPunkte`), gerechnet nach dem Verkleinern statt je Bild verschieden.
- Werkzeug: `figur.py` (Blickrichtungen, Kamera und Sonne aus dem Vertrag, `verformen`),
  `folge.py` (Fuß je Blickrichtung, Konturpass), `konturpass.py`, `bildpaar.py` (Abnahme am
  Bildpaar auf dem Kampfplatz).
- Tests (art-check): Blickrichtungen haben Bildzahl, Größe und Anker der Seitenfolge;
  jede 3D-Figur liegt im Spielraum der gemeinsamen Kamera; erste Bilder jeder Folge haben
  eine dunkle Kontur; Breite und Rundung des Konturpasses. Jede Prüfung einmal rot gesehen.
- Konzept [A-3 Figuren vollständig](docs/konzepte/a-3-figuren-vollstaendig.md), D-160.

## 0.29.1 – 08.11.2026 (Grafik 10: Türme stimmig in der Welt)

- **Türme gehören jetzt zum Ort** (D-120): Sie stehen im Licht ihres Kampfplatzes (warmer
  Nachmittag in Mission 1, grünliche Dämmerung im Sumpf, Mondlicht im Moor), werfen einen
  Schatten nach unten rechts und stehen auf festgetretener Erde aus dem Weg derselben Karte.
  Die Festung bekommt dasselbe Licht.
- **Kein Karomuster mehr auf der Wiese** (D-121, von Steffen entschieden): Bauplätze sind nur zu
  sehen, solange gebaut wird, vor der ersten Welle und mit gewähltem freien Feld. Belegte
  Felder zeigen keins.
- Werkzeug `turmboden.py` (Skill `spielgrafik`) rechnet Schatten und Fundament, ohne Modell.
- Tests: `TowerGroundingTests` (App, zehn Fälle) und `TuermeInDerWelt` (art-check, sechs
  Fälle; der Lichtvergleich einmal rot gesehen mit geändertem Wert für Mission 2).
- Konzept [Grafik 10](docs/konzepte/grafik-10-tuerme-in-der-welt.md), Herkunft in
  `art/spielfeld/ENTSTEHUNG.md`.

## 0.29.0 – 08.11.2026 (UI-02: Turmwerte und Vergleich beim Aufwerten) · Bau 55

- **Die Tafel am Turm zeigt, was er kann** (D-130): vier Kacheln, vorn Schaden pro
  Sekunde (beim Blitzturm über die volle Kette, beim Sporenturm „Bremst um“), dazu
  Schaden, Tempo oder Kette und Reichweite. Mit Volk und Ausrüstung verrechnet. Vor dem
  Bau dieselben Werte.
- **Vorher und nachher**: Beim ersten Tippen auf Aufwerten oder einen Stern zeigt jede
  Kachel alt → neu mit grünem Plus, orangem Minus (zum Beispiel Tempo beim Falkenhorst)
  oder „gleich“, dazu einen wachsenden Balken. Titel „Wachturm → II“.
- **Kampfbilanz je Turm** (D-131): Schaden, Erledigte und Zeit im Kampf, beim Sporenturm
  gebremste Treffer. Die Simulation zählt mit; alte Spielstände bleiben lesbar.
- Wo die Tafel nicht frei liegt (iPhone SE, vier Knöpfe in der Kartenmitte), kommt sie als
  flache Leiste (D-132).
- Tests: `TowerSheetTests`, `TowerTallyTests` (Paket, einmal rot gesehen),
  `TowerStatsTests`, `HudLayoutTests.testStatPanelFitsEveryCellOfEveryMission`,
  `UpgradeE2ETests` erweitert. Konzept [UI-02](docs/konzepte/ui-02-turmwerte.md),
  Karte S24 offen.

## 0.28.3 – 08.11.2026 (Grafik 09: Kampfplatz Bosslichtung) · Bau 54

- **Gemalter Kampfplatz für Mission 7 „Der Moorkönig“**: die Lichtung im Reich des Bosses,
  im Rand hohle Sumpfbäume, Steinkreis, Geweih-Totems, Schlammbecken und eine rostige Krone
  zwischen Knochen, dazu fahles Sturmlicht. Die Lichtung selbst ist frei und hell; der Weg läuft
  als Hufeisen herum (`mission-07.json`).
- Tests: `test_weg_und_wald_liegen_richtig` deckt die Karte ab (einmal rot gesehen mit dem Weg
  von M5b), `testEveryBundledMissionHasItsPaintedGround` um `mission-07` ergänzt.
- Herkunft in `art/karten/ENTSTEHUNG.md`, Konzept
  [Grafik 09](docs/konzepte/grafik-09-bosslichtung-m7.md).

## 0.28.2 – 08.11.2026 (FX 03: der Moorkönig als eigene 3D-Figur)

- **Der Moorkönig hat sein eigenes Gesicht** (D-100, Karte S18 offen): ein breiter,
  gebückter Moortroll mit Wurzelkrone, Moosbart, Laternenstab und Rindenschild, gebaut
  wie der Plünderer (FLUX-Vorlage, TRELLIS, Blender). Die grün eingefärbte Panzerbestie
  entfällt.
- **28 Bilder:** Laufen (8), Zucken (3), Sturz (8), Schild heben (4), Ruf (5). Hebt er
  den Schild, hält er den Schild vor die Brust, bis er fällt; beim Ruf reißt er den Stab
  hoch und kehrt in die Schildhaltung zurück. Ein Treffer-Zucken setzt die Haltung nicht
  zurück.
- **2,3 Felder statt 1,9** (D-101): Bei 1,9 stand er kaum größer als die Panzerbestie.
- Werkzeug: `figur.py` kann mehrere Drehungen je Knochen, Hin-und-zurück-Bewegungen,
  eine Grundhaltung aus einer anderen Folge und entfernt lose Splitter.
- Tests: `BossAppTests` (Schildhaltung, Ruf, Rückkehr zum Laufen), `BattleSpritesTests`
  (jede Gegnerart hat ein eigenes Bild, Folgen des Königs), `check_assets.py`.

## 0.28.1 – 08.11.2026 (Grafik 08: Kampfplätze Tiefes Moor und Tempelplatz) · Bau 52

- **Gemalte Kampfplätze für Mission 6a und 6b** statt der schlichten Karte. 6a „Sumpfpfad II“
  führt tiefer ins Moor: Nacht, blaugrünes Licht, Mangroven, Trauerweiden, leuchtende Pilze.
  6b „Ruinen II“ liegt auf dem Tempelplatz: Mondlicht, Feuerschalen, türkise Kristalle,
  eingestürzte Wände und Treppen. Das Feld bleibt hell, Weg und Gegner sind so gut zu sehen wie in M5.
- Wege unverändert aus `mission-06a.json` und `mission-06b.json`.
- Tests: `test_weg_und_wald_liegen_richtig` deckt beide Karten ab (einmal rot gesehen mit
  dem Weg von M5a), `testEveryBundledMissionHasItsPaintedGround` um `mission-06a`/`-06b` ergänzt.
- Herkunft, Prompts und Seeds in `art/karten/ENTSTEHUNG.md`, Konzept
  [Grafik 08](docs/konzepte/grafik-08-kampfplaetze-m6.md).

## 0.28.0 – 03.11.2026 (P3-4: Mission 7, der Moorkönig) · Bau 51

- **Mission 7 „Der Moorkönig“** ist spielbar und schließt Region 1 ab. Offen nach
  Sumpfpfad II **oder** Ruinen II, Weg vom Grafik-Thread (Hufeisen um die Bosslichtung).
  Alle sechs Spezialisierungen stehen zur Wahl. Werte [HYPOTHESE].
- **Der Boss** (Empfehlung zu Karte S17): langsam, gepanzert, Verlangsamung wirkt nur halb.
  Bei halbem Leben bleibt er stehen und hebt einen Schild: Er nimmt keinen Schaden und
  ruft im Takt Flitzer an seiner Stelle. Danach fällt der Schild. Läuft er durch, ist die
  Mission verloren. Wer nur Gruppen- oder nur Einzelschaden baut, verliert an ihm.
- **Darstellung:** Lebensleiste des Bosses oben über der Karte mit Strich an der
  Schildschwelle, Kuppel während des Schilds, Banner beim Auftritt und beim Schild, grüner
  Dunst beim Ruf, tiefe Klänge aus dem Vorhandenen. Bis der Moorkönig gemalt ist, steht
  eine große, umgefärbte Panzerbestie für ihn.
- Kampagne: Weiter führt nach Mission 6 zum Moorkönig und bleibt nach dem Sieg dort.
- Tests: `BossTests`, `MissionSevenTests`, `CampaignTests`, `AppFlowTests`,
  `BossAppTests`, `SoundMapTests`, `FeedbackPlayerTests`, `BossE2ETests`. Labor ohne neue
  Verletzung, Menschenbot 42 % bei Ziel 40 %.

## 0.27.0 – 03.11.2026 (P3-3: Wahl zwischen zwei Spezialisierungen, Mission 6a und 6b) · Bau 50

- **Mission 6a „Sumpfpfad II“ und 6b „Ruinen II“** sind spielbar, Wege vom Grafik-Thread.
  Jeder Turm bietet hier beide Spezialisierungen: Salve oder Falkenhorst, Gewitterkrone oder
  Funkensäule, Moorherz oder Fäulnis. In 6a lohnen eher die Formen des Sumpfpfads, in 6b
  die der Ruinen. Werte [HYPOTHESE].
- **Zwei Sterne nebeneinander** (Karte S15): Erstes Tippen zeigt die Vorschau und
  „Endgültig: … fällt weg“, der andere Stern wechselt nur die Vorschau, das zweite Tippen
  auf denselben kauft.
- **Gewitterkrone ohne Sporen-Vorteil** (Empfehlung zu Karte S16): Mit ihm schlug
  Gewitterkrone plus Sporen in Mission 6 alles andere. Die Krone springt jetzt öfter und
  weiter; in Mission 5a kostet sie 30 statt 45 Gold.
- Kampagne: Weiter führt nach 5a zu 6a, nach 5b zu 6b. Die gemalten Kampfplätze für
  Mission 6 folgen (Grafik 08), bis dahin die schlichte Karte.
- Tests: `MissionSixTests` (für 6a und 6b), `CampaignTests`, `AppFlowTests`,
  `SpecializationControllerTests` (zwei Sterne), `SpecializationE2ETests` (Mission 6a).
  Labor ohne neue Verletzung, Zielwerte M6a/M6b 45 %.

## 0.26.1 – 03.11.2026 (Grafik 07: Kampfplätze Sumpfpfad und Ruinen) · Bau 49

- **Mission 5a „Sumpfpfad“ hat ihren gemalten Kampfplatz:** feuchte Moorinsel mit toten
  Bäumen, Stümpfen, Tümpeln und einer Irrlicht-Laterne im Waldrand, grünliches
  Dämmerlicht, olives Moorgras. Das Feld bleibt Gras und Weg, überall bebaubar.
- **Mission 5b „Ruinen“ ebenso:** Ruinenhof mit Torbogen, Säulen und Steinbecken, kühles
  Abendlicht, der Weg wie aus Steinplatten.
- Werkzeug: `kampfplatz.py` mit `DEKO_BREITE`, hohe Deko wird nach ihrer Höhe bemessen
  (ragte sonst über Bauzellen). Kunstprüfung: Wegvorschläge müssen spielbar sein.
- Werkzeug: Apple-Lesezugriffe bei Serverfehlern wiederholt.
- Tests: `test_wegvorschlaege_sind_spielbar`, hohe Deko in `test_deko_nur_im_rand`,
  `testEveryBundledMissionHasItsPaintedGround` mit Mission 5a und 5b.

## 0.26.0 – 03.11.2026 (P3-2: Mission 5b „Ruinen“ mit Falkenhorst, Funkensäule, Fäulnis) · Bau 48

- **Mission 5b „Ruinen“** ist spielbar, der zweite Weg nach Mission 4: Panzerbestien in
  jeder Welle, Weg durch das Becken, den der Grafik-Thread vorgeschlagen hat. Werte [HYPOTHESE].
- **Drei neue Spezialisierungen** (D-078): **Falkenhorst** (Wachturm: weiter, schwerer Schuss,
  langsamer), **Funkensäule** (Blitz: ein schwerer Schlag, springt nur einmal weiter, lädt
  langsamer), **Fäulnis** (Sporen: was der Puls verlangsamt, nimmt so lange von allen Türmen
  mehr Schaden). Die Fäulnis teilt sich den Zustand mit dem Mondmal der Elfen; beide
  zusammen addieren sich nicht.
- Kern: Feld `vulnerableFactor`, negative `extraJumps` (Kette bleibt ≥ 0), Prüfung beim Laden.
- Tests: `RuinSpecializationTests`, `MissionFiveBTests`, App-Test für das Angebot in M5b,
  E2E „Sporenturm zur Fäulnis“; Kampagne, Ablauf und Labor kennen Mission 5b.
- Offen für den Spieltest (04): Funkensäule schwer abzustimmen, Bank lohnt in den Ruinen kaum,
  Elfen passen besonders gut zur Fäulnis.

## 0.25.0 – 03.11.2026 (P3-1: Spezialisierungen und Mission 5a „Sumpfpfad“) · Bau 47

- **Stufe 3:** Ein Turm auf Stufe 2 lässt sich auf dem Sumpfpfad spezialisieren, je Turm
  eine Wahl (Steffens Karte S14 „Je Weg drei, Wahl ab M6“, D-077): **Salve** (Wachturm,
  zwei Ziele je Schuss), **Gewitterkrone** (Blitz springt öfter und weiter, gebremste Ziele
  schwächen ihn nicht), **Moorherz** (Sporen mit größerem Kreis, bremsen stärker und länger).
  Im Kreismenü steht dafür ein Stern an der Stelle von „Aufwerten“, zweimal tippen, die
  Tafel warnt „Endgültig“. Schild „III“ am Turm. Verkaufen erstattet 70 % von allem.
- **Mission 5a „Sumpfpfad“** nach Mission 4: Flitzerschwärme auf einem Mäander-Weg,
  den der Grafik-Thread für den gemalten Kampfplatz vorgeschlagen hat. Werte [HYPOTHESE].
- Kern: Befehl `specialize`, `Specialization`, Abschnitt `specializations` der
  Missionsdatei mit Prüfung beim Laden; Mitspieler und Labor spezialisieren mit.
- Tests: `SpecializationTests`, `MissionFiveATests`, `SpecializationControllerTests`,
  E2E `SpecializationE2ETests`; Kampagne, Ablauf und Labor kennen Mission 5a.
- Bau 47 ist VALID und in der Gruppe „Team“; der Lauf meldete trotzdem Rot, weil Apple
  danach beim Lesen der Gruppen einmal mit HTTP 500 antwortete. Die Wiederholung dafür in
  `scripts/apple.py` kommt mit der nächsten App-Änderung, weil sie sonst einen eigenen Bau auslöst.

## 0.24.1 – 03.11.2026 (Korrektur: 0.24.0 im Release-Bau) · Bau 46

- **0.24.0 ließ sich für TestFlight nicht übersetzen** (Bau 45 gescheitert): Die Prüfung
  „Mission 1 zeigt den Einstieg“ stand versehentlich im Teil, den es nur im Testbau gibt.
  Sie gilt jetzt in jedem Bau; das Verhalten ist unverändert.
- CI: neuer Schritt „App als Release übersetzen“, damit so etwas schon im PR auffällt.

## 0.24.0 – 03.11.2026 (P2-8: Synergie sichtbar, Einstieg ohne Erklärtext) · Bau 45 gescheitert (Release übersetzte nicht, siehe 0.24.1)

- **Sporenfunke sichtbar:** Trifft der Blitz einen verlangsamten Gegner, leuchtet das
  Kettenglied grün-türkis und dicker, am Ziel platzen Sporenwölkchen mit Ring und
  Lichtpunkt. Beim ersten Funken jeder Mission springt „Sporenfunke!“ auf, beim
  allerersten einmal mit dem Satz „Gebremst rücken sie zusammen – der Blitz trifft mehr.“
- **Verlangsamt lesbar:** grüner Sporenschimmer unter jedem gebremsten Gegner.
- **Einstieg ohne Erklärtext** (Steffens Wahl auf Karte S13: „nur wenn man zögert“, D-076):
  In Mission 1 zeigt eine Hand auf eine gute Bauzelle, wenn 6 s lang kein Turm steht,
  danach ein Pfeil auf „Nächste Welle“, wenn der Knopf 5 s unberührt bleibt. Jedes
  Zeichen einmal je Gerät, Tippen überspringt, nichts wird abgefangen. Wer Mission 1
  schon gewonnen hat, sieht sie nicht. Neuer Schalter „Hinweise“ in den Einstellungen.
- Kern: `MissionMap.bestCell` (vorher privat im Mitspieler), Hand und Mitspieler
  wählen Zellen auf dieselbe Art.
- Tests: `BattleGuideTests`, `BestCellTests`, neue Fälle in `FxDirectorTests` und
  `BattleSpritesTests`, E2E `GuideE2ETests`; `EffectsE2ETests` zählt Funken und Wort.

## 0.23.0 – 03.11.2026 (P2-11: Blitz allein verliert Mission 2 und 3) · Bau 44

- **Mission 2 und 3:** Flitzer laufen 2,6 statt 2,2 Felder je Sekunde, Mission 2 hat
  dazu 10 % mehr Lebenspunkte je Welle. Wer nur Blitztürme baut, verliert jetzt beim
  ersten Spielen (D-071); Mischungen gewinnen weiter, die Bank bleibt eine Wahl.
  Gebaut mit der Empfehlung der Karte S11 (D-075). Mission 2 ist dadurch spürbar
  schwerer, Mission 4 bleibt unverändert.
- Balance-Labor: die vier bekannten Befunde zu Mission 2 und 3 sind gestrichen, übrig
  bleibt Mission 1 mit Elfen.
- Tests: `BalanceTests.monocultureLosesOnEveryFirstPlay` prüft D-071 für jede Mission
  mit jedem Volk (rot mit den alten Werten).

## 0.22.0 – 03.11.2026 (P2-2: Fortsetzen nach App-Neustart) · Bau 43

- **Eine laufende Mission geht nicht mehr verloren.** Geht die App in den Hintergrund,
  wird die Mission gesichert. Beendet iOS die App danach oder startet das Telefon neu,
  öffnet die App direkt in dieser Mission, angehalten, mit „Hier warst du stehen
  geblieben.“ auf der Pausentafel. Gebaut ist die Empfehlung der Karte S12 (D-074).
- Hat ein Update die Mission geändert oder ist der Stand beschädigt, beginnt sie neu,
  mit Hinweis (D-022). „Zurück“ aus der Schlacht beendet die Mission wie bisher.
- Spielstand Schema 3 (`battle`), Migration aus Schema 2 ohne Verlust; der gesicherte
  Zustand wird vor dem Fortsetzen gegen die Mission geprüft. Grenze der Datei 512 KB.
- Ein stehendes Bollwerk wird nach einer Größenänderung und beim Fortsetzen wieder
  gezeigt.
- Tests: `SuspendedBattleTests` (Determinismus über das Speichern, Prüfregeln, Migration,
  Fingerabdruck), Fortsetzen in `AppFlowTests`, `ResumeE2ETests` in der echten App
  (Home, Beenden, neu öffnen).

## 0.21.1 – 03.11.2026 (P2-6b: Balance-Labor, Grundstock) · Bau 42

- **Werkzeug, die App spielt sich unverändert.** `oddlings-balance` lässt gierige,
  zufällige und menschenähnliche Bots alle vier Missionen beim ersten Spielen durchspielen
  und schreibt einen Bericht (Markdown, CSV). Bot-Eigenschaften und Zielwerte in
  `labor.json`, vorläufig nach D-073.
- **CI**: Stufe pr im Linux-Job, rot bei neuer Dominanz, siegreicher Monokultur,
  ungenutztem Turm oder verletzter Invariante; Bericht in der Zusammenfassung und als
  Artefakt `balance-labor`.
- **Erster Befund**: Blitz allein gewinnt Mission 2 und 3 beim ersten Spielen (gegen
  D-071), Blitz + Sporen dominiert Mission 1 bei Elfen. Stehen als bekannte Befunde mit
  Grund im Labor; Karte an Steffen, wie behoben wird.
- Tests: `LabTests` (8, jeder einmal rot gesehen); der Bot der `BalanceTests` lebt jetzt
  im Labor, keine zweite Umsetzung. `regeln-pruefen.sh` erlaubt dem Labor nur die
  eigenen Module.

## 0.21.0 – 02.11.2026 (R-7b: Schmiede mit Erz) · Bau 41

- **Erz**: Jeder Sieg gibt 4, jeder neue Stern 7 dazu, eine Niederlage nichts. Die
  Ergebnistafel nennt den Ertrag („+25 Erz“). Gebaut mit den drei Empfehlungen (D-072),
  die Karten an Steffen sind noch offen.
- **Schmiede** als dritter Reiter im Avatar-Menü: erhaltene Stücke auf Stufe II
  (20 Erz) und III (40 Erz), jede Stufe mit etwas mehr Bonus. Die Stufe gilt ab der
  nächsten Mission, Bestand und Stufen stehen im Spielstand und werden beim Laden geprüft.
- Stufe I ist etwas schwächer als die Stücke aus 0.19.0, damit Stufe III unter
  +10 % bleibt (D-069); Prozente stehen jetzt mit einer Nachkommastelle.
- Tests: `ForgeTests` und Spielstand im Kern, Balance mit Stufe III, Erz und Schmieden
  in `AppFlowTests`, Schmiede und Ergebnistafel in den E2E-Tests.

## 0.20.0 – 02.11.2026 (P2-10: Mission 4 mit gepanzerter Panzerbestie)

- **Mission 4 „Ruinenrand“** spielbar, nach dem Sieg in Mission 3 offen: U-förmiger
  Weg auf dem gemalten Kampfplatz (D-081), zehn Wellen mit Panzerbestien ab Welle 2,
  Welle 6 nur Panzerbestien. Aufwerten, Bank und Bonus wie in Mission 3.
- **Rüstung** (K7, D-087, Entscheidung S8 steht noch aus): Die Panzerbestie zieht
  in Mission 4 von jedem Turmtreffer 8 ab, ein Viertel bleibt immer. Viele kleine
  Treffer verlieren viel, der aufgewertete Wachturm wenig. Der Steinregen schlägt
  durch, das Mondmal vervielfacht, was durchkommt. Mission 1 bis 3 bleiben unverändert.
- Graues Schild an gepanzerten Gegnern, heller Funke und tieferer Trefferklang, wenn
  die Panzerung schluckt, Hinweis beim ersten gepanzerten Gegner.
- Mitspieler und Balance-Bot richten aufgewertete Wachtürme gegen Panzerung auf
  „stärkster“.
- Tests: `ArmorTests`, `MissionFourTests` im Kern, Schild, Klang und Ablauf in der
  App, `ArmorE2ETests` in der echten App.

## Dokumente, kein Bau – 02.11.2026 (Bauten 38 und 39)

- Bau 38 (0.18.0) und Bau 39 (0.19.0) von Apple als VALID gemeldet, in Roadmap und
  Stand eingetragen.
- Konzept [R-7b Schmiede](docs/konzepte/r-7b-schmiede.md) mit drei offenen Karten an
  Steffen (Karte S9 in der Roadmap).

## 0.19.0 – 02.11.2026 (R-7a: Ausrüstung aus festen Belohnungen) · Bau 39

**Neu**
- Das Avatar-Menü hat Reiter: „Talente“ und neu „Ausrüstung“. Drei Plätze (Banner für
  Türme, Amulett für die Festungsfähigkeit, Siegel für die Kasse), je zwei Stücke.
  Jedes Stück nennt seinen Bonus in Prozent; noch nicht erhaltene stehen gesperrt da
  und sagen, woher sie kommen (D-066, D-070).
- Feste Belohnungen ohne Zufall: Mission 1 gibt mit einem, zwei und drei Sternen
  Wachbanner, Beutelsiegel und Flinkes Amulett; Sturmbanner, Mondamulett und
  Schatzsiegel kommen mit 9, 15 und 21 Sternen der Region.
- Ein neues Stück wandert auf einen freien Platz, das Avatarschild meldet „Neue
  Ausrüstung“. Anlegen und Ablegen per Tippen kostet nichts und gilt ab der nächsten
  Mission.

**Regeln**
- Werte in `Balance/equipment.json`, Prüfung beim Laden (`EquipmentTable.issues`).
  Besitz wird nicht gespeichert, sondern aus den besten Sternen abgeleitet; der
  Spielstand hält nur die Belegung und verwirft kaputte Kennungen einzeln.
- Volle Ausrüstung hebt die Reserve gemessen um 3 bis 9 %, höchstens erlaubt sind
  10 % (D-069). Beim ersten Spielen verliert jede Monokultur außer Wachtürmen (D-071).

**Tests**
- Kern: Besitz, Belegung, Boni nur auf ihre Felder, Prüfung der Tabelle, Laden,
  Amulette halten jede Fähigkeit gültig, Obergrenze je Volk und Talentwahl,
  Monokultur beim ersten Spielen (alle rot gesehen).
- App: Belohnung, Anlegen, Ablegen, Neustart, Texte. E2E: Reiter „Ausrüstung“,
  Anlegen und Ablegen, Belegung übersteht den Neustart, nichts überlappt.

## 0.18.0 – 02.11.2026 (P2-6: Mission 3 mit Aufwertungen) · Bau 38

- **Mission 3 „Pilzhain“** spielbar, nach dem Sieg in Mission 2 auf der Kampagnenkarte
  offen: Weg mit Haarnadel auf dem gemalten Kampfplatz (D-081), zehn Wellen etwas
  härter als in Mission 2, Welle 6 mit zwei Panzerbestien. Zwergenbank und Bonus fürs
  frühe Rufen wie in Mission 2.
- **Aufwerten auf Stufe 2**: Turm antippen, Aufwerten zweimal tippen. Die Tafel sagt,
  was Stufe 2 bringt, der Kreis zeigt schon die neue Reichweite. Wach- und Blitzturm
  treffen härter, der Sporenturm verlangsamt stärker in größerem Kreis. Eigenes Bild
  für jeden Turm der Stufe 2, Schild „II“, Klang und Stoß beim Aufwerten.
- **Zielwahl** ab Stufe 2 für Wach- und Blitzturm: Erster, Letzter, Stärkster, ein
  Tippen schaltet weiter, kostet nichts. Der Blitz beginnt seine Kette am gewählten Ziel.
- Stufe 2 steht als Faktoren in der Missionsdatei (D-084), damit Volk und Ausrüstung
  in beiden Stufen wirken. Mission 1 und 2 bleiben unverändert.
- Tests: Aufwerten, Zielwahl und Mission 3 im Kern, `UpgradeControllerTests` und
  Kreismenü auf jeder Zelle von Mission 3 in der App, `UpgradeE2ETests` mit echtem Tippen.

## Dokumente, kein Bau – 02.11.2026 (Mission 3 nach R-7a, D-085)

- Steffen hat Karte S7 entschieden: nach der Ausrüstung kommt Mission 3 mit
  Aufwertungen (D-085). Karte aus Roadmap und Stand gestrichen.

## Dokumente, kein Bau – 02.11.2026 (Karte S7: was nach R-7a kommt)

- Neue Entscheidungskarte für Steffen in Roadmap und Stand eingetragen (D-067).

## Dokumente, kein Bau – 01.11.2026 (Bau 37)

- Bau 37 (0.16.1) von Apple als VALID gemeldet, in Roadmap und Stand eingetragen.

## 0.16.1 – 01.11.2026 (Grafik 06: Kampfplätze für Mission 2 bis 4) · Bau 37

- **Mission 2 hat ihren gemalten Kampfplatz**: eine Lichtung am alten Zwergenstollen,
  Morgenlicht, Lore, Holzstapel und Erz im Waldrand. Statt der gezeichneten Weglinie
  liegt der Weg jetzt gemalt im Gras, wie in Mission 1.
- **Kampfplätze für Mission 3 (Pilzhain) und Mission 4 (Ruinenrand)** liegen schon im
  Katalog, auf den Wegen aus dem Vorschlag (D-081). Sie erscheinen, sobald die
  Missionen gebaut sind.
- Höhle der Goblins in jeder Mission dieselbe wie auf der Kampagnenkarte; Deko nur im
  Wald, nie auf einem Bauplatz.
- Werkzeug: `kampfplatz.py` mit Deko und Lichtton je Mission, `ebene.py` legt Höhle und
  Deko nach dem Übermalen wieder auf, `ausgleichen.py` gleicht Flecken im Gras aus.
  Kunstprüfung für jeden Kampfplatz, App-Test für den Boden jeder Mission.

## Dokumente, kein Bau – 01.11.2026 (Bauten 34 und 35)

- Bau 34 (0.13.0) und Bau 35 (0.15.0) von Apple als VALID gemeldet, in Roadmap
  und Stand eingetragen.

## 0.16.0 – 01.11.2026 (P2-5: Mission 2 mit Zwergenbank) · Bau 36

- **Mission 2** spielbar, nach dem Sieg in Mission 1 auf der Kampagnenkarte offen:
  eigener Weg mit ruhigen Feldern für Banken, zehn Wellen, etwas härter als
  Mission 1. Alle Werte [HYPOTHESE] bis zum Spieltest (D-080).
- **Zwergenbank** als vierter Knopf im Kreismenü, nur in Missionen mit Bank: zahlt
  ab 20 s nach dem Bau alle 4 s 5 Gold, bis 300; höchstens zwei. Infotafel nennt
  Ertrag und in Orange den Preis des Wartens; Füllbalken an der Bank, „+5“ bei
  jeder Auszahlung, leer wird sie grau. An der Höchstzahl zeigt der Knopf „2/2“.
- **Bonus fürs frühe Rufen** (D-009): Der Welle-Knopf trägt das Gold, das Rufen
  jetzt bringt (0,5 je eingesparter Sekunde); beim Rufen steigt es an der
  Goldanzeige auf. Mission 1 bleibt ohne Bonus und ohne Bank.
- Kern: `BankConfig` als eigener Abschnitt (D-083), `TowerKind.bank` und
  `.combat`, Ereignisse `bankPaid`, `bankEmptied`, `earlyCallBonus`, Ablehnung
  `limitReached`, Prüfung der neuen Felder; alte Spielstände lesen sich weiter.
- Tests: `BankTests`, `EarlyCallTests`, `MissionTwoTests` (Balance in
  [04](docs/game-design/04-economy-and-balance.md#mission-2--ergebnis-der-prüfung-0160-hypothese)),
  `BankControllerTests`, vier Knöpfe in `HudLayoutTests`, `BankE2ETests`;
  `CampaignE2ETests` startet jetzt Mission 2. Testschalter `--e2e-knoten`.
- Ton (mit 0.15.0 zusammengeführt): Auszahlung der Bank und Bonus fürs frühe Rufen
  klingen als leise Münze, die leere Bank bleibt stumm (`SoundMapTests`).
- `scripts/swift-linux.sh`: `/etc/os-release` überschrieb die Swift-Version.

## 0.15.0 – 01.11.2026 (P2-3: Ton und Musik), Bau 35

**Neu**
- Klänge an den Spielereignissen: Bauen, Verkaufen, Schüsse je Turm (der Blitz
  steigt mit jedem Sprung um einen Halbton), Treffer, Verlangsamung, Kombination,
  Gegnersturz mit Münze, Durchbruch, Wellengong, Steinregen, Mondmal, Bollwerk.
  30 Dateien, je Klang bis zu drei Fassungen und leicht gestreute Tonhöhe, damit
  nichts maschinell klingt. Ein Begrenzer hält gleichzeitige Stimmen je Klang knapp.
- Musik in fünf Lagen: Menü, Kampf, letzte Welle, Sieg, Niederlage, mit Überblendung.
  Pause dämpft die Musik, eigene Musik vom iPhone hat Vorrang, der Stummschalter gilt.
- Einstellungen: Regler für Klänge und Musik (statt „Ton folgt“), bleiben gespeichert.
- Nur CC0-Quellen (Steffens Wahl, D-082). Herkunft, Lizenz und Prüfsumme jeder Quelle
  in `art/ton/klaenge.json` und `art/ton/ENTSTEHUNG.md`; gebaut mit `tools/ton/ton_bauen.py`.

**Architektur**
- `App/Audio`: `SoundMap` (Moment → Klang, Musiklage), `SoundLimiter`, `AudioDirector`
  (wie `FxDirector`, liest keinen Spielzustand), `AudioEngine` (AVAudioEngine, `.ambient`).
  OddlingsCore unverändert. Konzept: [p2-3-ton-und-musik](docs/konzepte/p2-3-ton-und-musik.md).

**Tests**
- App-Tests für Zuordnung, Begrenzer, Regie, Dateien und Einstellungen; zwei
  Ende-zu-Ende-Fälle (`SoundE2ETests`: Musiklage und alle Klanggruppen im Demo-Kampf,
  Regler überleben den Neustart). CI: `tools/ton/ton_pruefen.py` lässt nur CC0 und
  gelistete Dateien durch.

## Dokumente, kein Bau – 01.11.2026 (Reihenfolge nach R-6: Mission 2 jetzt, D-080)

- Steffen hat entschieden: Mission 2 mit Zwergenbank kommt jetzt, der Spieltest
  WP-15 läuft parallel und korrigiert die Werte danach (D-080). Roadmap „Als
  Nächstes“ und Stand umgestellt, Karte S6 erledigt.
- Nummernblock D-080 bis D-089 an die Projektplanung vergeben.
- Konfliktmarken aus dem Zusammenführen von #52 und #53 in `CHANGELOG.md` und im
  Entscheidungsprotokoll entfernt; `scripts/regeln-pruefen.sh` bricht jetzt bei
  Konfliktmarken in eingecheckten Textdateien.

## Dokumente, kein Bau – 01.11.2026 (Bau 33, Konzept R-7 Ausrüstung)

- Bau 33 (0.12.0) von Apple als VALID gemeldet, in Roadmap und Stand eingetragen.
- Konzept [R-7 Ausrüstung](docs/konzepte/r-7-ausruestung.md): drei Plätze (Banner,
  Amulett, Siegel), nie gegen Echtgeld, keine Zufallstruhen.
- D-069: volle Ausrüstung macht den Avatar höchstens +10 % stärker.
- D-070: Ausrüstung kommt aus festen Belohnungen (R-7a) und einer Schmiede mit
  Spielwährung (R-7b, eigenes Konzept).

## 0.13.0 – 01.11.2026 (FX 02: Plünderer mit Gliedmaßen), Bau 34

**Neu**
- Der Plünderer geht, zuckt bei Treffern und stürzt als echte Figur mit Armen und
  Beinen: 17 Bilder aus einem 3D-Modell (Gehen 8, Treffer 3, Sturz 6), im
  Comic-Stil des Gemäldes. Von Steffen am Bild freigegeben (D-051).
- Das Laufbild folgt der gegangenen Strecke (`FxMath.walkFrame`), nicht der Zeit:
  bei 2× und bei Pause passt der Schritt zum Weg. Gegner ohne Bildfolge bleiben
  Gemälde und hüpfen wie bisher.
- `FxDirector` spielt Treffer- und Sturzbilder (Zähler `flinches`, `falls` für E2E).

**Werkzeuge**
- `tools/figuren-3d`: TRELLIS-Modell aus einer gemalten Vorlage, Skelett aus
  `rig.json`, Comic-Look (Sättigung, Eigenlicht, Umriss, Randlicht), `folge.py` legt
  Bildfolgen mit einem Maßstab in den Atlas. `angleichen.py` gleicht Farben an das
  Gemälde an (D-052).
- `check_assets.py` prüft Bildfolgen auf Lücken (Vertragsfeld `folge`).

**Tests**
- App: Bildwahl je Strecke, Unabhängigkeit von der Bildrate, Phase, Treffer- und
  Sturzfolge im Director, Plünderer hat Bildfolgen. E2E prüft `flinches` und `falls`.
- Grafik: Angleichen, Bildfolge vollständig, mit Lücke, zu lang (rot gesehen).

## Dokumente, kein Bau – 27.10.2026 (Architektur, Design und Roadmap nachgezogen, D-067)

- Architektur auf den Stand 0.12.0: Module der App, Kerndateien, Datenfluss beim
  Missionsstart, Grafikwerkzeuge; Datenmodelle mit Kampagne und Spielstand;
  Teststrategie mit allen 27 Ende-zu-Ende-Fällen und Testschaltern.
- Design: Avatar-Menü (D-065) und Ausrüstung (D-066) in 03, 05, 06; Schirmfolge,
  Avatar-Aufbau und Avatar-Menü in 07; Kampfplatz, Festung, Porträts und 3D-Weg in
  den Art-Dokumenten.
- Roadmap als gemeinsame Arbeitsliste: Phasen mit Stand, „Wartet auf Steffen“,
  „Als Nächstes“, alle Auslieferungen mit Version und Bau. Status und Register neu.
- Regel D-067: Doku wächst mit jeder Auslieferung, Entscheidungskarten werden sofort
  gemeldet. `regeln-pruefen.sh` prüft die neueste Version in `CLAUDE.md`, `status.md`
  und Roadmap sowie jeden App-Ordner und jede Kerndatei in der Architektur (rot gesehen).

## 0.12.0 – 27.10.2026 (R-6: Avatarrang mit Talentwahl), Bau 33

**Neu**
- Avatarrang (D-064, D-065, [Konzept](docs/konzepte/r-6-avatarrang.md)): fünf Ränge,
  alle 6 Sterne einer (aus den besten Sternen je Mission), als römische Ziffer am
  Avatarschild. Mit nur Mission 1 bleibt es vorerst bei Rang I.
- Avatar-Menü als eigener Schirm, über das Schild im Hauptmenü oder auf der Karte:
  links der Charakter mit Porträt, Rang und Sternbalken, rechts vier Talentreihen je
  Volk. Jeder Rang schaltet eine Reihe mit zwei gleich starken Spielarten der
  Volksfähigkeit frei; Umstellen kostet nichts.
- Nach einem neuen Rang trägt das Schild „Neues Talent“, bis das Avatar-Menü offen war.

**Geändert**
- `races.json` bekommt `rankStars` und je Volk vier Talentreihen (Faktoren auf die
  Fähigkeit). Der Spielstand merkt sich die Wahl im Avatar; Schema bleibt 2, eine
  kaputte Wahl kostet nur die Wahl.

**Tests**
- Kern: `SaveGameTests.testTalentChoiceSurvivesTheSaveFile` (Wahl übersteht die Datei,
  kaputte Wahl kostet nur die Wahl), `TalentTests` (Rang an den Schwellen, wirksame Wahl, Faktoren, Prüfung,
  Laden), `BalanceTests.talentsStayEven` (31 Kombinationen je Volk nah an der Mitte, die
  Mitte nah an der Grundform; Werte in 04). Die Kerntests laufen in der CI im
  Release-Bau.
- App: Rang schaltet ein Talent frei und prägt die Mission; Texte nennen jede Spielart.
- E2E: drei Sterne per Testschalter plus Sieg bringen Rang II, Avatar-Menü, Seite B
  wählen, zurück, Neustart behält die Wahl; Überlappungsprobe des Menüs.

## 0.11.1 – 27.10.2026 (Grafik 05: Kampfplatz und Festung), Bau 32 (VALID)

**Neu**
- Der Kampfplatz ist eine Lichtung im Flüsterwald, aus denselben gemalten Teilen
  wie die Kampagnenkarte: Waldrand bis an den Bildschirmrand (4 Zellen links und
  rechts, 2 oben und unten, auf iPhone und iPad ohne leere Streifen), Weg mit runden Ecken, die
  Goblinhöhle am Wegeingang, warmes Licht und Baumschatten.
- Neue Festung: Zwergenfeste mit zwei Ecktürmen, Fackeln und Bannern, im Stil
  der Türme. Sie steht im rechten Rand und verdeckt keine Bauzelle.
- Gemalte Porträts für die Avatarwahl: drei Zwerge, drei Elfen (statt Volkssymbol
  im Kreis).

**Behoben**
- Die Festung war unsichtbar: Boden und Festung hatten dieselbe `zPosition`, und
  mit `ignoresSiblingOrder` lag der Boden oben.

**Tests**
- App: Boden deckt die ganze Szene (iPhone und iPad, mit und ohne Kopfleiste),
  Festung über Boden und Bauzonen, Festung über keiner Bauzelle. Kunstprüfung:
  Vertrag 24 × 13 Zellen,
  Weg im Bild auf der Weggeometrie, Waldrand dunkler als das Feld, Collage legt
  keine Bäume auf Bauzellen. Jedes Avatar-Porträt ist gemalt und quadratisch.

## 0.11.0 – 26.10.2026 (R-5: Avatar einmal am Anfang), Bau 31 (VALID)

**Neu**
- Avatar-Aufbau beim ersten „Spielen“ (D-063, [Konzept](docs/konzepte/r-5-avatar.md)):
  Volk, Porträt und Name. Ein Namensvorschlag steht schon im Feld, der Würfel
  bringt einen anderen. Danach ist das Volk gesetzt und gilt für jede Mission.
- Avatarschild mit Porträt, Name und Volk im Hauptmenü und auf der Missionstafel.
- Porträts: je Volk drei. Bis die gemalten Brustbilder kommen, zeigen Platzhalter
  das Zeichen des Volks in drei Farben.

**Geändert**
- Die Volkswahl auf der Missionstafel entfällt (ersetzt D-061).
- Spielstand Schema 2: `avatar` statt `race`. Ein Stand aus 0.7.0 bis 0.10.x
  behält seinen Fortschritt, der Avatar wird einmal neu aufgebaut. Name und Porträt
  werden beim Laden geprüft; ein kaputter Avatar kostet nur den Avatar.

**Tests**
- Kern: Avatar, Migration von Schema 1, Namens- und Porträtprüfung.
- App: Aufbau genau einmal, Volk prägt die Mission, Porträtkatalog, Namensvorschläge.
- E2E: Aufbau bis zur Mission und Neustart ohne zweiten Aufbau, Zwergenpreis und
  Bollwerk, Überlappungsprobe für Aufbau und Tafel. Neuer Testschalter
  `--e2e-avatar` (nur DEBUG) für Tests, die zur Karte wollen.

## 0.10.3 – 26.10.2026 (Wackliger Fähigkeitstest behoben), Bau 30 (VALID)

**Behoben**
- `AbilityE2ETests.testCastOnPathChargesAndComesBack` schlug auf PR #42 und #43 je
  einmal fehl. Ursache: Der Test lief im zehnfachen Tempo, „lädt“ hielt damit nur
  3,5 s. Im fehlgeschlagenen Lauf brauchte der Test 52 statt 17 s, XCTest wartete
  nach einem Tippen lange auf Ruhe in der App, und als er ablas, war der Knopf
  schon wieder „bereit“. Neuer Testschalter `--e2e-abklingzeit` (nur DEBUG): Der
  Test wirkt bei langer Abklingzeit und ohne Welle. Dass die Fähigkeit wiederkommt,
  prüft `BattleControllerTests` ohne Uhr. Die Völkerprobe nutzt den Schalter auch.
- Die CI legt das ganze Testprotokoll mit Zeitstempeln ins Artefakt `simulator-probe`.

## 0.10.2 – 26.10.2026 (Grafik 04: gemalte Kampagnenkarte), Bau 29 (VALID)

**Neu**
- Gemalte Karte von Region 1 (`map_region01`): Flüsterwald mit Lichtungen unter
  jeder Mission, Erdwegen entlang der Spur, Teichen am Sumpfpfad, Ruinen am
  unteren Pfad und der Goblinhöhle über dem Bosskampf. Ersetzt den gezeichneten
  Ersatzwald.

**Werkzeug**
- `regionscollage.py` setzt die Karte aus gemalten Einzelteilen an die
  Knotenlagen aus `region-01.json`, `zerlegen.py` schneidet Teileblätter.
  `regionsvorlage.py` entfällt: Bild-zu-Bild über die Vorlage traf die Knoten nie.

**Tests**
- Grafikprüfung: kein Baum auf Knoten, Medaille oder Weg (einfarbige Teile), und
  im ausgelieferten Bild liegt unter jedem Knoten eine Lichtung.
- App-Test: Karte im Katalog, Seitenverhältnis wie `CampaignStyle.mapAspect`.

## 0.10.1 – 26.10.2026 (Zwerge: Wachtürme billiger, D-062), Bau 28 (VALID)

**Geändert**
- Die Zwerge haben jetzt einen passiven Zug: Wachtürme kosten bei ihnen 10 % weniger
  (50 → 45 Gold). Das Baumenü zeigt den Zwergenpreis, die Missionstafel nennt den
  Vorteil. Der Wert steht als `costFactor` in `races.json`.
- Balance nachgemessen ([04](docs/game-design/04-economy-and-balance.md)): Mischung
  Zwerge 1,40, Elfen 1,42; reine Wachtürme bei Zwergen 1,31, weiter hinter der Mischung.

**Tests**
- Kern: Preisfaktor je Volk, Rundung, Prüfung beim Laden, Mischung vor Monokultur je Volk.
- App: Baumenü liest den Zwergenpreis; E2E baut als Zwerg einen Wachturm und prüft
  Preis im Ring und Abbuchung.

## 0.10.0 – 26.10.2026 (Bewegung und Effekte, FX 01), Bau 27 (VALID)

**Neu**
- Gegner laufen: Hüpfen im Schritttakt je Gegnerart, Stauchen beim Aufsetzen,
  Wiegen, Vorneigung, Blick in Laufrichtung, Schatten wird in der Luft kleiner.
  Verlangsamte Gegner trippeln langsamer und sind grün getönt.
- Treffer blitzen hell auf, mit Rückstoß; der Lebensbalken hat ein nachlaufendes
  Schadensstück. Tod: Stauchen, Zerplatzen in Rauch und Splittern, drei Münzen
  springen heraus, `+Gold` springt auf.
- Wachturm schießt Pfeile im Bogen (Treffer erst bei Ankunft), Blitzturm einen
  gezackten Kettenblitz Glied für Glied mit leuchtendem Kristall, Sporenturm
  pumpt einen Sporenring aus. Blitz auf verlangsamtes Ziel: Sporenfunke (E2).
- Bau: Turm fällt auf seinen Platz und federt nach, Staubring. Verkauf: Turm
  versinkt in Staub, Münzen. Durchbruch: Festung bebt, Bild wackelt.
  Wellenbanner springt ein, Sieg mit Konfetti. Türme atmen leicht in Ruhe.
- Festungsfähigkeiten: Steinregen warnt mit wachsendem Schatten und pulsierendem
  Ring, Felsen prasseln genau zum Einschlag, Druckwelle, Staub, Splitter und
  Wackeln; Getroffene zeigen kreisende Sternchen, solange sie betäubt sind.
  Mondmal sammelt kühles Licht und leuchtet auf, das Mal am Gegner ist ein
  pulsierender Mond. Bollwerk schießt federnd als Steinmauer aus dem Boden und
  versinkt am Ende in Staub. Die Platzhalter aus 0.8.0 und 0.9.0 sind ersetzt.
- „Bewegung reduzieren" in iOS schaltet Wackeln und Atmen ab.
- Konzept: [fx-01-bewegung-und-effekte](docs/konzepte/fx-01-bewegung-und-effekte.md),
  Entscheidungen D-050 (Effekt-Uhr), D-051 (Gliedmaßen über 3D-Modelle zu Sprite-Blättern, von Steffen gewählt;
  folgt als eigenes Paket).

**Tests**
- `AppTests/FxMathTests`, `FxDirectorTests`, `FxBudgetTests` (ganze Mission bei
  2×: Obergrenze, keine `SKShapeNode`, Rechenzeit je Bild).
- `AppUITests/EffectsE2ETests`: alle Effektarten laufen in der echten App.
- CI-Probelauf misst die Bildrate im Simulator und wird unter 30 Bildern je
  Sekunde rot. Gemessen im Simulator ohne Grafikkarte: zuerst 49 Bilder je Sekunde
  mit einem Haker von 842 ms; seit die Effekttexturen beim Anlegen der Szene vorab
  gezeichnet werden, 59,7 Bilder je Sekunde, längstes Bild 37,9 ms.

## 0.9.1 – 26.10.2026 (Grafik 03: Titelbild und Oberflächensymbole), Bau 26 (VALID)

**Neu**
- Gemaltes Titelbild im Hauptmenü (`ui_keyart_menu`): Festung auf dem Hügel, die
  drei Türme am Weg, Plünderer, Panzerbestie und Flitzer im Anmarsch. Es sind die
  Figuren aus dem Spiel, nicht neu erfunden.
- Gemalte Turmsymbole im Baumenü (`ui_tower_*`), aus denselben Bildern wie auf dem
  Spielfeld.
- Gemalte Symbole für die Kopfleiste (Herz, Gold, Welle, Verkaufen, Pause,
  Horn) liegen im Katalog; die Leiste nimmt sie mit dem nächsten Oberflächenpaket.

**Werkzeug**
- `check_assets.py` prüft Symbole (Quadrat in Punkten, mittig) und große Bilder
  (Gerätepixel für @3x). `regionsvorlage.py` legt die Vorlage der Regionskarte
  aus `region-01.json` an.

**Tests**
- `UIArtTests` (App), neue Fälle in `tools/art-check/tests`; alle einmal rot gesehen.

## 0.9.0 – 26.10.2026 (Völkerwahl Zwerge und Elfen, R-4), Bau 25 (VALID)

**Neu**
- Auf der Missionstafel der Karte stehen Zwerge und Elfen über „Starten“. Ohne
  Wahl gilt der Steinregen. Die Wahl steht im Spielstand. Beide Völker sind
  sofort wählbar, solange nur Mission 1 spielbar ist (D-061).
- Zwerge: Bollwerk. Eine Mauer quer zum Weg, sofort und 4 s lang. Wer sie von
  vorn erreicht, bleibt dort stehen.
- Elfen: Mondmal. Nach 0,5 s nehmen Gegner im Kreis 4 s lang jeden Treffer
  ×1,5. Dazu reichen Sporentürme 10 % weiter.
- Knopf unten rechts mit Bild und Namen je Volk. Mauer, Mal und Effekte sind
  Platzhalter.
- Werte stehen in `Balance/races.json` und gelten als **[HYPOTHESE]**. Beim
  Laden wird die Datei geprüft wie die Missionsdatei.
- Ein passiver Zug der Zwerge fehlt, bis die Zwergenbank kommt. Die Frage an
  Steffen ist offen.
- Konzept: [r-4-voelker](docs/konzepte/r-4-voelker.md).

**Balance**
- Je Volk höchstens +0,1 Reserve, zwischen den Völkern höchstens 0,05. Gemessen:
  Zwerge +0,05, Elfen +0,07
  ([04](docs/game-design/04-economy-and-balance.md#völker-zwerge-und-elfen-r-4-26102026-hypothese)).

**Tests**
- Kern: `BulwarkTests` (5), `MoonMarkTests` (6) und `RaceTests` (6). Dazu
  Wiederholung je Volk, Prüfsumme mit Mauer und Mal und die Völkergrenze in
  `BalanceTests`. Jeder neue Test wurde einmal rot gesehen. Die feste
  Prüfsumme ist neu, weil sie Mauer und Mal mitzählt.
- App: Wahl und Spielstand in `AppFlowTests`, Fähigkeit je Volk in
  `BattleControllerTests`, Mauer und Mal in `BattleSceneTests`, Haptik.
- E2E: `RaceE2ETests`. Dort wird ein Volk gewählt und die Mission gestartet,
  dann die App neu gestartet und ein Bollwerk gesetzt. Ein zweiter Test prüft,
  dass die Tafel mit der Wahl ins Bild passt.
- Zwei ältere E2E-Tests liefen gegen die Uhr der Mission. Sie halten die erste
  Welle jetzt mit `--e2e-erste-welle` zurück (nur im Debug-Bau).

## 0.8.0 – 25.10.2026 (Festungsfähigkeit Steinregen, R-3), Bau 24 (VALID)

**Neu**
- Steinregen (D-025, D-060): Knopf unten rechts, dann auf den Weg tippen. Der
  Wurf rastet am Weg ein, nach 0,8 s schlägt er im Kreis ein, macht Schaden und
  hält Getroffene 1 s an. Danach lädt er 35 s. Daneben gezielt kostet nichts.
  Mission 1 hat ihn, solange sie die einzige spielbare ist. Werte
  **[HYPOTHESE]** bis zum Spieltest.
- Knopf und Effekt sind Platzhalter; Ladering, Zielansicht (Oberfläche) und
  Einschlag (Animation) folgen.
- Konzept: [r-3-steinregen](docs/konzepte/r-3-steinregen.md).

**Balance**
- Gemessen, bevor die Werte feststanden: Die ersten Werte (40 Schaden, 25 s)
  hoben die Reserve um 0,29, erlaubt sind 0,1. Jetzt +0,075
  ([04](docs/game-design/04-economy-and-balance.md#steinregen-r-3-25102026-hypothese)).

**Tests**
- Kern: `AbilityTests` (8), Wiederholung mit Würfen in `DeterminismTests`,
  Grenze der Reserve in `BalanceTests`; jeder einmal rot gesehen. Die feste
  Prüfsumme ist neu, weil sie Anhalten und Fähigkeit mitzählt.
- App: Zielen, Werfen, Laden und Zuschauen in `BattleControllerTests`, Haptik.
- E2E: `AbilityE2ETests` (bereit, daneben gezielt, Wurf, Laden, wieder bereit;
  nach dem Ende kein Knopf).

## 0.7.0 – 25.10.2026 (Spielrahmen R-1 und R-2), Bau 23 (VALID)

**Neu**
- Kampagnenkarte Region 1 „Flüsterwald“ (D-027, D-060): sieben Hauptmissionen mit
  Gabelung nach Mission 4 (Sumpfpfad oder Ruinen), Boss, zwei Nebenmissionen ab 6
  und 15 Sternen. Missionstafel rechts mit Art, Name, Sternen, was die Mission
  lehrt, ihrer Neuheit und dem Grund, warum sie noch zu ist. Mission 1 ist
  spielbar, die übrigen zeigen „gesperrt“ oder „in Arbeit“.
- Sterne nach Leben übrig (1 / ab 15 / alle 20, Grenzen in der Missionsdatei).
- Speicherstand nach D-022: lokal, atomar geschrieben, vorige Fassung bleibt,
  beim Laden geprüft; ein Stand einer neueren App wird nicht überschrieben.
  Gespeichert wird beim Ergebnis, nicht beim Verlassen der App.
- Hauptmenü: „Weiter mit Mission 1“ führt direkt in die nächste Mission, „Spielen“
  öffnet die Karte; nach dem Ergebnis geht es zur Karte zurück.
- Einstellungen mit Vibration an/aus (getrennt vom Spielstand).
- Konzept: [r-spielrahmen](docs/konzepte/r-spielrahmen.md).

**Tests**
- Kern: `StarRatingTests`, `CampaignTests`, `SaveGameTests`, `SaveStoreTests`
  (22 neu, jeder einmal rot gesehen), u. a. kaputte Datei, übergroße Datei,
  neueres Schema, Gabelung, Sternsumme.
- App: `AppFlowTests`, `AppSettingsTests`.
- E2E: `CampaignE2ETests` (Sieg → Sterne auf der Karte → App neu starten → Sterne
  noch da; gesperrte Missionen starten nicht und sagen warum), Einstellung bleibt
  nach Neustart, Weg Menü → Karte → Mission → Karte → Menü. Jeder Oberflächentest
  spielt mit eigenem Spielstand im temporären Ordner.

## 0.6.0 – 25.10.2026 (Spieloberfläche UI 01), Bau 22 (VALID)

**Neu**
- Kreismenü am Feld (D-031): drei runde Turmknöpfe im Bogen mit Preisschild,
  erstes Tippen zeigt Reichweite und Infotafel (Rolle, Zusammenspiel), zweites baut.
  Der Bogen weicht Rändern, Kamera und Home-Leiste aus (`HudLayout`).
- Verkaufen mit zweitem Tippen: „Verkaufen +N“, dann „Sicher?“.
- Zu wenig Gold: Schild „fehlt N“, Gold blinkt, Warnhaptik, kein Befehl.
- Kopfleiste neu: Leben, Gold, Welle mit Symbolen, Zahlen rollen bei Änderung,
  Leben wackeln bei Durchbruch; „Welle N“ mit Countdown-Ring; 2× goldfarben.
- Pausentafel mit Stand, „Weiter“, „Neu starten“ und „Aufgeben“.
- Ergebnistafel mit Band „Sieg!“ bzw. „Die Festung ist gefallen“ und hochzählenden
  Werten: Leben übrig, Dauer, Türme gebaut bzw. Wellen gehalten, Dauer, besiegte Gegner.
- Haptik zu jeder eigenen Handlung (07, Abschnitt 5), beim Zuschauen keine.
- Hauptmenü im Stil der Entwürfe, „Spielen“ groß im Daumenbereich.
- Schriften Lilita One und Nunito (D-032), mit Lizenz und Herkunft in `App/UI/Fonts/`.
- Konzept: [ui-01-hud-und-tafeln](docs/konzepte/ui-01-hud-und-tafeln.md).
- Nach Durchsicht der Bildschirmfotos: Band der Niederlage dunkler (Schiefer statt
  Hellgrau), damit die helle Schrift lesbar bleibt (Kontrast über 6 : 1).

**Tests**
- Neu: `HudLayoutTests` (jede Bauzelle auf vier iPhone-Größen), `FeedbackPlayerTests`,
  `AppFontsTests`; `BattleControllerTests` um Verkaufen mit Bestätigung, Aufgeben,
  Zähler, Dauer, Haptik und Countdown-Ring erweitert.
- E2E: `TablesE2ETests` (Pause, Neu starten, Aufgeben, Bildschirmfotos zum
  Vergleich mit dem Entwurf), Verkaufen mit Bestätigung, „fehlt N“, Werte der
  Ergebnistafel nach Sieg und Niederlage.
- `regeln-pruefen.sh`: keine Schriftdatei ohne Lizenz und Herkunftseintrag.

## Dokumente, kein Bau – 25.10.2026 (Grafik: Konzept Phase 2 und Spielrahmen)

- Konzept [Grafik 02](docs/konzepte/grafik-02-phase-2.md): Bilder für Aufwertungen,
  Spezialisierungen, Zwergenbank, Steinregen, Hauptmenü, Regionskarte und
  Volksbanner, mit Namen, Maßen und Qualitätsprüfung vor der Abgabe.

## 0.5.2 – 25.10.2026 (Grafik), Bau 21 (VALID)

**Neu**
- Gemalte Grafik im Stil „Stylized 3D" (D-016, aus drei Stilmustern gewählt):
  Wachturm, Blitzturm, Sporenturm, Plünderer, Flitzer, Panzerbestie, Festung und
  der Boden von Mission 1 mit eingemaltem Weg. Ersetzen die Platzhalterformen.
- Bildwerkzeug `.claude/skills/spielgrafik` (aus Stack & Siege übernommen),
  ergänzt um Freistellen mit Kontur, Atlas, Bild-zu-Bild und Karten aus der
  Weggeometrie. Konzept: [grafik-01-spielfeld](docs/konzepte/grafik-01-spielfeld.md).
- Art-Direction, Asset-Vertrag, Konzeptblätter der Figuren und Rückmeldung je
  Ereignis unter `docs/art/`.

**Tests**
- CI-Job `art`: 16 Tests der Bildpipeline (Atlas gegen Vertrag, Herkunft,
  Lizenz, Weg der Kartenvorlage) und die Prüfung des echten Atlas.
- `AppTests/BattleSpritesTests`: Bilder gefunden, Maße und Anker, Boden deckt
  die Karte, Weglinie entfällt.

## Dokumente, kein Bau – 25.10.2026 (Bedienung Phase 2, Kreismenü entschieden)

- Bedienung für Aufwerten und Gabelung, Zielwahl, Zwergenbank, Bonus für frühes Rufen und Steinregen ([07](docs/game-design/07-ui-ux.md#8-phase-2-aufwerten-fähigkeit-bank)), Kampagnenkarte nach K4. D-033 entschieden: Steinregen unten rechts, Tempo oben neben der Pause.
- D-031 entschieden: Türme werden im Kreismenü am Feld gewählt, Bauen und Verkaufen per zweitem Tippen ([07](docs/game-design/07-ui-ux.md#bauen)).

## Dokumente, kein Bau – 25.10.2026 (Oberfläche)

**Neu**
- Konzept für Oberfläche und Bedienung: [07-ui-ux.md](docs/game-design/07-ui-ux.md)
  mit Raster je iPhone, HUD-Ecken, Bauen und Verkaufen am Feld, Pause, Sieg,
  Niederlage, Hauptmenü, Richtung der Kampagnenkarte und der Architektur
  (neu `HudLayout` neben `BoardLayout`, `UITheme`, `FeedbackPlayer`; Auswahl und Kopien bleiben im `BattleController`).
- Klickbare Entwürfe aller Schirme: [Oddlings – Spieloberfläche](https://claude.ai/artifact/PKpZrLVV42wje1isSfvB8z).
- Vorschläge D-030 (HUD-Ecken), D-031 (Kreismenü), D-032 (Schriften).

**Tests**: keine, nur Dokumente. Die Tests der Bausteine stehen in 07 und kommen
mit der Umsetzung.

## Dokumente, kein Bau – 25.10.2026

**Neu**
- Projektplanung: Konzepte für Phase 2 und 3 (Aufwertungen mit Gabelung,
  Festungsfähigkeit, Völker, Zwergenbank, Kampagne mit kostenloser Region 1,
  Fortschritt, Speicherstand, Gegner und Bosse, Einstieg, Ton) in
  `docs/konzepte/phase-2-3.md`.
- Register aller offenen Fragen (`docs/production/offene-fragen.md`) und
  Statusübersicht für Steffen (`docs/production/status.md`).
- Roadmap mit Meilensteinen für Phase 1, Entwurf für Phase 2, Ausblick Phase 3
  und den Abhängigkeiten zwischen den Threads.
- Entscheidungen D-020 bis D-023 festgelegt, D-024 bis D-027 Steffen vorgelegt.

**Tests**: neue Prüfung `scripts/links-pruefen.py` im CI-Schritt `regeln`:
bricht ab, wenn ein Verweis in den Dokumenten auf eine fehlende Datei oder
einen fehlenden Abschnitt zeigt oder eine Nummer im Entscheidungsprotokoll
doppelt vergeben ist. Einmal rot gesehen (falscher Anker, falsche Datei,
doppelte Nummer).
- Nummern im Entscheidungsprotokoll vergibt die Projektplanung zentral, in Blöcken je Thread.
- Konzeptdatei liegt nach D-017 unter `docs/konzepte/phase-2-3.md`.

## 0.5.1 – 25.10.2026

**Neu**
- End-zu-End-Tests (D-029): Die CI spielt die App bei jedem PR wie ein Spieler
  durch, mit 13 Fällen in vier Dateien unter `AppUITests/`. Sie decken Menü
  und Zurück ab, Bauen und Verkaufen samt Gold, Vorschau, Ausgrauen,
  Kopfleiste, Welle rufen, Pause, 2×, Niederlage mit Nochmal, Sieg der
  Vorführung und den Wechsel in den Hintergrund. Konzept:
  `docs/konzepte/e2e-tests.md`.
- Die Mission hält an, wenn die App in den Hintergrund geht (D-034, Vorschlag).
- Die CI listet jeden App-Testfall mit Ergebnis. Bisher kürzte sie das
  Protokoll, und man sah nicht, ob ein Testziel gelaufen war.
- Zeitraffer `--e2e-zeitraffer N`, nur im Debug-Bau, damit ganze Missionen im
  Simulator in Sekunden durchlaufen.

**Tests**: Die App-Tests aus 0.5.0 und alle 13 neuen End-zu-End-Fälle sind
jeweils einmal rot gesehen worden, mit Probeläufen mit umgedrehten Prüfungen
(CI-Läufe 40205226937, 40208318048, 40208954005).

**Nachgereicht (nur Dokumente, kein Bau)**: Beobachtungsbogen für den
Spieltest WP-15 in `docs/production/playtests/beobachtungsbogen.md`.

Bau: **20 VALID**.

## 0.5.0 – 25.10.2026

**Neu**
- Mission 1 ist spielbar (WP-12 bis WP-14). Der Startbildschirm hat ein großes
  „Spielen“.
- Bauen: Bauzelle antippen, Turm wählen (zeigt die Reichweite), noch einmal
  tippen baut. Nicht leistbare Türme sind ausgegraut.
- Verkaufen: Turm antippen, „Verkaufen +Erstattung“.
- Abgelehnte Befehle erscheinen als roter Text an der Stelle.
- Kopfleiste: Gold, Leben, Welle n/m, „Nächste Welle“ mit Countdown, 1×/2×,
  Pause, Zurück.
- Ergebnistafel bei Sieg oder Niederlage mit „Nochmal“ und „Zurück“.
- Konzept vor Umsetzung: `docs/konzepte/wp-12-14-spielbare-mission.md`, Regel in
  `CLAUDE.md` und im Skill `arbeitspaket-ausliefern` (D-017).

**Tests**: `BattleControllerTests` (11 Fälle: Auswahl, Vorschau, Bauen,
Verkaufen, Gold, Zuschauen, Welle rufen, Countdown, Pause, 2×, Niederlage,
Neustart). Neues Oberflächentest-Ziel `OddlingsUITests`: bauen und verkaufen
mit echtem Tippen, Kopfleiste und Pause.

Bau: **19 VALID**.

## 0.4.0 – 25.10.2026

**Neu**
- WP-11: Die App zeigt die echte Simulation. Startbildschirm mit „Mission 1
  ansehen“: Ein Mitspieler baut nach der Demo-Bauweise aus der Konfiguration,
  Türme schießen, Blitze springen, Sporen verlangsamen, Gegner laufen den Weg
  entlang, die Festung nimmt Treffer. Neustart und Zurück.
- Fester Takt mit Zwischenbildern: Die Szene rechnet in festen Schritten und
  zeichnet zwischen zwei Zuständen weich, auch bei 2×.
- Platzhaltergrafik nach dem Asset-Vertrag der Grafik: Sobald die gemalten
  Bilder unter ihren Namen im Katalog liegen, ersetzen sie die Platzhalter ohne
  Codeänderung.
- Probelauf im Simulator startet direkt die Mission (`--demo`) und legt ein
  Bildschirmfoto ab.

**Tests**: `AutoplayerTests` (Paket), `BattleSceneTests` (App: Knoten passen
über eine ganze Mission zum Zustand, Neustart räumt auf, 2× macht doppelt so
viele Schritte). Neuer CI-Schritt „App testen“.

Bau: **18 VALID**.

## 0.3.1 – 25.10.2026

**Neu**
- CI-Schritt `regeln` (`scripts/regeln-pruefen.sh`): bricht ab, wenn die
  Simulation mehr als Foundation importiert oder Uhrzeit, Zufall oder Umgebung
  benutzt, bei Netzcode, bei eingecheckten Schlüsseln oder Zertifikaten, bei
  Abläufen ohne festgelegte Rechte und bei fremden Actions ohne festen Commit.
- `CLAUDE.md`: Abschnitt „Qualität und Sicherheit“ und die Absprachen mit Steffen
  (selbstständig arbeiten, Entscheidungen festhalten, Änderungsprotokoll führen).
- Skill `.claude/skills/arbeitspaket-ausliefern`: der Weg von der Änderung bis zum
  VALID-Bau in TestFlight.

**Tests**: Jede Prüfung in `regeln-pruefen.sh` einmal mit einem eingebauten
Verstoß rot gesehen.

Bau: **17 VALID**.

## 0.3.0 – 25.10.2026

**Neu**
- WP-10: Prüfsumme über den ganzen Spielzustand. Gleicher Startwert und gleiche
  Befehle ergeben dieselbe Prüfsumme, auch nach Speichern und Laden mitten in der
  Welle und bei doppelter Geschwindigkeit.
- Balance wird jetzt im Swift-Paket geprüft (`BalanceTests`), mit denselben
  Bot-Bauweisen wie vorher in Python. Die Bauweisen stehen in
  `mvp-mission-01.json` unter `simStrategies`.

**Entfernt**
- Python-Prüfskript `tools/balance-sim` und der CI-Schritt `balance`. Zwei
  Umsetzungen derselben Regeln wären auseinandergelaufen.

**Befund**: Rangfolge der Bauweisen wie in Phase 0, die Abstände sind kleiner,
weil Türme nicht mehr auf schon tote Ziele schießen (Einzelheiten in
`docs/game-design/04-economy-and-balance.md`).

**Tests**: `DeterminismTests`, `BalanceTests`.

Bau: **16 VALID**.

## 0.2.0 – 25.10.2026

**Neu**
- WP-09: Sieg, sobald alle Wellen erschienen und keine Gegner mehr da sind.
  Ein letzter Durchbruch zählt vorher, eine verlorene Festung gewinnt nicht mehr.
- Befehl „Nächste Welle“ (`callNextWave`): startet die nächste Welle sofort und
  schiebt den restlichen Takt mit. Ohne verbleibende Welle wird er abgewiesen.

**Tests**: `VictoryTests` (Sieg, Reihenfolge Durchbruch vor Sieg, Welle rufen).

Bau: **15 VALID**.

## 0.1.1 – 25.10.2026

**Behoben**
- TestFlight-Bau scheiterte seit Bau 6 beim Archivieren: Das Profil wurde über
  die Befehlszeile gesetzt und galt damit auch für das Ressourcenbündel von
  `OddlingsCore`. Es gilt jetzt nur noch für die App.

**Neu**
- Dieses Änderungsprotokoll, rückwirkend ab Phase 0.

Bau: **13 VALID** (Probebau vom Arbeitszweig vor dem Zusammenführen), **14 VALID** (von main).

## 0.1.0 – 25.10.2026

Alles bis hierher lief unter Version 0.1.0.

| PR | Inhalt | Bau |
|---|---|---|
| #12 | WP-08: Sporenturm mit Puls und Verlangsamung | 12 gescheitert (Profil) |
| #11 | WP-07: Blitzturm mit Kettenblitz | 11 gescheitert (Profil, siehe 0.1.1) |
| #10 | Marktanalyse in Doku, Backlog und Roadmap; D-015 Geschäftsmodell | kein Bau |
| #9 | WP-06: Wachturm, Schaden, Belohnung | 10 gescheitert (Profil) |
| #8 | WP-05: Bauen und Verkaufen, Gold | 9 gescheitert (Profil) |
| #7 | Marktanalyse der führenden mobilen Tower-Defense-Spiele | kein Bau |
| #6 | WP-04: Wellen, Bewegung, Festung | 8 gescheitert (Profil) |
| #5 | WP-03: Weggeometrie und Bauzonen | 7 gescheitert (Profil) |
| #4 | WP-02: Paket OddlingsCore, Konfiguration mit Prüfung | 6 gescheitert (Profil) |
| #3 | Bauen mit Xcode 26, damit TestFlight den Bau annimmt | **5 VALID** |
| #2 | WP-01: Technik-Spike (App-Hülle, Leistungsprobe, CI, TestFlight-Ablauf) | 1–3 gescheitert (Einrichtung), **4 VALID** |
| #1 | Phase 0: Designdokumentation, Balance für Mission 1, Backlog | kein Bau |

Bauten 6 bis 12 enthielten in der App nichts Neues gegenüber Bau 5: Die
Simulation ist bis WP-11 nicht an die Darstellung angebunden.
