# Oddlings – Arbeitsgrundlage für Claude Code

> Arbeitstitel „Project Oddlings" (nicht final). Fantasy-Tower-Defense für iPhone,
> nativ in Swift. Solo-Entwicklung durch Steffen mit KI-Unterstützung.
> Sprache in Dokumenten und Gespräch: Deutsch. Code, Bezeichner, Commits: Englisch.

## Stand

**Version 0.91.0 ausgeliefert:** G-1 Gegner gehen auf dem Boden: 3D-Gegner mit Knie und Standfuß, Laufbild schaltet nach gemessener Schrittlänge (`App/Battle/gangarten.json`, `Gangarten`), Kontaktschatten, Flügelschlag des Schattenfliegers und Marsch des Schildträgers aus dem Gemälde (`tools/figuren-2d/schnitt.py`) ([Konzept G-1](docs/konzepte/g-1-gegner-natuerlich-bewegen.md), D-550 bis D-555). Davor **0.90.0 (Werkzeug, kein Bau):** der Kontaktabzug der CI ohne Clip, Aufnahme als Skript mit Zeitgrenzen, Messung sicher je Mission ([Konzept](docs/konzepte/werkzeug-kontaktabzug-schnell.md), D-540 bis D-543). **Version 0.87.0 ausgeliefert:** V-1 den ganzen Bildschirm nutzen: Hauptmenü, Weltkarte (Meer seitlich verlängert, `map_world_sea`) und Regionskarte (randlos, Tafel darüber, ziehbar, `RegionCamera`) ohne Ränder, Bedienung in der sicheren Fläche ([Konzept V-1](docs/konzepte/v-1-ganzer-bildschirm.md), D-470 bis D-473). Davor **0.86.0:** UI-Tests ohne Zufallsausfälle: die Tonmaschine startet abseits des Hauptfadens, jede UI-Testklasse erbt von `E2ETestCase` (App endet nach jedem Test), die CI fährt den Simulator vorab hoch und berichtet Last und Ausfallart; rote Tests werden nicht wiederholt ([Konzept](docs/konzepte/werkzeug-ui-tests-stabil.md), D-510 bis D-517). Davor **0.84.2:** weniger Masse, trotzdem Tempo: Mission 2 beginnt wieder mit 4, 6, 5 Plünderern, Finale mit weniger, zäheren Gegnern, nie mehr als 25 gleichzeitig (im Labor rot), erste Welle nach 20 s, zähe Gegner haben Wucht (`BalanceConfig.toughness`); das Labor misst Leerlauf, Pausen und ersten Treffer, die Masse-Prüfung gilt ab M4 (Karte S57), die Kerntests spielen mit Startheld (D-464 bis D-467). Davor **0.84.1:** das Balance-Labor spielt wie die App (Held mit Meisterschaft über `BattleSetup`) und misst Taktik statt Masse: Masse-Bot, Denkprämie, Frühreserve, erfahrener Spieler, Siegquote als Band nach Karte S56; Mission 2 und 3 schwerer ([Konzept T-5](docs/konzepte/t-5-schwer-und-taktisch.md), D-456 bis D-463). Davor **0.82.2:** hinter der Kampfbilanz an der Turmtafel steht das Hauptziel des Turms mit Anteil am Schaden, grün gerahmt, wenn er dagegen stark ist (`Tower.damageByKind`, D-455). Davor **0.82.1:** die Wache wird ab Mission 5b über die Gegner entlastet: zähe Plünderer-Trupps statt eines Teils der Panzerbestien, die Turmwerte bleiben (Karte S53, D-454). Davor **0.82.0:** T-3 „Konter lesbar“: der Wellenzettel zeigt an jedem Gegner den Turm, der gegen ihn stark ist, die Turmtafel nennt, gegen wen der Turm stark und gegen wen er wirkungslos ist, starke Treffer funkeln golden und klingen hell, schwache grau und dumpf ([Konzept T-3](docs/konzepte/t-3-lesbarkeit.md), D-451 bis D-453). Davor **0.81.0:** T-2 des Rebalancings „Taktik statt Masse“ für Region 1: etwa halb so viele Gegner in dichten Trupps, harte Konter in allen Missionen von M1 bis M7, N1 und N2; ein Turm zielt nie auf einen Gegner, gegen den er immun ist; keine Monokultur gewinnt mehr, auch der reine Wachturm nicht; das Labor warnt bei Masse und einseitigem Schaden (D-446 bis D-450). Davor **0.80.1:** Mission 2-6a „Eisbruch“: zwei Eingänge, Lawine als Bekanntes, Flieger und Schildträger zusammen (R2-D Teil 3, D-430 bis D-434). Davor **0.80.0:** T-1 des Rebalancings „Taktik statt Masse“: Konterfaktoren je Gegner und Turm (stark, schwach, immun) als Regel im Kern, Fairness-Prüfung `needsTwoAnswers`, das Labor misst Masse und Schadensanteile; noch ohne Werte in den Missionen ([Konzept T](docs/konzepte/t-taktik-statt-masse.md), D-440 bis D-445). Davor **0.72.1:** der Stollen: in Mission 2-5b „Tiefenhalle“ führt der Weg durch einen Felsrücken; im Berg ist kein Gegner zu sehen und nicht zu treffen, am Mundloch verblassen sie und tauchen am anderen Ende wieder auf (R2-D Teil 2, D-420 bis D-429). Davor **0.72.0:** die Lawine: in Mission 2-5a „Gletscherweg“ gabelt sich der Weg, zu Beginn von Welle 7 sperrt ein Schneebrett den kurzen Weg, ab dann laufen Bodengegner den Umweg (R2-D Teil 1, D-410 bis D-419). Davor **0.71.0** (Bau 103 VALID): der Schildträger: Treffer von vorn prallen größtenteils ab, wer dicht hinter ihm läuft, ist mitgeschützt, der Kettenblitz springt hinter den Schild; erste Mission 2-4 „Runentor“ (R2-C, D-390 bis D-399). Davor **0.70.2** (Bau 102 VALID): Mission 2-3 „Frostwehr“ mit Schneewehe (Läufer langsamer, Flieger nicht) und Klippe (Turm reicht weiter, gegen Flieger noch weiter, die Tafel nennt sie) (R2-B Teil 3, D-382 bis D-389). Davor **0.70.1** (Bau 101 VALID): Mission 2-2 „Krähenschlucht“ mit Felsschlucht, Seilbrücke und den ersten Schattenfliegern ab Welle 3; die Fluglinie kreuzt den Weg dreimal neben einer Insel (R2-B Teil 2, D-375 bis D-381). Davor **0.70.0:** Region 2 Eisengipfel ist betretbar, mit Regionskarte und Mission 2-1 „Passfuß“ als Serpentine im Schnee; die aktive Region folgt dem gewählten Knoten, das Labor spielt die Welt (R2-B Teil 1, D-367 bis D-374, Bau 100 VALID). Davor **0.69.1:** gebaut mit Xcode 27 und dem iOS-27-SDK (Bild `xcode-27`, D-400 bis D-404). Davor **0.69.0:** Schattenflieger: Fluglinien (`map.airPaths`), Luftabwehr über `hitsAir`, der Flieger schwebt über seinem Schatten; eingesetzt ab Mission 2-2 (R2-A, D-360 bis D-366). Davor **0.68.0:** Weltkarte mit fünf Regionen, Wolkenflug mit Match-Cut in die Regionskarte und Aufreißen des Eisengipfels nach dem Moorkönig (W-1, D-355 bis D-359). Davor **0.67.0:** flüssig spielen (L-1, D-300 bis D-309, Bau 95 VALID). Davor **0.66.0:** Nebenmissionen N1 „Zwei Türme“ und N2 „Leere Kasse“ mit Banner beim ersten Sieg (P3-5, D-320 bis D-326, Bau 94 VALID). Davor 0.64.2: zehn Avatar-Porträts als 3D-Renderings, Bau 92 VALID.

