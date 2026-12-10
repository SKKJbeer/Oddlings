# Teststrategie

Status: **gilt**, umgesetzt bis 0.12.0; Ende-zu-Ende-Tests **[ENTSCHIEDEN D-029]**

## Ebenen

| Ebene | Was | Wo | Wann |
|---|---|---|---|
| Regeltests | Einzelregeln von `OddlingsCore`: Kosten, Zielwahl, Kette, Verlangsamung, Durchbruch, Sieg/Niederlage | `swift test` im Paket | bei jeder Änderung |
| Konfigurationstests | JSON lädt, Validierung greift, ungültige Werte werden abgewiesen | Paket | bei jeder Änderung |
| Determinismus | Gleiche Befehlsfolge → gleiche Prüfsumme des Endzustands; 1× = 2×; Speichern/Laden mitten in der Welle ändert das Ergebnis nicht | Paket | bei jeder Änderung |
| Balancetests | Bot-Bauweisen aus der Konfiguration: „Mischung gewinnt", „nur Sporen verliert", Reserve-Grenzen | Paket | bei jeder Änderung an Werten |
| Balance-Labor | Gierige, zufällige und menschenähnliche Bots spielen jede Mission beim ersten Spielen; rot bei Dominanz, siegreicher Monokultur (auch Wache), siegreicher Masse ab M2 (T-5), ungenutztem Turm, verletzter Invariante, Reserve fern der Schwierigkeitskurve (A-8); Warnungen für Denkprämie, Frühreserve, Zufallsdecke, Siegquote im Band und mit vollem Helden (T-5); Bericht als Artefakt ([P2-6b](../konzepte/p2-6b-balance-labor.md)) | `oddlings-balance --stufe pr` im Job `core-linux` | bei jedem PR |
| Architekturtest | `OddlingsCore` importiert kein SpriteKit/SwiftUI/UIKit | Paket | bei jeder Änderung |
| Darstellung | Szene startet, Knotenzahl folgt dem Zustand | XCTest in der App | im CI auf macOS |
| Oberfläche | Mission starten, Turm bauen, Mission zu Ende spielen (2× Tempo, Bot-Befehle) | XCUITest | im CI, vor TestFlight |
| **Ende-zu-Ende** | Die ganze App wie ein Spieler: Menü, bauen, verkaufen, Welle, Pause, 2×, Sieg, Niederlage, Nochmal, Hintergrund; siehe unten und [e2e-tests.md](../konzepte/e2e-tests.md) | XCUITest (`AppUITests/`) | in der CI bei jedem PR, Pflicht vor TestFlight |
| Spieltest | Menschen, echtes iPhone, Beobachtungsprotokoll | manuell | Ende jeder Phase |

## Regeln

1. **Ein Regeltest pro Regel, mit konstruiertem Fall.** Beispiel Kette: drei
   Gegner im Abstand 1,0, Radius 1,3, Sprünge 4 → genau drei Treffer in der
   Reihenfolge nach Nähe, Schaden 18 / 14,4 / 11,52.
2. **Jeder Test wird einmal rot gesehen.** Regel kurz kaputt machen, Test muss
   fehlschlagen. Ein Test, der nie rot war, beweist nichts.
3. **Balancetests prüfen Beziehungen, nicht exakte Zahlen.** „Blitz + Sporen
   Reserve > nur Blitz Reserve + 0,3" bleibt bei kleinen Wertänderungen stabil;
   „Reserve = 1,42" bricht bei jeder.
4. **Testkonfigurationen sind eigene kleine JSON-Dateien** in den Tests, nicht die
   Missionsdatei. Sonst bricht jede Balanceänderung Regeltests.

## Werkzeuge und Orte

- Swift Testing (`@Test`) oder XCTest im Paket; beides läuft mit `swift test`.
- **CI:** GitHub Actions auf macOS: `swift test` für das Paket, `xcodebuild test`
  für App und Oberfläche. Das Repository ist öffentlich, macOS-Minuten kosten
  deshalb nichts (Stand 25.10.2026). Wird es privat, kosten sie ein
  Vielfaches; dann Oberflächentests nur noch bei Pull Requests.
- Seit WP-01 läuft `.github/workflows/ci.yml`: App-Bau
  und Probelauf im Simulator (starten, 20 s laufen lassen, Bild sichern) auf macOS.
- Seit WP-02 testet die CI OddlingsCore zweimal: unter Linux (Container
  `swift:6.2-noble`, fängt Apple-Importe sofort) und auf macOS vor dem App-Bau.
- **Cloud-Sitzungen** bekommen Swift für Linux über `scripts/swift-linux.sh`
  (Startup-Haken, gemessen am 25.10.2026: läuft, 46 Tests in unter einer
  Sekunde). Das deckt nur das Paket ab; App und Oberfläche baut allein die
  macOS-CI.
- **CI-Jobs heute** (`.github/workflows/ci.yml`): `regeln` (`scripts/regeln-pruefen.sh`:
  Architektur, Sicherheit, Verweise, Doku-Stand nach D-067), `art` (`tools/art-check`;
  seit 0.15.0 auch `tools/ton`: jede Tondatei mit Herkunft und CC0-Lizenz, D-082;
  seit 0.16.1 prüft es jeden Kampfplatz mit `mission` im Vertrag: Weg im Bild auf der
  Geometrie, dunkler Waldrand, Deko nie auf Bauzellen, Wegvorschlag gleich Missionsdatei; seit 0.38.0 für das Diorama (A-4): Kamera, Sonne und
  Maßstab im Vertrag, nichts Hohes auf Weg oder Insel im Plan von `tools/kampfplatz-3d`,
  Inselmitten im Bild sind Erde),
  `core-linux` (Paket unter Linux), `iphone` (Paket im Release-Bau, App-Bau, seit 0.24.1 auch die App im Release-Bau wie für TestFlight,
  `AppTests`, `AppUITests`, Probelauf im Simulator mit Bildschirmfotos und
  Spielstand im Artefakt `simulator-probe`). Zusammengeführt wird nur, wenn alle grün sind.
- **Werkzeugkette (seit 0.69.1, D-400 bis D-404):** alle macOS-Jobs auf dem Bild `xcode-27`;
  `scripts/xcode-waehlen.sh` verlangt das iOS-SDK ab 27, `scripts/simulator-waehlen.py` wählt
  in allen drei Jobs dasselbe gewöhnliche iPhone (Tests in `scripts/tests`).
- **Leistung (L-1, seit 0.67.0):** `PerformanceTests` prüft Vorladen je Mission (jede
  Gegnerart samt Gefolge und Zerfall), Textur- und Schriftvorrat, Tiefen der Gegnerteile
  ohne `SKShapeNode`, das Ersetzen von Bewegungen und die Rechenzeit der Szene in M6a und
  M7 auf der Veteran-Stufe bei 2× (Mittel unter 8 ms, p99 unter 50 ms, Debug im
  Simulator). Der Probelauf meldet p95, p99, Stocker und Ruckler; der Schritt
  „Lastprobe M6a und M7“ (Veteran, 3×, 40 s) schreibt Werte und Ruckler mit Ursache in
  den Bericht des Laufs, ohne zu sperren. E2E: `HUDE2ETests` mit `--e2e-bildrate`.
