# Konzept R2-D: Gabelung des Eisengipfels (Lawine, Stollen, 2-5a bis 2-6b)

Status: Wegarten und Missionen aus dem Region-2-Konzept (2.2, 2.4, D-346) **[ENTSCHIEDEN]**,
Umsetzung D-410 bis D-439 [gilt] · Stand 08.12.2026 · Versionen 0.72.0, 0.72.1, 0.80.1 und 0.80.2 (nach 0.80.0 des Rebalancings neu nummeriert) · Grundlage:
[Region 2 und Weltkarte](region-2-und-weltkarte.md), [R2-C](r2-c-schildtraeger.md),
[A-9 Mehrere Wege](a-9-mehrere-wege.md).

## Ziel

Nach dem Runentor teilt sich der Eisengipfel: oben über den Gletscher, unten durch die alte
Zwergenmine. Jeder Ast bringt eine **Wegart**, die das Bauen verändert, ohne eine neue Gegnerart zu
brauchen:

- **Lawine** (oben): Ein Weg wird in einer angekündigten Welle verschüttet, alle nehmen danach den
  Umweg. Der Spieler baut für jetzt **und** für später.
- **Stollen** (unten): Ein Stück des Wegs liegt im Berg. Dort ist kein Gegner zu sehen und nicht zu
  treffen; es zählt die Stelle, an der sie wieder herauskommen.

## Umfang und Reihenfolge

| Version | Paket | Inhalt |
|---|---|---|
| 0.72.0 | R2-D Teil 1 | Lawine im Kern und in der App, Mission **2-5a Gletscherweg** |
| 0.72.1 | R2-D Teil 2 | Stollen im Kern und in der App, Mission **2-5b Tiefenhalle** |
| 0.80.1 | R2-D Teil 3 | Mission **2-6a Eisbruch**: Flieger und Schildträger, zwei Eingänge, Lawine als Bekanntes |
| 0.80.2 | R2-D Teil 4 | Mission **2-6b Schmiedeherz**: Moorhexe hinter dem Schild, Stollen als Bekanntes |

Nicht: Frostwyrm und 2-7 (R2-E, 0.73.0), Nebenmissionen N3/N4 (R2-F, 0.74.0), 3D-Figuren der
Region-2-Gegner (Figurenrunde).

## Regeln Teil 1: Lawine