**Phase 1 technisch fertig, Spieltest WP-15 offen.** Mission 1 ist spielbar
(WP-02 bis WP-14, UI-01). Vorgezogener Spielrahmen (D-060) steht bis R-6: Hauptmenü,
Kampagnenkarte Region 1 mit Sternen, Steinregen, Völker Zwerge/Elfen, Avatar einmal am
Anfang (0.11.0), Avatarrang mit Talenten und eigenem Avatar-Menü (0.12.0). Grafik 01
bis 05 (zuletzt Kampfplatz und Zwergenfeste, 0.11.1), Effekte an Ereignissen über
`App/Battle/Fx/FxDirector` (FX 01, D-050). Der Plünderer
läuft mit Gliedmaßen aus 3D (FX 02, 0.13.0). Ton und Musik (P2-3, 0.15.0):
Klänge an Ereignissen über `App/Audio/AudioDirector`, nur CC0-Quellen (D-082, `art/ton/`). Mission 2 mit Zwergenbank und Bonus
fürs frühe Rufen ist spielbar (P2-5, 0.16.0, D-080), mit gemaltem Kampfplatz; Kampfplätze für M3 und M4 liegen bereit (Grafik 06, 0.16.1), für Sumpfpfad und Ruinen (M5a, M5b) auch (Grafik 07, 0.26.1), für Mission 6a und 6b auch (Grafik 08, 0.28.1), für die Bosslichtung M7 auch (Grafik 09, 0.28.3). Mission 3 „Pilzhain“ mit Aufwerten auf Stufe 2 und Zielwahl ist spielbar (P2-6, 0.18.0, D-084). Mission 4 „Ruinenrand“ mit gepanzerter Panzerbestie auch (P2-10, 0.20.0, D-087). Ausrüstung aus festen Belohnungen im Avatar-Menü (R-7a, 0.19.0), Schmiede mit Erz und Stufen I bis III (R-7b, 0.21.0, D-072). Balance-Labor `oddlings-balance` mit Bots und Zielwerten läuft in der CI (P2-6b, 0.21.1, D-073). Blitz allein verliert Mission 2 und 3 (P2-11, 0.23.0, D-075). Der Sporenfunke ist sichtbar, Mission 1 zeigt Bauen und Welle ohne Text, nur wenn man zögert (P2-8, 0.24.0, D-076; im Release-Bau ab 0.24.1). Eine laufende Mission übersteht das Beenden der App und öffnet angehalten wieder (P2-2, 0.22.0, D-074). Phase 3 hat begonnen: Spezialisierungen (Stufe 3) und Mission 5a „Sumpfpfad“ (P3-1, 0.25.0, D-077), Mission 5b „Ruinen“ mit Falkenhorst, Funkensäule und Fäulnis (P3-2, 0.26.0, D-078), ab Mission 6a und 6b die Wahl zwischen zwei Spezialisierungen je Turm (P3-3, 0.27.0, D-079), Mission 7 mit dem Moorkönig als Boss schließt Region 1 ab (P3-4, 0.28.0, D-090), der König ist eine eigene 3D-Figur mit Schild- und Ruffolge (FX 03, 0.28.2, D-100). Die Tafel am Turm zeigt Werte, beim Aufwerten den Vergleich und die Kampfbilanz (UI-02, 0.29.0, D-130 bis D-132). Türme stehen im Licht und auf dem Boden ihres Kampfplatzes, Bauplätze nur beim Bauen (Grafik 10, 0.29.1, D-120, D-121). Bauen mit Vorschau, Errichten statt Abwerfen, eigene Auftritte für Aufwerten und Spezialisieren, Tafel weicht Weg und Festung, Wellenvorschau (A-2, 0.44.0, D-155 bis D-159). Die Kopfleiste schwebt als Holzschilder über der Karte, Effekte haben ein Budget je Bereich, Wolken liegen unter den Figuren, Gold kommt gebündelt (A-5 Teil 2, 0.45.0, D-180 bis D-184). Türme zielen: auf dem Wachturm dreht sich ein Schütze nach dem Volk (Zwerg mit Armbrust, Elf mit Bogen) zum Ziel der Simulation und schießt, der Blitzkristall lädt sichtbar, der Pilz hebt den Hut, Stein atmet nicht (A-5 Teil 3, 0.48.0, D-185 bis D-189). Die Festung ist eine Torburg am Wegende, Bauinseln sind Grashügel mit Trockenmauer (Grafik 11, 0.47.0, D-190 bis D-195, [Review](docs/konzepte/grafik-11-kampfplatz-in-der-welt.md)); der Steinsockel ist seit 0.49.0 wieder weg, der Schatten wächst aus dem gemalten Fuß jedes Turms, die Türme haben eine Schattenseite wie die 3D-Welt und stehen im Gras (D-196, D-200 bis D-203). Ein [Review auf AAA-Niveau](docs/konzepte/aaa-review.md) (16.11.2026) legt den Plan „AAA-Schnitt“ fest: ein Ort, ein Licht, eine Kamera, ein Maßstab, Bauinseln und Leveldesign mit Gestalt (D-140 bis D-145). Plünderer und Moorkönig laufen in drei Blickrichtungen mit einheitlicher Kontur aus der gemeinsamen Kamera (0.32.0, A-3, D-160), Flitzer und Panzerbestie sind eigene 3D-Figuren (0.39.0, 0.40.0, D-161, D-162). Ab M6a heilt die Moorhexe ihre Nachbarn, ab M6b zerfällt der Pilzbalg in Sporlinge, M7 mischt beide (0.42.0, D-175 bis D-178); seit 0.43.0 sind alle drei eigene 3D-Figuren. Jede Spezialisierung hat ihr eigenes Turmbild statt eines Schilds, Auswahl und Reichweite sind ein gemalter Ring (0.34.0, A-5 Teil 1, D-170, D-171). Mission 1 ist der erste Kampfplatz als 3D-Diorama in der gemeinsamen Kamera (40°, `tools/kampfplatz-3d`), gebaut wird dort nur auf sechs Bauinseln (`map.zones`, A-4, 0.38.0, D-165 bis D-167). Gegner laufen Bögen an den Ecken, auf eigenen Spuren, mit Blickrichtung und Gewicht; jede Mission bekommt in der CI einen Kontaktabzug (A-1, 0.41.0, D-150, D-151). [Review 2](docs/konzepte/aaa-review-2-gesamtstand.md) (24.11.2026) prüft das ganze Spiel gegen Mission 1: Oberfläche korrigiert (Wellenschild, Weltkarte, Missionstafel, Leistungsprobe in den Einstellungen, 0.50.0, D-211 bis D-214), alle Kampfplätze von Mission 2 bis 7 sind Dioramen mit Bauinseln und Torburg wie Mission 1, jeder Ort mit eigenen 3D-Teilen (Pilze, Ruinen, Tümpel, Schilf) (R2-2, 0.51.0 bis 0.54.0, D-210), die Zwergenbank ist aus derselben Malerei wie die Türme (R2-3, 0.55.0), alle Tafeln haben die Haut der Holzschilder (R2-4, 0.56.0). Gelände mit Regel (Anhöhe: Reichweite, Furt: langsamer, Blitz springt weiter) und Wellenrollen im Bogen, das Labor misst Leveldesign (A-6, 0.57.0, D-230 bis D-236). Anhöhe in M4 und M7, Furt in M5a und M7, mit Bild im Diorama (A-7, 0.58.0, D-237 bis D-239). Auf der Regionskarte steht im Knoten nur die Kennung (0.58.1). Späte Wellen schwerer, das Labor prüft die Schwierigkeitskurve gegen D-146, Höhepunkt schließt das Finale ein (A-8, 0.59.0, D-240 bis D-242); seit 0.59.1 stehen alle Missionen an der Kurve, der Boss verlangt die richtige Bauweise (Karte S40). Mehrere Wege: Mission 6a hat einen zweiten Eingang, der Zettel der Wellenvorschau nennt den Eingang jeder Gruppe, am wartenden Eingang leuchtet ein Pfeil (A-9 Teil 1, 0.60.0, D-243 bis D-247); Mission 6b hat eine Kreuzung, Panzerbestien bleiben auf dem langen Weg (A-9 Teil 2, 0.61.0, D-248); in Mission 7 kommen ab Welle 7 Vorboten und im Finale der Moorkönig von Norden (A-9 Teil 3, 0.62.0, D-249, D-250). Jede Hauptmission hat nach dem ersten Sieg eine Veteran-Stufe mit eigenen Sternen (A-10, 0.63.0, D-260 bis D-263); sie zählen für die Nebenmissionen mit (0.64.1, D-283). Alle Gegner stehen im Zielmaßstab, `art-check` misst ihre sichtbare Höhe (A-3, 0.64.0, D-280 bis D-282). Die Nebenmissionen N1 (nur Wachturm und Sporenturm) und N2 (Gegner bringen kein Gold) haben ihre Sonderregel als Daten (`mission.specialRule`) und bringen beim ersten Sieg ein Banner, das aus dem Fortschritt folgt (P3-5, 0.66.0, D-320 bis D-326). „Spielen“ führt auf die gemalte Weltkarte (`world.json`, `App/World`): Tipp auf eine offene Region fliegt durch die Wolken ohne Schnitt in die Regionskarte, gesperrte Regionen erklären sich, nach dem Moorkönig reißen die Wolken über dem Eisengipfel einmal auf (W-1, 0.68.0, D-350 bis D-359). Der Schattenflieger zieht auf einer eigenen Fluglinie (`map.airPaths`) und wird nur von Türmen mit `hitsAir` getroffen; Sporen, Fähigkeit, Mauer und Furt wirken nicht auf ihn (R2-A, 0.69.0, D-360 bis D-366). Nach dem Moorkönig öffnet der Eisengipfel (`region-02.json`, `CampaignConfig.world()`): Mission 2-1 „Passfuß“ führt den Weg in Kehren den verschneiten Hang hinauf, die übrigen Knoten stehen „in Arbeit“ (R2-B Teil 1, 0.70.0, D-367 bis D-374). Mission 2-2 „Krähenschlucht“ teilt der Kampfplatz eine Schlucht ohne Bauland, die Fluglinie der Schattenflieger kreuzt den Weg dreimal (R2-B Teil 2, 0.70.1, D-375 bis D-381). In Mission 2-3 „Frostwehr“ bremst eine Schneewehe (`map.snowdrifts`) die Läufer, und ein Turm auf der Klippe (Inselart `cliff`) reicht gegen Flieger weiter (`Simulation.airRange(of:)`) (R2-B Teil 3, 0.70.2, D-382 bis D-389). Der Schildträger (`EnemyConfig.shield`) nimmt Treffer von vorn nur zu einem Teil und deckt den Gegner dicht hinter sich; die Richtung kommt aus der Lage der Quelle (`Simulation.shieldScale`), der Kettenblitz springt hinter den Schild (R2-C, 0.71.0, D-390 bis D-399). In Mission 2-5a „Gletscherweg“ sperrt eine Lawine (`map.avalanche`) zu einer festen Welle den kurzen Ast einer Gabel; Bodengegner vor der Gabel und alle späteren nehmen den Umweg (Ereignis `avalancheFell`) (R2-D Teil 1, 0.72.0, D-410 bis D-419). In Mission 2-5b „Tiefenhalle“ liegt ein Stück des Wegs im Berg (`map.tunnels`): dort zielt kein Turm, die Abdeckung zählt es nicht, das Bild blendet die Figur aus (`MissionMap.visibility`) (R2-D Teil 2, 0.72.1, D-420 bis D-429). Konter je Gegner und Turm (`EnemyConfig.towerFactors`, stark ×1,5, schwach ×0,5, immun ×0) wirken vor Schild und Rüstung; jeder Bodengegner braucht zwei Türme, die ihn treffen (T-1, 0.80.0, D-440 bis D-445). Mission 2-6a „Eisbruch“ mischt Bekanntes: Lawine, Südeingang ab Welle 3, Flieger mit Schildträgern (R2-D Teil 3, 0.80.1, D-430 bis D-434). In Region 1 tragen die Missionen die Konterwerte: Plünderer als Trupp gegen den Blitz, Flitzer und Hexe gegen die Wache, Panzerbestie immun gegen Blitz, Sporlinge immun gegen Bolzen; ein Turm zielt nie auf einen Gegner, gegen den er immun ist (`Simulation.hurts`) (T-2, 0.81.0, D-446 bis D-450). Der Wellenzettel trägt den starken Turm je Gegnerart (`EnemyConfig.strongestCounter`), die Turmtafel eine Konterreihe (`MatchupStrip`), das Ereignis `matchup` bringt goldene bzw. graue Funken und Klang (T-3, 0.82.0, D-451 bis D-453). Reihenfolge und was
auf Steffen wartet: [Roadmap](docs/production/roadmap.md), Kurzstand:
[status.md](docs/production/status.md), Versionen: [CHANGELOG.md](CHANGELOG.md).
Projekt erzeugen: `xcodegen generate` (Xcode-Projekt ist nicht eingecheckt).
Aufs Gerät: `.github/workflows/testflight.yml` (bei App-Änderungen auf main automatisch),
Hilfsskript `scripts/apple.py`. Ein Bau ist erst verfügbar, wenn Apple ihn als VALID meldet.