- Seit WP-10 decken die Swift-Tests Determinismus (`DeterminismTests`: Replay
  mit Prüfsumme, 1× = 2×, Speichern/Laden mitten in der Welle, feste Prüfsumme
  einer kleinen Mission, die Linux und macOS gleich liefern müssen) und Balance
  (`BalanceTests`) ab. Das Python-Prüfskript der Phase 0 ist gelöscht.
- Seit P2-11 (0.23.0): `BalanceTests.monocultureLosesOnEveryFirstPlay` prüft D-071 für
  jede Mission der Region mit jedem Volk und dem, was vor ihr erreichbar ist (`FirstPlay`
  aus dem Labor): Blitz und Sporen allein verlieren, die beste Mischung liegt über 1,1.
- Seit T-3 (0.82.0): `MatchupTests.strongestCounter` (Kern); `MatchupAppTests` (goldene und
  graue Funken je Gegner gedrosselt, Klang hell bzw. dumpf, Zettel nennt den Blitz am
  Plünderer, Tafel nur mit Gegnern der Mission); E2E: Zettel-Label „(Blitzturm stark)“
  (`HUDE2ETests`), Konterreihe `panel.matchups` an der Tafel (`TablesE2ETests`). AppTests 359 (Hauptziel der Bilanz in `MatchupAppTests`, D-455; mit `IceFallAppTests`).
- Seit T-2 (0.81.0): `MatchupTests` (ein Turm zielt über einen immunen Gegner hinweg, die Kette
  springt über ihn, Sporen pulsieren nicht nur für Immune; D-446). Missions- und Balancetests
  sagen das neue Design: Mischungen nach Kontern gewinnen, jede Monokultur verliert, auch der
  Wachturm in M1; Gewitterkrone und Funkensäule gemessen am Schaden, wo reiner Blitz immer
  verliert; Grenzen für Fähigkeit und Volk aus `raceAndAbilityBound` und `reserveNoise`
  (`TestConfig.swift`, D-447). `LabTests.crowdAndDamageShareWarn` (Warnungen `masse` und
  `schaden`, D-450).
- Seit T-1 (0.80.0): `MatchupTests` (Faktor stark/schwach/immun, Reihenfolge vor Rüstung,
  keine Bremse bei Immunität, Durchschlag, Prüfungen, `TowerMatchups`, Fairness);
  `LabTests` misst Masse (`maxAlive`) und Schadensanteile, der Laborbericht zeigt beides je Bauweise.
- Seit 0.84.2: `TacticsLabTests` prüft zusätzlich die Tempo-Befunde (`leerlauf`, `pause`, `erster-treffer`) und ihre Zählung im Lauf, Gedränge als Rot, den Start von M2 mit 4, 6, 5 Gegnern und `BalanceConfig.toughness`; `HeftAppTests` die Wucht zäher Gegner in der Darstellung. Die Kerntests spielen mit `FirstPlay.greedyConfig` = `firstConfig` (Volk und Startheld wie in der App, D-467).
- Seit T-5 (0.84.1): `TacticsLabTests` prüft, dass App und Labor dieselbe Kampfkonfiguration bauen (`BattleSetup`), den erfahrenen Helden (Meisterschaft V), die Bauordnung des Masse-Bots, die Kennzahlen `masse-bot`, `denken`, `frueh`, `mensch` (Band), `erfahren`, `zufall-sieg` und den Lauf bis zu einer Welle (`play(untilWave:)`).
- Seit P2-6b (0.21.1): `LabTests` (Konfiguration deckt jede Mission, Unsinn abgewiesen,
  Menschenbot gesät und langsamer, Bericht unabhängig von der Reihenfolge der Kerne,
  kaputte Balance wird rot, bekannte Befunde nur als Sperrklinke, Invarianten fangen
  kaputten Zustand, zufällige auch ungültige Befehle in allen vier Missionen verletzen
  keine). Der gierige Bot der `BalanceTests` lebt jetzt in `OddlingsLab`. CI-Schritt
  „Balance-Labor (Stufe pr)“ in `core-linux`, Bericht in der Zusammenfassung und im
  Artefakt `balance-labor`.
- Seit A-6 (0.57.0): `TerrainTests` (Anhöhe ×Reichweite auch für Vorschau und
  Spezialisierung, trifft weiter als ohne; Furt bremst und multipliziert sich mit den
  Sporen, Blitz springt aus der Furt weiter; Prüfung beim Laden; Determinismus) und
  `WaveRoleTests` (jede Welle eine Rolle, Auftakt vorn, Finale hinten, genau eine
  Spitze, alle neun Missionen gültig). `LabTests.levelDesignWarns` und
  `runMeasuresZonesAndWaves` prüfen die neuen Labor-Kennzahlen (Inseln, Vielfalt,
  Spitze, D-234). Seit A-8 (0.59.0) dazu `difficultyCurveHolds` (Reserve gegen die Kurve
  aus `labor.json`, rot außerhalb), `focusIsTheRichestZone` und `finaleCountsAsClimax`;
  die Missionstests verlangen ab M4 nicht mehr, dass die naive Mischung ohne die Neuheit
  gewinnt (D-146). Seit 0.59.1 (D-240) prüfen `MissionSevenTests.outcomes` und
  `bossNeedsBothKinds` das erste Spielen (`FirstPlay`, jedes Volk), weil ohne Rang und
  Ausrüstung am Boss jede Bauweise verlieren darf; `BalanceTests` verlangt von der besten
  Mischung Kurve minus 0,1, höchstens 1,1. In der App `BuildAidsTests.testForecastMarksPeakAndFinale`,
  `TowerStatsTests.testHeightLiftsRangeOnTheSheet`, E2E: der Zettel der ersten Welle
  nennt keine Rolle.