| Nr. | Regel | Warum |
|---|---|---|
| D-410 | **Lawine** (`map.avalanche`): `path` (gesperrter Bodenweg), `detour` (Umweg), `wave` (Nummer der Welle, ab 1) und `rect` (Zellen des Schneebretts, für Bild und Prüfung). Höchstens eine Lawine je Mission. | Eine Wegart als Daten am Weg (Region-2-Konzept 2.4), keine neue Gegnerart. |
| D-411 | **Wann**: Die Lawine geht in dem Takt ab, in dem Welle `wave` beginnt (gerufen oder von selbst). Ereignis `avalancheFell(rerouted:)` gleich nach `waveStarted`, vor dem ersten Gegner dieser Welle. | Fester, angekündigter Zeitpunkt: Der Spieler kann planen, die Simulation bleibt bestimmt (Regel 6). |
| D-412 | **Gemeinsamer Anfang**: `path` und `detour` beginnen gleich und trennen sich an einer Gabel. Wer zum Lawinenzeitpunkt auf dem gesperrten Weg noch vor der Gabel läuft, wechselt auf den Umweg und behält seine Strecke. Wer schon hinter der Gabel ist, läuft weiter (das Schneebrett liegt gleich hinter der Gabel). Wer aus einer früh gerufenen Welle noch auf dem gesperrten Weg erscheinen sollte, erscheint auf dem Umweg. | Niemand verschwindet, niemand springt. Die Prüfung verlangt, dass beide Wege bis zur Gabel gleich sind und das Schneebrett höchstens `avalancheForkSlack` (1,5 Felder) hinter ihr liegt. |
| D-413 | **Wellen sind ehrlich**: Ab Welle `wave` darf keine Gruppe mehr den gesperrten Weg nehmen; das prüft `ConfigValidation`. Die Wellen nennen ihren Weg selbst (`group.path`), die Lawine schreibt nichts um. | Eine Wahrheit: Was die Datei sagt, läuft. Gewichte für Bot und Abdeckung (A-9) stimmen damit von selbst. |
| D-414 | **Ankündigung**: Der Zettel der Wellenvorschau trägt in der Welle der Lawine ein rotes Schild „Lawine!“ über dem Zettel, VoiceOver liest es mit. Ein Warnschild im Gelände entfällt: Ein gemaltes Schild im Diorama läge nach der Lawine weiter da. | Lesbarkeit (E3): Bauen für später geht nur, wenn man es weiß. |
| D-415 | **Bild**: Vor der Lawine liegt der Weg frei. Beim Abgang rutscht ein Schneebrett (eigenes Bild `prop_avalanche`) von oben auf den Weg, mit Staubwolke, dem stärksten Ruck im Spiel (`shakeAvalanche`), Donner (Steinregen und versinkende Mauer eine Oktave tiefer, kein neuer Klang nach D-082) und starker Haptik. Danach bleibt es liegen. | Der Weg ist sichtbar zu; niemand fragt, warum die Gegner umkehren. |
| D-416 | **Fortsetzen**: Ob die Lawine schon liegt, folgt aus der Wellennummer; kein neues Feld im Spielstand. | Stände und Prüfsummen ohne Lawine bleiben gleich (P2-2). |
| D-417 | **Mission 2-5a Gletscherweg**: ein Eingang, der Weg gabelt sich nach wenigen Feldern. Kurz: quer über das Eisfeld zwischen Gletscherspalten. Umweg: im Bogen am Hang entlang. Lawine in Welle 7 von 12 (nach der Atempause, vor dem Höhepunkt). Inseln an beiden Ästen und am gemeinsamen Ende; die Inseln am kurzen Ast verlieren mit der Lawine ihren Sinn, die am Ende nie. Schildträger und Schattenflieger als Bekanntes. | Bauen für jetzt und später; das Ende belohnt Weitsicht, der kurze Ast den schnellen Gewinn. |
| D-418 | **Neuheit `avalanche`**: „Neu: Lawine“ auf Tafel und Knoten. | Wie D-397. |
| D-419 | **Labor 2-5a**: Zielreserve 1,22 nach der Kurve, Menschenbot 0,5; jede Monokultur verliert. Kerntest: Sechs Wachtürme nur am kurzen Ast erlegen nach der Lawine weniger als ein Viertel dessen, was dieselben sechs am Ende erlegen (gemessen 0 zu 7, vorher 70 zu 83). Das Labor warnt, dass vor der Spitze Wellen so viel kosten wie der Höhepunkt: Menschenbots, die nur für jetzt bauen, scheitern an der ersten Welle nach der Lawine. Das ist die Lehre der Mission, keine Schieflage. | Die Lawine muss spürbar sein; Bauen nur für jetzt wird bestraft. |

## Regeln Teil 2: Stollen

| Nr. | Regel | Warum |
|---|---|---|
| D-420 | **Stollen** (`map.tunnels`): Liste von `{ path, from, to }`, Strecke in Feldern entlang eines Bodenwegs. Ein Gegner auf diesem Weg mit `from ≤ distance < to` ist **im Berg**. | Wegart als Daten am Weg (Region-2-Konzept 2.4). Strecke statt Zellen: Ein Stollen folgt dem Weg auch um Ecken, und die Simulation kennt `distance` ohnehin. |
| D-421 | **Im Berg** ist ein Gegner kein Ziel: kein Turm zielt oder trifft, die Kette springt weder hinein noch heraus, Sporen, Einschläge und Steinregen erreichen ihn nicht. Was schon wirkt (Bremse, Verwundbarkeit), läuft weiter; die Moorhexe heilt auch im Berg. Ein Schildträger im Berg deckt niemanden. Eine Stelle: `Simulation.canHit`. | Der Stollen nimmt Sicht, nicht Zeit: Wer vor dem Berg bremst oder markiert, hat davon auch nachher etwas (Kernsynergie bleibt). |
| D-422 | **Grenzen**: nur auf Bodenwegen, mindestens `terrain.tunnel.minLength` lang (2 Felder), beginnt hinter dem Eingang (`from ≥ 1`) und endet mindestens `terrain.tunnel.exitSpace` (3 Felder) vor dem Tor; zwei Stollen eines Wegs überlappen nicht. `ConfigValidation` prüft alles. | Niemand verschwindet am Eingang oder taucht erst in der Torburg auf; am Ausgang bleibt Raum zum Kämpfen. |
| D-423 | **Abdeckung**: Wegstücke im Berg zählen beim Wählen einer Bauzelle nicht (`MissionMap.coverage`, Mitspieler, Hand des Einstiegs, Laborbots). | Sonst bauen Bots und Hand an der Bergflanke und treffen nie. |
| D-424 | **Bild**: Im Diorama liegt über dem Stollen ein Felsrücken, an beiden Enden ein Mundloch mit Holzrahmen und Laterne. Gegner verblassen am Mundloch über `BattleStyle.tunnelFade` (ein halbes Feld), Lebensleiste und Schatten mit. Kein neuer Klang (D-082). | Man sieht, wohin sie gehen und wo sie herauskommen; kein Gegner springt. |
| D-425 | **Fortsetzen**: Ob einer im Berg ist, folgt aus Weg und Strecke; kein neues Feld im Spielstand. | Prüfsummen und Stände ohne Stollen bleiben gleich (P2-2). |
| D-426 | **Mission 2-5b Tiefenhalle**: ein Eingang links oben, nach wenigen Feldern verschwindet der Weg im Berg und kommt rechts oben wieder heraus, biegt dann nach unten zum Tor. Inseln am Eingang, am Ausgang und an der Biegung; über dem Berg keine. Schildträger und Schattenflieger als Bekanntes, 12 Wellen. | Wer am Eingang alles baut, verliert die Hälfte der Strecke; der Ausgang ist die Stelle, wo es zählt (Region-2-Konzept 2.4). |
| D-427 | **Neuheit `tunnel`**: „Neu: Stollen“ auf Tafel und Knoten. | Wie D-397, D-418. |
| D-428 | **Labor 2-5b**: Zielreserve nach der Kurve, Menschenbot 0,5; jede Monokultur verliert. | Wie jede Mission (D-073). |
| D-429 | **Kerntest**: Türme, die nur das Stück im Berg in Reichweite haben, erlegen nichts; dieselbe Zahl am Ausgang erlegt Gegner. | Der Stollen muss spürbar sein. |