## Vision in drei Sätzen

Der Spieler verteidigt eine Festung gegen Wellen fantasievoller Gegner.
Gewonnen wird durch Kombinationen von Türmen, nicht durch den größten
Schadenswert. Leicht zu verstehen, taktisch tief, kurz spielbar, offline, fair.

Säulen und Zielbild: [00-vision-and-pillars.md](docs/game-design/00-vision-and-pillars.md).

Anspruch (Steffen, 25.10.2026): ein professionelles Tower Defense mit AAA-Anmutung,
an den Marktführern orientiert, ohne sie zu kopieren. Spaß zuerst, später viele
Spieler und Einnahmen. Die [Marktanalyse](docs/game-design/market-analysis.md)
fließt in jede Design- und Darstellungsarbeit ein: vor einem Designvorschlag dort
nachsehen (Abschnitt 7, Empfehlungen E1–E15), und die Liste „AAA-Anmutung"
(Abschnitt 3) ist der Maßstab für Darstellung, Ton und Bedienung.

## MVP-Grenze (Phase 1)

**Drin:** eine Karte, ein fester Weg, Bauzonen, Wachturm, Blitzturm, Sporenturm,
Plünderer, Flitzer (Panzerbestie optional), Gold, Wellen, Festungsleben, Sieg,
Niederlage, Neustart, Verkaufen, Tests.