- Seit A-9 (0.60.0, mehrere Wege): Simulation `MultiPathTests` (Gegner folgen ihrem Weg, Durchbruch nach dessen Länge, Turm trifft auf beiden Wegen, Zielwahl „Erster“ über Wege nach Restweg, Bauabstand zu jedem Weg, Furt nur auf ihrem Weg, Zerfall bleibt auf dem Weg, Steinregen trifft an der Kreuzung beide, Bollwerk hält auf dem gemeinsamen Stück beide und rastet auf Weg 1 ein, Weg in der Prüfsumme, Abdeckung nach Anteil gewichtet, Prüfung beim Laden, Spielstand mit Weg). Ohne `paths` sind alle Läufe bitgleich zu 0.59 (einmal mit allen 18 Erstspielen je Mission und Volk geprüft, Prüfsummen unverändert). `ConfigValidationTests`, `SuspendedBattleTests` und `MissionSixTests` (M6a lehrt Teilen: Ruinen- und freie Formen vor den Sumpfformen, D-247) angepasst. `LabTests.idleRouteWarns` (Weg ohne Turm in allen Siegen ist eine Warnung, `wege|<Mission>`). App `BuildAidsTests` (Zettel nennt je Gruppe ihren Eingang, gleiche Art an zwei Eingängen getrennt, ein Weg ohne Eingang, Eingang aus dem nächsten Rand), `BattleSceneTests.testEntranceArrowGlowsWhileItsWaveWaits` (ganze Mission 6a), `PathViewTests` je Weg. E2E `HUDE2ETests.testForecastNamesTheEntranceInMissionSixA`.
- Seit P3-5 (0.66.0, Nebenmissionen): `SideMissionTests` (N1 baut nur Wachturm und Sporenturm, Blitz wird abgewiesen; N2 zahlt für keinen Gegner Gold und hat Bank und Aufwertung; je Volk gewinnt die beste Mischung beim frühesten Fortschritt, „Mix ohne Bank“ verliert N2; frühester Fortschritt 6 bzw. 15 Sterne; Determinismus), `BalanceConfigTests` (Prüfregeln `tooFewTowers`, `rewardNeedsRule`, `emptyPurseNeedsBank`, `missingTower` für Bauweisen), `CampaignTests` (N1/N2 öffnen nach Sternen, Banner nur an Nebenmissionen, nur einmal, aus dem Fortschritt; 33 Sterne), `BalanceTests.monocultureLosesOnEveryFirstPlay` nur über angebotene Türme. App: `AppFlowTests.testSideMissionWinBringsBannerOnce`, `testSideMissionPanelNamesItsRule`, „Weiter“ nach dem Boss zu N1; N1/N2 in den Missionslisten von `BattleSpritesTests`, `TowerGroundingTests`, `HudLayoutTests`, `BuildAidsTests`, `TextFitTests`. E2E `CampaignE2ETests.testLockedMissionsShowWhyAndDoNotStart` liest Sonderregel und Banner in der Tafel.
- Seit 0.64.1 (Karte S45): `VeteranTests.veteranStarsOpenSideMissions` (Veteran-Sterne öffnen N1 mit, der Rang bleibt).
- Seit A-3 Rest (0.64.0, Zielmaßstab): `art-check` misst die sichtbare Höhe jedes Gegners gegen `massstab` (D-281) und hält `BattleStyle.enemyHeight` gleich der Bildseite (D-282); Tests `test_massstab_getroffen`, `test_massstab_verfehlt`, `test_gegnergroesse_gleich_in_app_und_vertrag`.
- Seit A-10 (0.63.0, Veteran-Stufe): Simulation `VeteranTests` (Faktoren für Leben, Anzahl und Startgold, ein Boss bleibt einer, Prüfung ungültiger Faktoren, jede Hauptmission hat eine gültige Stufe, Veteran-Sterne erst nach dem Sieg und getrennt von Normal, Spielstand mit und ohne Veteran-Sterne, falscher Wert fällt allein weg, Schema 3 → 4, gesicherte Mission trägt die Stufe), `VeteranBalanceTests` (je Mission: beste Mischung des schwächeren Volks mit Rang und Ausrüstung nach drei Sternen im Band 1,0 bis 1,2, Abstand der Völker höchstens 0,45, keine Monokultur gewinnt; D-262), `MissionSevenTests.heraldsBeforeKing` (0.62.0). App `AppFlowTests.testVeteranStageOpensAfterWinAndKeepsItsOwnStars` (gesperrt vor dem Sieg, Stufe prägt die Mission, eigene Sterne, Erz wie wiederholt, Fortsetzen auf der Stufe), `CampaignPanelTests.testPanelWithStagePickerFits`. E2E `CampaignE2ETests.testVeteranStageAppearsAfterWinAndStarts`.
- Seit A-7 (0.58.0): `RegionTerrainTests` (jede Anhöhe in M4 und M7 sieht mit ihrem Faktor
- Seit R2-A (0.69.0, Schattenflieger): Simulation `FlyerTests` (Fluglinie zählt hinter den Wegen, Bauen darunter erlaubt, Flieger bleibt auf seiner Linie und bricht nach ihrer Länge durch, nur `hitsAir` zielt und trifft, Kette springt zwischen Boden und Luft nur mit `hitsAir`, Stufe 2 und 3 erben es, Sporen und Einschläge treffen keine Flieger, vier Prüfregeln, ohne Fluglinie alles wie vorher) mit Laborprobe (sechs Sporentürme verlieren, sechs Wachtürme gewinnen und stehen in Reichweite der Fluglinie). Jede Regel einmal rot gesehen (`canHit` immer wahr, Bot ohne `hitsAir`). App `FlyerAppTests` (Figur 0,9 Felder über dem Schatten, über Läufern, `aimPoint`, kein Staub, Wachturm trifft, Name und Bild), `SoundMapTests.testFlyerSoundsLikeAWingbeat`. E2E kommt mit der ersten Mission mit Fliegern (R2-B).
- Seit R2-B Teil 1 (0.70.0, Eisengipfel): Simulation `RegionTwoTests` (Welt lädt beide Regionen, Kennungen eindeutig, Region 2 öffnet erst nach dem Moorkönig, Spielstand behält Knoten beider Regionen, 2-1 ist eine Serpentine mit drei Kehren und jede Hanginsel sieht zwei Hangstücke, Labor spielt 2-1 nach Region 1 mit drei Sternen, beste Bauweise gewinnt 2-1 auch ohne Fortschritt, D-371); App `RegionTwoAppTests` (Betreten wählt 2-1, Sterne im Kopf zählen nur die Region, Start in gesperrter Region tut nichts, Kartenbild je Region); E2E `WorldE2ETests.testEnterEisengipfelAndStartPassFoot`.
- Seit R2-B Teil 2 (0.70.1, Krähenschlucht): Simulation `CrowGorgeTests` (ein Boden- und ein Luftweg, die Fluglinie kreuzt den Weg dreimal neben einer Insel, keine Insel in der Schlucht, Flieger ab Welle 3 nur auf der Fluglinie, Sporenturm allein verliert); App `RegionTwoAppTests` (2-2 öffnet nach 2-1, jede gebaute Mission hat Bodenbild und Licht); E2E `FlyerE2ETests` (Flieger erscheinen, Wachtürme treffen sie: `flieger=` in `scene.art`, `airHits` in `fx.stats`).
- Seit R2-C (0.71.0, Schildträger): Simulation `ShieldBearerTests` (vorn × frontScale, Seite und hinten voll, Grenze bei 59° und 61°, von oben voll, Deckung bis ein Feld und nicht weiter, toter Träger deckt nicht, Flieger nie gedeckt, kein Stapeln, ohne Träger unverändert, Schild vor Rüstung vor Mal, Wachturm frontal prallt ab, Kettensprung von hinten voll, Prüfungen) und `RunegateTests` (2-4 lädt mit elf Wellen ohne Boss, Träger ab Welle 3 vorn, Plünderer dahinter, Neuheit am Knoten, der Schild macht die Mission messbar schwerer, Blitz allein verliert); App `ShieldBearerAppTests` (Abprall gibt Funken, gedrosselt, Klang, Name, Neuheit, Bild und Bodenbild); E2E `ShieldBearerE2ETests`.
- Seit V-1 (0.87.0, ganzer Bildschirm): App `FullScreenTests` (fünf iPhone-Formate von SE bis 17 Pro Max: Meer deckt den Schirm und das Weltbild bleibt ganz, Regionskarte deckt in jeder Lage, jeder Knoten jeder Region öffnet frei neben Tafel und Dynamic Island, Gleiten nur so weit wie nötig, jeder Kampfplatz bis an jeden Rand), `WorldMapTests` Match-Cut mit `RegionCamera`; E2E `FullScreenE2ETests` (Kantenprüfung am Bildschirmfoto: keine einfarbige Fläche an einer Kante, D-473; Ziehen bis zum Moorkönig), alle Knoten-Taps über `E2EApp.tapNode`; art-check `test_meer_verlaengert_das_weltbild_ohne_naht`.
- Seit R2-D Teil 1 (0.72.0, Lawine): Simulation `AvalancheTests` (vor der Welle kein Wechsel, Bodengegner vor der Gabel und wartende Gruppen wechseln, hinter der Gabel nicht, Flieger nie, Ereignis nennt die Umgeleiteten, genau einmal, `avalancheHasFallen`, Prüfungen für Gabel, Lage, Umweg, Welle und Gruppen auf dem gesperrten Weg) und `GlacierPathTests` (2-5a lädt, Lawine in Welle 7, kurzer Weg vorher und Umweg nachher, Neuheit, Blitz allein verliert, nur für den kurzen Weg gebaut trifft nach der Lawine fast nichts, D-419); jede Regel einmal rot gesehen. App `AvalancheAppTests` (Ereignis legt das Schneebrett, nach dem Laden liegt es ohne Animation, Vorschau nur in der Lawinenwelle, Klang, Ruck, Neuheit, Bild, Bodenbild, Licht); E2E `AvalancheE2ETests`.
- Seit R2-D Teil 2 (0.72.1, Stollen): Simulation `TunnelTests` (Grenzen genau bei `from` und `to`, Flieger nie im Berg, kein Ziel für Wachturm, Kette, Sporen, Einschläge und Steinregen, Bremse läuft weiter, Schildträger deckt nicht, Turm über dem Berg erlegt nichts, Abdeckung ohne Berg und ohne Stollen bitgleich, Teilweg, Prüfungen) und `DeepHallTests` (2-5b lädt, keine Insel über dem Berg, Neuheit, Blitz allein verliert, D-429); jede Regel einmal rot gesehen (`isHidden` auf `false` gesetzt). App `TunnelAppTests` (im Berg weg, draußen da, Hülle deckt Schatten und Leiste, nicht das Erscheinen, Neuheit, Bild, Licht); E2E `TunnelE2ETests`.
- Seit R2-D Teil 3 (0.80.1, Eisbruch): `IceFallTests` (2-6a gültig, zwei Eingänge, Lawine in Welle 6, Süden ab Welle 3, Flieger mit Schildträgern, Vorfeld sieht den Süden nicht, Blitz allein verliert); App `IceFallAppTests` (Zettel nennt den Süden ab Welle 3 und die Lawine, Bild, Licht); E2E `IceFallE2ETests`.
- Seit R2-B Teil 3 (0.70.2, Frostwehr): Simulation `SnowAndCliffTests` (Wehe bremst Läufer, nicht Flieger, stapelt mit Sporen, kein Kettenbonus; Klippe hebt Boden- und Luftreichweite, trifft einen Flieger, den derselbe Turm daneben nicht erreicht; Prüfungen) und `FrostWeirTests` (2-3 lädt, eine Klippe, eine Wehe auf dem Weg und nicht unter der Fluglinie, Flieger ab Welle 2, Sporenturm allein verliert); App `TowerStatsTests.testCliffNamesItselfOnTheSheet`; E2E `FrostWeirE2ETests` (Wachturm auf der Klippe, Tafel nennt „Reichweite · Klippe“ in Vorschau und nach dem Bau).
  mehr als eine Zelle Weg mehr; in jeder Furt von M5a und M7 läuft ein Gegner langsamer als
  davor; die anderen sechs Missionen haben kein Gelände). Die Missionstests von M4, M5a und
  M7 halten mit dem Gelände, die Wegvorschläge in M5a und M7 übernehmen die Furten.