## Regeln Teil 3: Mission 2-6a Eisbruch

Keine neue Regel im Kern: 2-6a mischt Bekanntes (Lawine, Flieger, Schildträger) mit einem zweiten
Eingang (A-9).

| Nr. | Regel | Warum |
|---|---|---|
| D-430 | **Mission 2-6a Eisbruch**: Eingang West gabelt sich nach sechs Feldern am Abbruch; der kurze Ast fällt durch den Eisbruch nach Süden und läuft unten zum Tor, der Umweg bleibt oben am Grat. Zwölf Wellen. Inseln: Vorfeld, Abbruch, Eisbruch, Nordgrat, Schlucht, Torfeld. | Region-2-Konzept 2.4: der obere Ast endet mit dem Bekannten in neuer Mischung. |
| D-431 | **Zweiter Eingang**: Ab Welle 3 kommt ein Teil der Läufer aus der Schlucht im Süden und mündet unten in den kurzen Ast. Der Zettel nennt ihn „von Süden“ (D-243). | Wer nur am Westeingang baut, lässt den Süden frei; nach der Lawine verlagert sich der Westen nach oben, der Süden bleibt unten. |
| D-432 | **Flieger und Schildträger zusammen** in mindestens drei Wellen: Der Schild deckt die Läufer, während die Luftabwehr nach oben schaut. | Die Mischung ist die Prüfung der Mission (Region-2-Konzept). |
| D-433 | **Lawine als Bekanntes** in Welle 6: sperrt den kurzen Ast gleich hinter der Gabel; der Südeingang bleibt offen und nutzt den unteren Weg weiter. Das Vorfeld sieht den Südeingang nicht. | Bauen für jetzt und später, jetzt mit zwei Fronten. |
| D-434 | **Labor 2-6a**: Zielreserve 1,20, Menschenbot 0,5; jede Monokultur verliert. | Wie jede Mission (D-073). |

## Regeln Teil 4: Mission 2-6b Schmiedeherz

Keine neue Regel im Kern: 2-6b ist das Ende des unteren Asts und mischt Stollen, Schildträger und
Moorhexe.