**Vorgezogen (D-060, Steffen 25.10.2026):** Hauptmenü, Kampagnenkarte Region 1,
Festungsfähigkeit, Völkerwahl, Avatar mit Rang, Talenten und Ausrüstung (D-063 bis
D-066), Pakete R-1 bis R-7 in der [Roadmap](docs/production/roadmap.md#vorgezogen-spielrahmen-d-060).

**Nicht drin:** Zwergenbank (Phase 2), Upgrades, Multiplayer, PvP, weitere
Missionen der Kampagne, Echtgeld, Backend, Meta-Progression, 3D, steuerbarer Held.

### Scope-Verbot

Nichts außerhalb der MVP-Grenze wird gebaut, auch nicht „schon mal vorbereitet",
ohne ausdrückliche Freigabe von Steffen. Wer eine Erweiterung für nötig hält,
schreibt sie als Vorschlag ins [Entscheidungsprotokoll](docs/decisions/decision-log.md)
und fragt. Das gilt besonders für Netzcode, Monetarisierung und Völker.

## Wo was steht

| Thema | Maßgebliche Quelle |
|---|---|
| Analyse, Risiken, blockierende Fragen | [docs/production/phase-0-analyse.md](docs/production/phase-0-analyse.md) |
| Vision, Säulen | [docs/game-design/00-vision-and-pillars.md](docs/game-design/00-vision-and-pillars.md) |
| Markt, Vorbilder, Empfehlungen | [docs/game-design/market-analysis.md](docs/game-design/market-analysis.md) |
| Spielablauf, Platzierung, Bedienung | [docs/game-design/01-core-gameplay.md](docs/game-design/01-core-gameplay.md) |
| Türme, Gegner, Regeln | [docs/game-design/02-combat-and-towers.md](docs/game-design/02-combat-and-towers.md) |
| Völker, Avatar | [docs/game-design/03-races-and-avatar.md](docs/game-design/03-races-and-avatar.md) |
| Zahlen und ihre Begründung | [docs/game-design/04-economy-and-balance.md](docs/game-design/04-economy-and-balance.md) |
| **Zahlen selbst** | [mvp-mission-01.json](Packages/OddlingsCore/Sources/OddlingsCore/Resources/Balance/mvp-mission-01.json) – die einzige Quelle |
| Kampagne, Fortschritt | [docs/game-design/05-campaign-and-progression.md](docs/game-design/05-campaign-and-progression.md) |
| Monetarisierung | [docs/game-design/06-monetization.md](docs/game-design/06-monetization.md) |
| Oberfläche, HUD, Menüs | [docs/game-design/07-ui-ux.md](docs/game-design/07-ui-ux.md) |
| Architektur, Module, Datenfluss | [docs/technical/architecture.md](docs/technical/architecture.md) |
| Grafikstil, Asset-Vertrag, Figuren | [docs/art/](docs/art/art-direction.md) |
| Datenmodelle | [docs/technical/data-models.md](docs/technical/data-models.md) |
| Tests | [docs/technical/testing-strategy.md](docs/technical/testing-strategy.md) |
| **Gemeinsame Arbeitsliste**: Phasen, Als Nächstes, Wartet auf Steffen | [docs/production/roadmap.md](docs/production/roadmap.md) |
| Stand für Steffen (Fertig / Läuft / Als Nächstes) | [docs/production/status.md](docs/production/status.md) |
| Offene Fragen, wer entscheidet | [docs/production/offene-fragen.md](docs/production/offene-fragen.md) |
| Konzepte, die auf Entscheidung warten | [docs/konzepte/phase-2-3.md](docs/konzepte/phase-2-3.md) |
| Arbeitspakete | [docs/production/backlog.md](docs/production/backlog.md) |
| Entscheidungen | [docs/decisions/decision-log.md](docs/decisions/decision-log.md) |

Eine Designentscheidung steht an **genau einer** Stelle. Andere Dokumente
verlinken, statt zu wiederholen. Zahlen stehen nur in der Konfiguration.

## Kennzeichnung

**[ENTSCHIEDEN]** von Steffen bestätigt · **[HYPOTHESE]** muss sich im Test
bewähren · **[VORSCHLAG]** von Claude, wartet auf Freigabe · **[OFFEN]**.
Wichtige Spielregeln werden nie erfunden, ohne sie als Vorschlag zu markieren.

## Architekturregeln (nicht verhandelbar ohne Eintrag im Entscheidungsprotokoll)

1. Spielregeln leben in `Packages/OddlingsCore`, das nur Foundation importiert.
   Kein SpriteKit, SwiftUI oder UIKit dort.
2. Eingaben sind Befehle (`build`, `sell`, `callNextWave`). Darstellung ändert nie
   Zustand direkt.
3. Die Simulation meldet Ereignisse; Effekte und Ton hängen an Ereignissen.
4. Zustand ist ein `Codable`, `Equatable` Wert.
5. Fester Takt (30/s). 2× heißt mehr Schritte, nicht größere.
6. Keine Iteration über `Dictionary`/`Set` in der Simulation, kein `Date()`, kein
   Zufall außer dem gesäten Generator im Zustand.
7. Keine Zahlenwerte im Code. Ausnahme: Testkonfigurationen in den Tests.
8. Kommentare begründen *warum*, nicht *was*.

## Arbeitsweise

Bei jeder größeren Aufgabe: relevante Dokumente lesen → Repo-Zustand prüfen
(`git status`, `git log`) → **Konzept und Architektur entwerfen und festhalten**
→ offene Entscheidungen und Risiken nennen → in kleinen Schritten umsetzen → testen → Dokumente und Backlog nachziehen →
berichten (was geändert, welche Tests liefen, was offen ist).

Kleine, eindeutige Änderungen direkt. Bei Auswirkungen auf Spielgefühl,
Architektur, Aufwand oder Monetarisierung: anhalten, Optionen mit Empfehlung
vorlegen.

**Erst Konzept, dann Umsetzung** (Steffen, 25.10.2026). Vor dem ersten Code
eines Arbeitspakets liegt `docs/konzepte/<wp>-<name>.md` mit Ziel, Umfang,
Architektur (Datenfluss, wer was darf), Bedienentscheidungen, Sicherheit und
Testplan. Kleine Korrekturen brauchen keins. Das Konzept geht im selben PR mit.

**Doku wächst mit jeder Auslieferung (D-067, Steffen 27.10.2026).** Wer Verhalten,
Daten, Schirme oder Abläufe ändert, zieht im selben PR nach: Architektur
(`architecture.md`, `data-models.md`, `testing-strategy.md`), Design
(`docs/game-design/`, `docs/art/`), Konzept, Roadmap, `status.md`, „Stand“ oben und
CHANGELOG. Ein PR ohne passende Doku ist nicht fertig. Die CI prüft den prüfbaren
Teil (`scripts/regeln-pruefen.sh`). Welche Änderung welches Dokument berührt:
Skill [`arbeitspaket-ausliefern`](.claude/skills/arbeitspaket-ausliefern/SKILL.md), Abschnitt 4.

**Nichts blockiert unbemerkt (D-067).** Jede Entscheidungskarte für Steffen meldet
der Thread im selben Zug dem Coordinator (`message_coordinator`), der sie im
Projektchat mit Link zeigt, und trägt sie in der Roadmap unter „Wartet auf Steffen“
ein. Beantwortet: ins Entscheidungsprotokoll, Zeile aus der Roadmap streichen.

Ein Arbeitspaket = ein Pull Request. Nach Steffens Wahl vom 25.10.2026 kommt
Arbeit per PR, nicht direkt auf `main`.

Ablauf von der Umsetzung bis zum Bau in TestFlight:
[`.claude/skills/arbeitspaket-ausliefern`](.claude/skills/arbeitspaket-ausliefern/SKILL.md).

**Absprachen mit Steffen (25.10.2026):**
- Claude arbeitet das Backlog selbstständig ab, führt PRs bei grüner CI selbst
  zusammen und richtet Zugänge selbst ein. Steffen wird gefragt bei Design-,
  Feature- und Architekturentscheidungen, mit Optionen und Empfehlung, und lieber
  einmal zu viel als zu wenig, wenn etwas unklar ist.
- Jede Absprache und Entscheidung wird festgehalten: Entscheidungen im
  [Entscheidungsprotokoll](docs/decisions/decision-log.md), Arbeitsregeln hier,
  wiederkehrende Abläufe als Skill unter `.claude/skills/`.
- Jede Auslieferung bekommt eine Version und einen Eintrag in
  [CHANGELOG.md](CHANGELOG.md), mit Baunummer, sobald Apple den Bau als VALID meldet.

## Testen

- Simulation: `swift test -c release -Xswiftc -enable-testing --package-path Packages/OddlingsCore` (ab WP-02; Release, weil die Balancetests sonst über 20 Minuten brauchen).
- Balance: `BalanceTests` im Paket (Bot-Bauweisen aus `simStrategies`, Reserve je Bauweise).
- Jede Balanceänderung: Balancetests laufen lassen und Ergebnis in
  [04](docs/game-design/04-economy-and-balance.md) nachtragen.
- Jeder neue Test wird einmal rot gesehen.
- **Cloud-Sitzungen:** Swift für Linux kommt über `scripts/swift-linux.sh`, das der
  Startup-Haken in `.claude/settings.json` im Hintergrund lädt (Log
  `/tmp/swift-linux.log`, ca. 1 Minute). Damit läuft `swift test` für OddlingsCore.
  Die App (SwiftUI, SpriteKit) baut nur die macOS-CI; über sie nie behaupten, sie
  sei grün, ohne den CI-Lauf.
- **UI-Tests:** jede Klasse erbt von `E2ETestCase` (D-512). Ein zufällig roter Test wird
  nicht wiederholt, sondern seine Ursache gesucht; der Bericht jedes Shards nennt Art
  und Last (D-514, D-515).

## Qualität und Sicherheit (Steffen, 25.10.2026, gilt für jede Auslieferung)

- **Jede Auslieferung bringt Tests mit.** Ein PR, der Verhalten ändert, enthält
  die Tests dafür; Regeln in der Simulation, Darstellung in den App-Tests
  (`AppTests/`). Kein PR ohne neue oder angepasste Tests, außer reinen Dokumenten.
- **Die CI prüft alles, was geprüft werden kann**: Regeln (`scripts/regeln-pruefen.sh`),
  Simulation unter Linux, App-Bau, App-Tests und Probelauf im Simulator. Zusammengeführt
  wird nur bei grünem Lauf. Was neu dazukommt und prüfbar ist, bekommt einen Schritt
  dort, statt nur beschrieben zu werden.
- **Saubere Architektur**: die Architekturregeln oben, ein Modul je Aufgabe, keine
  zweite Umsetzung derselben Sache. Wer eine Regel brechen will, schreibt einen
  Eintrag ins Entscheidungsprotokoll.
- **Sicherheit**: Schlüssel und Zertifikate nur in GitHub-Secrets, nie im Repo und
  nie im Protokoll. Abläufe mit knappen Rechten (`permissions` auf oberster Ebene),
  fremde Actions nur an einem festen Commit. Keine Fremdbibliotheken ohne Eintrag im
  Entscheidungsprotokoll. Alles, was von außen kommt (Konfiguration, Spielstand),
  wird beim Laden geprüft, bevor es die Simulation erreicht. Kein Netzcode im MVP.
  `scripts/regeln-pruefen.sh` hält die prüfbaren Teile davon fest.

## Verwandte Projekte von Steffen

Zählora (Repo PulseMeter) und Stack & Siege (Repo Fortress) sind bereits über
Xcode/XcodeGen und TestFlight ausgeliefert. Erprobte Abläufe lassen sich von dort
übernehmen, insbesondere `.claude/skills/xcode-workflow` und
`.claude/skills/projekt-baukasten` (PulseMeter) sowie `.claude/skills/spielgrafik`
(Fortress). Übernehmen heißt: lesen, anpassen, hier ablegen – nicht blind kopieren.