- Seit P2-5 (0.16.0): `BankTests` (Auszahlung, Deckel, Höchstzahl, Verkauf,
  alter Spielstand), `EarlyCallTests` (Bonus abgerundet, Ereignis, ohne Bonus
  nichts) und `MissionTwoTests` (Karte mit ruhigen Zellen, Bauweisen mit und ohne
  Bank, Bank spät höchstens 0,05 Reserve neben der besten ohne Bank, Gier
  verliert, Determinismus, Völker). In der App `BankControllerTests` (Angebot,
  Höchstzahl, Bonus wie die Simulation, Füllbalken, leere Bank grau, Szene zählt
  Auszahlungen) und vier Knöpfe in `HudLayoutTests`.
- Seit P2-6 (0.18.0): `UpgradeTests` (Preis, Bezahltes, Erstattung, Werte der
  Stufe 2 als Faktoren auf die angepassten Grundwerte, Takt läuft weiter,
  Ablehnungen, alter Spielstand, Bauweisen mit „+“, Mitspieler wertet auf),
  `TargetModeTests` (erster, letzter, stärkster nach Höchstleben, Gleichstände,
  Sporenturm gesperrt, Blitzkette beginnt am gewählten Ziel) und
  `MissionThreeTests` (Weg = Vorschlag D-081, tiefe Plätze, Mischungen gewinnen mit
  und ohne Aufwertung, Monokultur verliert auch aufgewertet, mit Aufwertung vorn und
  höchstens 0,15, Völker). In der App `UpgradeControllerTests` (zweimal tippen,
  Kreis zeigt Stufe 2, Gold, Zielwahl ab Stufe 2, nicht beim Sporenturm, Schild
  und Bild am Turm), Bilder der Stufe 2 in `BattleSpritesTests`, Klang und Haptik
  in `SoundMapTests` und `FeedbackPlayerTests`, jede Zelle von Mission 3 in
  `HudLayoutTests`.
- Seit P2-10 (0.20.0): `ArmorTests` (Abzug je Turmtreffer, Mindestanteil, Blitz
  je Sprung, Sporenpuls, Steinregen durchschlägt, Mondmal nach der Rüstung, ohne
  Rüstung unverändert und ohne Meldung, Prüfung beim Laden) und
  `MissionFourTests` (nur die Panzerbestie gepanzert und nur in M4, Weg =
  Vorschlag D-081, Panzerbestien ab Welle 2, Mischungen gewinnen, alle vier
  Monokulturen verlieren, Kennzahl Panzerung: mit Aufwertung ≥ 0,1 vor ohne und
  Rüstung kostet ohne Aufwertung ≥ 0,1, Völker). `AutoplayerTests`: Der
  Mitspieler stellt aufgewertete Wachtürme nur gegen Panzerung auf „stärkster“.
  In der App: Schild nur an gepanzerten Gegnern (`BattleSceneTests`), gemalter
  Boden für M1 bis M4 (`BattleSpritesTests`), tieferer Treffer (`SoundMapTests`),
  keine Haptik (`FeedbackPlayerTests`), M4 spielbar (`AppFlowTests`).