| Nr. | Regel | Warum |
|---|---|---|
| D-435 | **Mission 2-6b Schmiedeherz**: Eingang West unten, der Weg steigt zur Esse, läuft oben durch den Stollen (10,5 bis 15,5 von 25 Feldern) und fällt nach dem Mundloch zum Tor. Zwölf Wellen. Inseln: Eingang, Esse, Amboss, Halde, Torweg (Esse und Amboss mit einer Zelle Abstand). | Region-2-Konzept 2.4: der untere Ast endet mit dem Bekannten in neuer Mischung. |
| D-436 | **Hexe unter dem Schild**: Die Moorhexe läuft hier so schnell wie der Schildträger (0,7) und startet 1,4 s hinter ihm. Wer von vorn schießt, trifft sie gedeckt; sie heilt die Gruppe, solange sie lebt. | Schild und Heilung zusammen verlangen Schaden von der Seite oder von hinten. |
| D-437 | **Stollen als Bekanntes** im Mittelstück: Inseln am Eingang und an der Esse sehen die erste Hälfte, Halde und Torweg die zweite. | Bauen vor und hinter dem Berg, wie in 2-5b gelernt. |
| D-438 | **Flieger** auf einer Linie über den Berg zum Tor, in vier Wellen. | Region 2 hält die Luftabwehr wach. |
| D-439 | **Labor 2-6b**: Zielreserve 1,20, Menschenbot 0,5; jede Monokultur verliert. Ergebnis 1,26, Menschenbot 67 %. Die Mission führt die Bauweise „Fäulnis mit Falkenhorsten“ auch als Mischung (`Mix mit Fäulnis und Falkenhorsten`), damit der Balancetest D-071 sie als beste Mischung findet. | Wie jede Mission (D-073). |

## Testplan Teil 3

- Kern (`IceFallTests`): 2-6a lädt und ist gültig, zwei Eingänge, Lawine in Welle 6, Südeingang ab
  Welle 3, Flieger und Schildträger in mindestens drei Wellen zusammen, das Vorfeld sieht den Süden
  nicht, die Schlucht schon, Knoten nach 2-5a, Blitz allein verliert; einmal rot gesehen (Südgruppe
  verlegt, Vorfeld an die Schlucht).
- App (`IceFallAppTests`): Zettel nennt „von Süden“ erst ab Welle 3, warnt in Welle 6 vor der Lawine,
  Bodenbild und Licht.
- E2E (`IceFallE2ETests`): 2-6a ab Welle 5, der Zettel nennt „von Süden“, nach dem Rufen „Lawine“.

## Testplan Teil 4

- Kern (`ForgeHeartTests`): 2-6b lädt und ist gültig, Stollen im Mittelstück, Hexe so schnell wie
  der Schildträger und hinter ihm in mindestens fünf Wellen, in den ersten sieben Wellen läuft eine
  Hexe unter einem Schild (Treffer von vorn kleiner), Knoten nach 2-5b, Blitz allein verliert; einmal
  rot gesehen (Hexen 30 s später: keine Deckung, Blitz gewinnt).
- `RegionTwoTests`: 2-6b offen nach 2-5b, der Boss 2-7 steht „in Arbeit“.
- App (`ForgeHeartAppTests`): Zettel nennt Moorhexe und Schildträger in derselben Welle, Bild, Licht.
- E2E (`ForgeHeartE2ETests`): 2-6b ab Welle 4, der Zettel nennt die Hexe, nach dem Rufen
  verschwinden Gegner im Stollen (`imbergbisher`).

## Architektur Teil 1

- Kern: `MapConfig.avalanche: AvalancheConfig?` mit `path`, `detour`, `wave`, `rect: CellRect`.
  `MissionMap` rechnet einmal die **Gabel** (Strecke, bis zu der beide Wege gleich sind).
- `Simulation`: beim Beginn einer Welle `wave` (Index `wave - 1`) die Umleitung: eine Schleife über
  das Array der Gegner, wer auf `path` mit `distance ≤ fork` läuft, bekommt `route = detour`.
  Danach `avalancheFell`. Kein Zufall, keine Tabelle.
- `ConfigValidation`: Wege vorhanden und Bodenwege, `path ≠ detour`, gemeinsamer Anfang bis zur Gabel,
  Schneebrett auf `path` höchstens `avalancheForkSlack` hinter der Gabel, `wave` in den Wellen,
  keine Gruppe ab `wave` auf `path`.
- `avalancheForkSlack` steht in der Balance-Konfiguration (Regel 7), nicht im Code.
- App: `FxDirector.avalanche` legt das Schneebrett in die Effektebene (wie die Mauer des Bollwerks),
  mit Auftritt am Ereignis und ohne nach neuem Aufbau; `SoundMoment.avalanche`,
  `FeedbackPlayer` (stark); `WaveForecast.avalanche` setzt das Schild am Zettel.
- Testhilfe `--e2e-ab-welle N` verschiebt die Welle der Lawine mit, damit sie zur gekürzten
  Wellenliste passt.
- Zustand nach dem Laden: Das Bild fragt `MissionMap.avalancheHasFallen(waveIndex:)` (D-416).

## Architektur Teil 2

