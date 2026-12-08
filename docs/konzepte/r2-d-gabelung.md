# Konzept R2-D: Gabelung des Eisengipfels (Lawine, Stollen, 2-5a bis 2-6b)

Status: Wegarten und Missionen aus dem Region-2-Konzept (2.2, 2.4, D-346) **[ENTSCHIEDEN]**,
Umsetzung D-410 bis D-439 [gilt] · Stand 08.12.2026 · Versionen 0.72.0 bis 0.72.3 · Grundlage:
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
| 0.72.2 | R2-D Teil 3 | Mission **2-6a Eisbruch**: Flieger und Schildträger, zwei Eingänge, Lawine als Bekanntes |
| 0.72.3 | R2-D Teil 4 | Mission **2-6b Schmiedeherz**: Moorhexe hinter dem Schild, Stollen als Bekanntes |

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

D-420 bis D-429 gelten für Teil 2 (Stollen), D-430 bis D-439 für 2-6a und 2-6b; sie werden mit
ihrem Teil hier eingetragen.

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