- Seit P3-1 (0.25.0): `SpecializationTests` (nur aus Stufe 2, nur angeboten, nur einmal, Gold und Erlös, Werte von Stufe 2 aus, Salve trifft zwei Ziele nach Zielwahl, Gewitterkrone ohne Abfall auf verlangsamten Zielen, Bauweisen, Prüfung beim Laden, Fortsetzen) und `MissionFiveATests` (je Turm eine Spezialisierung, Flitzer in der Mehrheit, Weg = Vorschlag, Monokulturen verlieren, Spezialisieren hebt die Mischung, Völker). App: `SpecializationControllerTests`.
- Seit P3-2 (0.26.0): `RuinSpecializationTests` (Fäulnis macht Verlangsamte so lange verwundbar, stapelt nicht mit dem Mondmal, Sporen ohne Fäulnis markieren nicht, Funkensäule, Falkenhorst, Prüfung beim Laden) und `MissionFiveBTests` (Ruinen-Spezialisierungen, Panzerbestien prägen die Mission, Weg = Vorschlag, Monokulturen verlieren, Spezialisieren und jede Spezialisierung zählen, Völker). App: `SpecializationControllerTests` bietet in M5b die anderen drei an.
- Seit P3-3 (0.27.0): `MissionSixTests` (je für 6a und 6b: je Turm zwei Spezialisierungen, Krone ohne Sporen-Vorteil, Weg = Vorschlag, freie Wahl und beide Mischungen gewinnen, Monokulturen verlieren, die passende Mischung liegt vorn, keine Kombination mehr als 0,3 vor der besten Mischung, Determinismus, Völker); `CampaignTests` und `AppFlowTests` öffnen M6a/M6b. App: `SpecializationControllerTests` (zwei Sterne, Aufwerten tut nichts, Vorschau wechselt, zweites Tippen auf denselben kauft, Warnung ohne Gold).
- Seit A-5 Teil 1: `BattleSpritesTests` (jede Spezialisierung mit eigenem Bild und Schatten, Rückfallfolge), `SpecializationControllerTests` und `UpgradeControllerTests` (Bildwechsel ohne Schild, keine `SKShapeNode` am Turm), `GroundMarksTests` (Streifen ohne Naht, Randbreite unabhängig vom Radius, Szene zeichnet die Auswahl gemalt). Zähler `scene.art` im Debug-Bau neben `fx.stats` (`--e2e-fx`).
- Seit P3-4 (0.28.0): `BossTests` (Schild an der Schwelle im selben Tick, kein Schaden und kein Laufen mit Schild, Ruf im Takt mit Kennungen und Leben, Schild fällt nach der Zeit, halbe Verlangsamung, Steinregen nur außerhalb des Schilds, Durchbruch verliert, Determinismus, alter Zustand lädt, jede Prüfregel einzeln); `MissionSevenTests` (ein Boss in der letzten Welle, Weg = Vorschlag, Mischungen gewinnen, reine Gruppen- und reine Einzelziel-Bauweise erreichen den Boss und verlieren an ihm, Monokulturen verlieren, keine Kombination mehr als 0,3 vor der besten Mischung, Determinismus, Völker); `CampaignTests` und `AppFlowTests` öffnen M7 nach M6a oder M6b. App: `BossAppTests` (Leiste oben statt über dem Kopf, Kuppel mit dem Schild, Ruf in der Szene; seit FX 03 0.28.2 auch: Schildhaltung bleibt stehen, Ruf endet in ihr, ein Zucken nimmt sie nicht weg, nach dem Schild zurück zum Lauf), `BattleSpritesTests` (jede Gegnerart hat ihr eigenes Bild, keine Ersatzfigur), `SoundMapTests`, `FeedbackPlayerTests`.
- Seit A-1 (0.41.0, Laufen): `PathViewTests` (Abweichung des Bogens höchstens r·(√2−1) in jeder Mission, auf den Geraden und an den Enden deckungsgleich mit der Regel, Richtung stetig, mit Radius 0 springt sie um 90°, kurze Strecken verkleinern den Bogen), `EnemyLaneTests` (Spur fest aus der ID, im Band je Art, Boss in der Mitte, Nachbarn weit auseinander, bis fünf IDs Abstand getrennte Spuren, gleiche Strecke nie gleicher Punkt), `FacingTests` (jede Strecke jeder Mission bekommt ihre Folge, Grenze 35°, Rückfall auf seitlich ohne Bilder, „Bewegung reduzieren“ ohne Neigung), `WalkSceneTests` (keine Figur dreht in einem Bild mehr als 20° in allen Missionen, höchstens drei Staubwölkchen je Figur, ohne Staub bei „Bewegung reduzieren“, Neigung in die Kurve, nie länger als 0,5 s deckungsgleich in Mission 1, Abstand zur Regel höchstens Bogen plus Spur), `FxMathTests` (Aufsetzen je Schritt einmal, Fußkontakt, weiches Annähern). E2E `WalkE2ETests`. Kontaktabzug in der CI mit `scripts/tests/test_kontaktabzug.py` (D-151).
- Seit 0.42.0 (Moorhexe und Pilzbalg): `HealerSplitterTests` (Heilung im Takt und Umkreis, Deckel Höchstleben, nicht sich selbst, keine Bosse, keine Toten, Betäubung verschiebt, Takt ab dem Erscheinen; Zerfall mit Zahl, Ort, Wellenstärke, IDs hinten, Belohnung, Klemme am Wegstart, kein Zerfall beim Durchbruch, Sieg wartet; neutral ohne die neuen Gegner, Spielstand mit und ohne `healTick`, Determinismus, jede Prüfregel einzeln); `MissionSixTests` (Heilung trifft Salven härter als Falkenhorste, Zerfall kostet die Mischungen Reserve); `MissionSevenTests` (beide früh einzeln vorgestellt, danach wiederkehrend). App: `HealerSplitterAppTests` (Heilring in M6a, Sporenwolke in M6b, eigenes Aussehen je Art), `SoundMapTests` (heller Heil-, dumpfer Zerfallsklang), `BattleSpritesTests` (Bild und Folgen der drei neuen Figuren).
- Seit 0.47.0 (Grafik 11, Kampfplatz in der Welt): App `WorldGroundingTests` (Sockel und Kontakt im Katalog, Turm um die Sockelhöhe gehoben, Kontakt unter dem Fuß über Schatten und Sockel, Rückfall aufs Fundament ohne Sockel, Sockel im Licht des Ortes, Lage von Tor und Fuß der Torburg, Festungsknoten im Tor mit Schatten unter dem Bild, Bauvorschau auf dem Sockel, gebauter Turm in der Szene). art-check `KampfplatzInDerWelt` (Festungswerte in Vertrag und App gleich, Bilder im Atlas, Kontakt in der Mitte am dunkelsten, Sockel flach um die Mitte, Weg endet im Tor, Mauern frei von Weg und Inseln) und `Diorama` (Inseln als Gras mit Steinrand); `check_assets` misst bei Bauten mit `grundriss` den Bau am Anker statt der untersten Zeile.
- Seit 0.49.0 (D-196, Sockel entfällt): art-check `test_kein_sockel_und_kein_fundament_mehr`, `test_dunkel_sitzt_unter_dem_turm_nicht_davor` (Deckung in der Grundrissmitte über 150, vor dem Fuß unter 60, Schwerpunkt des Schattens rechts unten), `test_jeder_kampfplatz_hat_licht`; App `TowerGroundingTests` (Schatten einziges Kind der Schattenebene, Turm auf Höhe null) und `WorldGroundingTests.testPreviewStandsOnTheGround`. Die Sockel- und Kontaktprüfungen aus 0.47.0 entfallen.
- Seit 0.49.0 (D-200 bis D-203, Licht und Gras): art-check `TuermeImLicht` (je Turmbild Quelle in `art/tuerme-in-der-welt/quelle/` und `_grass`-Maske, Alpha pixelgleich zur Quelle, rechte Hälfte unter 92 % der Quelle und dunkler als die linke, Gras deckt die Fußlinie und nichts über dem Fuß, `turmlicht.py` rechnet gleich); App `TowerGroundingTests.testTowerStandsInTheGrass` und `testEveryTowerPictureHasGrass`.
- Seit 0.51.0 (Review 2, R2-2, Mission 2 und 3 als Diorama): Simulation `RegionZoneTests` (5 bis 8 Inseln, Bauplätze = Inselzellen, keine Zelle unter der Kopfleiste, Kehre, lange Seite und letzte Linie, zwei Inseln berühren sich nicht; die Liste wächst mit jedem Missionspaar); die Wegtests der Missionen vergleichen nur noch den Weg mit dem Vorschlag, nicht die Inseln. art-check `Diorama` prüft jede Mission mit Ortsdatei unter `tools/kampfplatz-3d/orte/` (nichts Hohes auf Weg oder Insel, Bodenplan deckt die Zellen, Inseln als Grashügel mit grauer Mauer). E2E `RegionIslandsE2ETests` (Mission 2: auf der Wiese öffnet kein Baumenü, auf der Insel schon). Seit 0.52.0 prüft `RegionZoneTests` auch M4 und M5a, seit 0.53.0 M5b und M6a, seit 0.54.0 M6b und M7 (alle Missionen 2 bis 7); art-check nimmt ihre Ortsdateien von selbst mit.
- Seit 0.55.0 (R2-3): art-check `TuermeImLicht.test_grundtuerme_aus_einer_malerei`, alle Grundtürme (Wache, Blitz, Pilz, Bank) haben ihr freigestelltes Bild und ihre Herkunftszeile in `art/spielfeld`, das Baumenü nimmt die Bank aus demselben Bild.
- Seit 0.56.0 (R2-4): `regeln-pruefen.sh` lässt keine eigene Holzfläche außerhalb von `App/UI/UITheme.swift` zu (Tafeln und Zeilen nehmen `WoodSkin`, `woodPanel`, `woodCard`).
- Seit A-2 (0.44.0): App `BuildAidsTests` (Wellenvorschau je Art in Reihenfolge, höchstens drei, „neu" erst ab Welle 2, jede Welle jeder Mission; Bauplätze voll an der Zelle, 0 außer Reichweite, fallend; Weg im Kreis so lang wie `PathGeometry.coverage`, an Ecken eine Linie), `TextFitTests` (jede Tafelzeile mit echter Schrift und den längsten Preisen aller Missionen in voller Größe), `HudLayoutTests` (Tafel nie auf festen Ecken, Festung nur auf dem SE unter 1 %, Strafe für Wegzellen unter der Hälfte der alten Lage), `BattleSceneTests` (Vorschau-Turm erscheint, verschwindet beim Abbruch und nach dem Bau, zeigt vor der Spezialisierung ihr Bild; Bauplätze um den Finger), `FxDirectorTests` (Errichten mit Gerüst ohne Fallen, Aufwerten streckt, Spezialisieren sinkt, alles endet bei Maßstab 1). E2E: `HUDE2ETests.testForecastNamesTheNextWave`, neue Warnzeile in `BankE2ETests`.
- Seit A-5 Teil 2 (0.45.0): App `FxAreaBudgetTests` (dritte überlappende Wolke gedämpft, ferne voll, abgelaufene zählen nicht, mindestens ein Teilchen), `FxDirectorTests` (Wolken zwischen Türmen und Gegnern, dritter Sporenstoß am Haufen gedämpft, nahe Tode eine Goldzahl mit Summe und eine Münze mehr, ferne zwei Zahlen, ganze Mission ohne Gegner unter einer Wolke), `HudLayoutTests` (Raster mit Rand wie unter dem Band, Bogen und Tafel unter den Schildern, `boardTop` gleich dem E2E-Maß), `BattleSpritesTests` (gemalter Überstand deckt auch den Rand). E2E `HUDE2ETests.testBoardReachesUnderThePlaques`. Kontaktabzug: „verdeckt“, „gedämpft“, „Gold gebündelt“ (D-184).
- Seit A-5 Teil 3 (0.48.0, Türme zielen): Simulation `AimTests` (Ziel gleich dem Ziel des nächsten Schusses für jede Zielwahl und die Salve, Blitz erstes Glied, ohne Gegner und bei der Bank leer, Ladung 0 nach dem Schuss bis 1 bereit, Abfragen ändern den Zustand nicht). App `TowerAimTests` (acht Sektoren gegen den Uhrzeigersinn, Drehtempo, Hysterese ohne Flackern, Tabelle `turmkronen.json` übergeht kaputte Einträge, Salve mit zwei Schützen und eigenen Zielen, Blickrichtung übersteht das Aufwerten, nur der Pilz atmet, Kristallschein folgt der Ladung, Hut hebt sich und setzt auf, Schütze folgt dem Volk, ganze Mission 1: kein Schütze länger als 0,6 s am Ziel vorbei, „weniger Bewegung“ ohne Schussfolge). E2E `TowerAimE2ETests`. Kontaktabzug: „Schüsse“, „daneben bis“ (D-189).
- Seit P2-2 (0.22.0): `SuspendedBattleTests` (gesichert, über die Datei gelesen und
  weitergespielt endet mit derselben Prüfsumme wie ohne Unterbrechung; voller Zustand
  unter 512 KB; Migration 2 → 3; unlesbarer Zustand und unbekannter Knoten kosten nur
  die Mission; Fingerabdruck stabil und empfindlich für Mission und Volk; 15 Brüche,
  die die Prüfung abweist, jeder einmal rot gesehen; Bank ohne Bankwerte). In der App
  (`AppFlowTests`): gesichert und neu geöffnet startet angehalten mit Hinweis, geänderte
  Regeln und kaputter Stand beginnen neu, Ergebnis und „Zurück“ verwerfen, ein
  entschiedener Zustand wird nie gesichert.
- Seit P2-8 (0.24.0): `BestCellTests` im Kern (meiste und wenigste Weglänge, belegte
  Zellen, Gleichstand nach Kartenreihenfolge; der Mitspieler nutzt dieselbe Suche).
  In der App `BattleGuideTests` (Hand erst nach dem Zögern, Pfeil erst nach dem ersten
  Turm, selbst gebaut oder gerufen heißt gelernt, eine Welle von selbst nicht, einer zur
  Zeit, Pause blendet aus und hält das Warten an, Tippen überspringt, Schalter aus,
  Zuschauen und spätere Missionen zeigen nichts, Satz einmal je Gerät, fremde Werte in
  den Voreinstellungen, Hand auf der besten Zelle des günstigsten Turms),
  `FxDirectorTests` (grünes dickes Glied nur in das verlangsamte Ziel, Wort einmal je
  Mission und Satz einmal je Gerät, Hand in Schleife bis zum Wegnehmen, Szene stellt
  sie auf die Zelle des Guides) und Sporenschimmer in `BattleSpritesTests`.

## Gehen auf dem Boden (G-1)

`GangartenTests` halten Schritt und Takt fest: jede Figur mit Laufbildern hat eine Gangart, jede
3D-Figur eine gemessene Schrittlänge, Gleiten höchstens 80 %, in jeder Mission der Welt 1,5 bis
12 Schritte je Sekunde, kein Heben außer Flitzer und Sporling, Kontaktschatten nur am Boden.
`tools/art-check/tests/test_gang.py` prüft die Rechnung aus dem Fußabdruck, `WalkE2ETests` den
Zähler `grounded` in der Vorführung.

## Ende-zu-Ende-Tests (D-029)

Steffen, 25.10.2026: Allgemeine Ende-zu-Ende-Tests sollen mit allen möglichen
Tests prüfen, dass die App genau so funktioniert wie gedacht. **[ENTSCHIEDEN]**

Umgesetzt ab Version 0.5.1; Aufbau und Grundsätze: [e2e-tests.md](../konzepte/e2e-tests.md).

**Stand AV-3 / CI-Sharding #145: 54 Fälle** in `AppUITests/`:

| Datei | Fälle | Ablauf |
|---|---|---|
| `NavigationE2ETests` | 4 | Menü → Karte → Mission → zurück, Vorführung, Hintergrund pausiert, Einstellung übersteht Neustart |
| `CampaignE2ETests` | 2 | Sterne nach Sieg überstehen Neustart, Ergebnistafel nennt Meisterschaftsfunken, Mission 2 danach offen und startbar, gesperrte Missionen nennen den Grund |
| `ArmorE2ETests` | 1 | Mission 4: zwei Wachtürme, die erste Panzerbestie wirft Funken an der Panzerung, der Hinweis kommt genau einmal (`fx.stats`, P2-10) |
| `SpecializationE2ETests` | 3 | Mission 5a: Wachturm bauen, aufwerten, spezialisieren (zweimal tippen, „Salve“, Preis abgezogen, Zielwahl bleibt) (P3-1); Mission 5b: Sporenturm zur „Fäulnis“ (P3-2); Mission 6a: zwei Sterne, Falkenhorst vorgemerkt, Salve gewechselt und gekauft (P3-3); nach der Salve meldet `scene.art` das Bild `tower_watch_volley` und die gemalte Auswahl (A-5) |
| `UpgradeE2ETests` | 1 | Mission 3: Turm bauen, Kampfbilanz und Schaden/s am Turm, erstes Tippen auf Aufwerten zeigt „Wachturm → II“ mit dem Plus aus der Konfiguration und „gleich“ bei der Reichweite (UI-02), aufwerten (zweimal tippen, Preis abgezogen, „Wachturm II“), Zielwahl schaltet Erster → Letzter → Stärkster ohne Gold (P2-6) |
| `BankE2ETests` | 2 | Mission 2: Bank im Kreismenü mit Warnung und Preis (P2-5), frühes Rufen schreibt Gold gut, Höchstzahl sperrt die dritte Bank |
| `AvatarE2ETests` | 7 | Feste Starthelden Brokk/Lyra wählen und nach Neustart behalten; gesperrte Helden in der Erstwahl ansehen ohne sie starten zu können; passive Volksboni und eigene Signaturfähigkeit prüfen; Stern-Freischaltungen; Skill-Upgrade verändert Kampfwert und übersteht Neustart; Skill-Level bleiben pro Held getrennt; keine Kosmetik-/Ausrüstungs-UI und Layout im Querformat |
| `BuildAndSellE2ETests` | 4 | Kreismenü, Vorschau, bauen, verkaufen, „fehlt N“, Schließen |
| `HUDE2ETests` | 6 | Startwerte, Welle rufen, Pause hält Countdown, Tempo, Wellenvorschau, Karte reicht unter die Schilder und Bauen trifft die Zelle (D-180) |
| `TablesE2ETests` | 4 | Pausetafel (weiter, neu starten), Aufgeben, Bildschirmfotos zum Abgleich |
| `ResumeE2ETests` | 2 | Turm bauen, Home, App beenden, neu öffnen: direkt in der Mission, angehalten mit Hinweis, Gold und Turm wie vorher, Weiter läuft (P2-2); nach „Zurück“ startet die App im Menü |
| `MissionE2ETests` | 2 | Niederlage und Nochmal setzt alles zurück, Sieg und zurück ins Menü |
| `AbilityE2ETests` | 2 | Fähigkeit auf den Weg, Abklingzeit, Knopf verschwindet am Missionsende |
| `EffectsE2ETests` | 1 | Vorführung spielt jede Effektart (FX 01), auch Sporenfunke und „Sporenfunke!“ (P2-8) |
| `WalkE2ETests` | 1 | Vorführung im Zeitraffer: Gegner laufen durch Eckbögen und setzen mit Staub auf (`bends`, `footfalls` in `fx.stats`, A-1) |
| `GuideE2ETests` | 3 | Mission 1 frisch: Hand erst beim Zögern, nach dem ersten Turm der Pfeil, nach dem Rufen nichts; nach Neustart der App keins mehr; Schalter aus zeigt nichts; Schalter „Hinweise“ in den Einstellungen (`guide.state`, P2-8) |
| `BossE2ETests` | 1 | Mission 7 mit `--e2e-bosswelle`: die Lebensleiste des Moorkönigs erscheint mit seinem Auftritt (P3-4) |
| `TowerAimE2ETests` | 2 | Wachturm bauen: Schütze blickt aufs Ziel und drückt ab, verkauft ist er weg; mit `--e2e-elfen` steht der Elfenschütze da (A-5 Teil 3, D-185) |
| `WorldE2ETests` | 3 | Weltkarte (W-1): in den Flüsterwald fliegen und zurück, gesperrte Region erklärt sich und bleibt zu, nach dem Moorkönig reißt der Eisengipfel genau einmal auf (auch nach Neustart nicht wieder) |
| `FlyerE2ETests` | 1 | Mission 2-2 ab der ersten Fliegerwelle (`--e2e-ab-welle`): vier Wachtürme, Welle rufen; Schattenflieger erscheinen über der Schlucht (`flieger=` in `scene.art`) und werden getroffen (`airHits` in `fx.stats`, R2-B Teil 2) |
| `ShieldBearerE2ETests` | 1 | Mission 2-4 ab der ersten Schildträgerwelle: drei Wachtürme am Eingang, Welle rufen; Treffer prallen am Schild ab (`deflects` in `fx.stats`, R2-C) |
| `IceFallE2ETests` | 1 | Mission 2-6a ab Welle 5: der Zettel nennt „von Süden“, nach dem Rufen „Lawine“ (R2-D Teil 3) |
| `TunnelE2ETests` | 1 | Mission 2-5b: Welle rufen; Läufer verschwinden im Berg (`imbergbisher` in `scene.art`, R2-D Teil 2) |
| `AvalancheE2ETests` | 1 | Mission 2-5a ab Welle 6: die Vorschau der nächsten Welle nennt „Lawine“; Welle 7 rufen, das Schneebrett fällt (`avalanches` in `fx.stats`, R2-D) |
| `FrostWeirE2ETests` | 1 | Mission 2-3: Wachturm auf die Klippe; die Kachel Reichweite nennt „Klippe“ in der Vorschau und nach dem Bau (R2-B Teil 3) |
| `SoundE2ETests` | 2 | Menümusik, Vorführung spielt jede Klanggruppe mit Kampfmusik und ohne Bedientöne, Lautstärkeregler überstehen Neustart (P2-3) |

**Testschalter** (nur Debug-Bau, ändern keine Regel): `--play` (Mission direkt),
`--demo`, `--e2e-frisch` (leerer Speicher, Hinweise des Einstiegs und `WorldMemory` zurückgesetzt), `--e2e-ohne-hinweise` (Schalter „Hinweise“ aus), `--e2e-speicher`, `--e2e-avatar <volk>`
(fester Startheld als Testfixture), `--e2e-volle-sterne`, `--e2e-erz N` (Meisterschaftsfunken für Helden-Skills), `--e2e-knoten <id>` (mit `--play` oder `--demo`: diese Mission statt M1), `--e2e-erste-welle` (erste Welle gehalten),
`--e2e-zeitraffer N`, `--e2e-zeitlupe N` (Fahrt der Weltkarte N-mal langsamer, damit das Überspringen kein Wettlauf ist, W-1), `--e2e-abklingzeit`, `--e2e-bosswelle` (nur die letzte Welle, P3-4), `--e2e-ab-welle N` (beginnt bei Welle N, Flieger in 2-2, R2-B Teil 2), `--e2e-mitspieler`, `--e2e-fx`, `--e2e-elfen` (Elfenschütze auf dem Wachturm ohne Avatar, A-5 Teil 3), `--e2e-ton` (Tonzähler `audio.stats`),
`--fx-messung`, `--kontaktabzug` (Messung für den Kontaktabzug nach `Documents/kontaktabzug-<mission>.json`, A-1). Ein neuer Schalter kommt hier in die Liste.

**Was sie prüfen.** Nicht einzelne Regeln (das tun die Paket-Tests), sondern dass
ein Mensch mit Fingern durch die fertige App kommt:

| Bereich | Ablauf (Beispiele) |
|---|---|
| Start | App startet kalt in unter einer Grenze, Startbildschirm, Mission wählen |
| Bauen | Bauzelle antippen, Baumenü, Reichweite sichtbar, bestätigen, Gold sinkt; nicht leistbarer Turm ist gesperrt; abgelehnter Befehl zeigt den Grund |
| Verkaufen | Turm antippen, Werte, Verkaufen, Gold steigt um die Erstattung |
| Ablauf | Pause, 1×/2×, „Nächste Welle“, Kopfleiste zeigt dieselben Werte wie der Zustand |
| Ende | Sieg und Niederlage erreichen (mit Testschalter für schnelle Missionen), Ergebnis, Neustart, zurück |
| Unterbrechung | App in den Hintergrund und zurück, Drehen, Anruf-Simulation; ab P2-2 Fortsetzen nach Beenden |
| Zugänglichkeit | Jedes Bedienelement hat eine Kennung und eine Beschriftung, Tippziele ≥ 44 pt, große Schrift bricht nichts |
| Geräte | kleinstes und größtes Zielgerät im Simulator (Querformat) |

**Regeln**

1. **Jedes neue Feature bringt seinen Ende-zu-Ende-Ablauf mit.** Das ist
   Abnahmekriterium jedes Arbeitspakets mit Bedienung, ab WP-15. Ohne ihn wird
   nicht zusammengeführt.
2. **Bedienelemente bekommen feste Kennungen** (`accessibilityIdentifier`), die
   Tests suchen nie nach sichtbarem Text. Text ändert sich mit Sprache und Stil.
3. **Kein Warten auf feste Zeiten.** Tests warten auf Zustände
   (`waitForExistence`), damit sie auf langsamen CI-Rechnern nicht flackern.
4. **Testschalter nur über Startargumente** (wie heute `--demo`): kurze
   Testmission, festes Tempo, Bot-Befehle. Nie im ausgelieferten Ablauf erreichbar.
5. **Bildschirmfotos jedes Schritts** als CI-Artefakt, damit ein roter Lauf
   ohne Nachstellen lesbar ist.
6. Gegenprobe wie überall: jeder Ablauf einmal rot gesehen.

**Wer baut sie.** Der Code-Thread legt die Grundlage mit XCUITest in der CI an
(Stand: Tabelle oben). Die Abdeckungsliste oben ist die Messlatte; jedes Paket
mit Bedienung ergänzt die Tabelle im selben PR (D-067).
- Seit 0.86.0 (UI-Tests stabil, D-510 bis D-519): Jede UI-Testklasse erbt von `E2ETestCase` (App endet in `tearDown`, `tapWhenReady`), geprüft in `regeln-pruefen.sh`; kein Wiederholen roter Tests. App `AudioDirectorTests.testEngineBuildsOffTheMainThreadAndPlaysOnceReady` und `FxProbeTests` (Anlauf der Leistungsprobe, D-516) (AppTests 365). Zeitgrenze je UI-Fall 240 s (`-test-timeouts-enabled`, D-517); ein Hänger erscheint im Bericht als eigene Art. CI-Bericht je Shard aus `scripts/ui-test-bericht.py` (Tests `scripts/tests/test_ui_test_bericht.py`) mit langsamsten Fällen, Ausfallart und Lastprobe.
- Seit 0.90.0 (Kontaktabzug schnell, D-540 bis D-543): Die Aufnahme läuft über `scripts/kontaktabzug-aufnehmen.py` ohne Clip, mit Zeitgrenze je Bild; `test_kontaktabzug_aufnehmen.py` prüft sie mit einem falschen `xcrun` (Bilder, eigene Messung, kein Video, hängendes Bild).
- Seit 0.87.0 (D-474): Jeder UI-Shard baut die Tests mit `build-for-testing`, während der Simulator hochfährt, startet die App einmal kalt und wartet mit `scripts/simulator-ruhe.py` (Tests `scripts/tests/test_simulator_ruhe.py`) höchstens 3 min, bis die Last unter 300 liegt; dann `test-without-building`. Das Bauprotokoll liegt als `app-ui-build.log` im Artefakt.