- Kern: `MapConfig.tunnels: [TunnelConfig]?` (`path`, `from`, `to`), `TerrainConfig.tunnel:
  TunnelRule?` (`minLength`, `entrySpace`, `exitSpace`). `MissionMap.isHidden(route:distance:)` und
  `visibility(route:distance:fade:)` (0 im Berg, 1 draußen, dazwischen linear am Mundloch, für das Bild).
- `MissionMap.coverage` zählt je Weg nur die sichtbaren Stücke: `PathGeometry.slice(from:to:)`
  schneidet den Weg an den Stollen in Teilwege (`visibleRoutes`, einmal beim Laden); ohne Stollen
  ist die Rechnung bitgleich (D-423).
- `Simulation.canHit` verlangt zusätzlich `!isHidden`; `shieldScale` nimmt nur sichtbare Träger.
- Labor: `LabBot` lässt Stichproben im Berg weg.
- App: `EnemyNode.veil` hüllt alle Teile der Figur (Körper, Schatten, Aura, Leiste, Abzeichen) ein;
  `BattleScene` setzt je Bild `exposure` (= `veil.alpha`) aus `visibility`. `alpha` des Knotens
  selbst bleibt dem Erscheinen (`FxDirector.spawn`), sonst überschrieben sich beide. Kein Effekt am
  Mundloch, damit nichts flackert, wenn viele hintereinander hineinlaufen.
- Werkzeug: `plan.py` legt über jeden Stollen einen Felsrücken (Felsen mit `berg`, zum oberen Rand
  hin größer), an seine Enden je einen Höhlenbuckel und ein `mundloch` (Balkenrahmen, Laterne),
  gedreht nach der Wegrichtung, und lässt den Weg im Berg aus dem Boden weg; `diorama.py` baut sie,
  eine Höhle mit Maul nach links wird gespiegelt statt gedreht. `art-check` erlaubt `berg`-Felsen
  nur über Wegstücken im Berg.

## Sicherheit

Nur Daten aus dem App-Bündel, beim Laden geprüft. Kein Netz zur Laufzeit; Bild und Klang entstehen
vorher im Werkzeug (FLUX lokal, CC0-Klang).

## Testplan Teil 1

- Kern (`AvalancheTests`): Lawine geht genau zu Beginn der Welle ab, nicht vorher; Gegner vor der
  Gabel wechseln mit gleicher Strecke, dahinter nicht; Flieger unberührt; Ereignis einmal; Stand mit
  Lawine übersteht Sichern und Laden; jede Prüfung einmal rot (Wege ungleich, Schneebrett zu weit,
  Gruppe auf gesperrtem Weg, Welle außerhalb).
- `GlacierPathTests`: 2-5a lädt, Lawine in Welle 7, nach ihr nur der Umweg, Monokultur verliert,
  Türme nur am kurzen Ast erlegen nach der Lawine weniger als ein Viertel dessen, was dieselben Türme am Ende erlegen (D-419).
- App: Text im Zettel, Ereignis führt zu Effekt und Klang, Schneebrett nach dem Laden sichtbar,
  Bodenbild und Licht für 2-5a.
- E2E (`AvalancheE2ETests`): 2-5a ab der Welle vor der Lawine, rufen, der Satz des Zettels nennt
  „Lawine“, nächste Welle rufen, der Effektzähler `avalanches` steht auf 1.
- art-check: Kampfplatz 2-5a und `prop_avalanche` im Vertrag.

## Testplan Teil 2

- Kern (`TunnelTests`): im Berg kein Ziel für Wachturm, Kette, Sporen, Steinregen; draußen wieder;
  Bremse läuft im Berg weiter; Grenzen genau bei `from` und `to`; Flieger nie im Berg; Schildträger im
  Berg deckt nicht; Abdeckung zählt den Berg nicht, ohne Stollen bitgleich; jede Prüfung einmal rot
  (zu kurz, zu nah am Tor, Überlappung, Fluglinie, unbekannter Weg, Gelände fehlt oder ungenutzt).
- `DeepHallTests`: 2-5b lädt, ein Stollen, Neuheit, Blitz allein verliert, Türme nur am Berg erlegen
  nichts, am Ausgang schon (D-429).
- App: Sichtbarkeit am Mundloch (0, halb, 1), Neuheit, Bodenbild und Licht für 2-5b.
- E2E (`TunnelE2ETests`): 2-5b, Welle rufen; die Szene meldet Gegner im Berg (`imberg=` in `scene.art`)
  und danach wieder sichtbare.
