# A-9: Mehrere Wege in Region 1 (0.60.0 bis 0.62.0)

Stand 01.12.2026 · Paket A-9 des [AAA-Schnitts](aaa-review.md) · Entscheidung D-147
(Steffen, 16.11.2026, Karte S31): „M6a zwei Eingänge, M6b Kreuzung, M7 zweiter Eingang im
Finale“ · Weg-Grammatik aus dem [Leveldesign](aaa-leveldesign.md#weg-grammatik).

## Ziel

Bis M5b lernt der Spieler auf einem Weg, wo ein Turm viel Weg sieht (Kehre, Schleife,
Furt). Ab M6 soll er seine Verteidigung **teilen oder bündeln** müssen:

- **M6a, zwei Eingänge:** Ein zweiter Weg kommt von unten und trifft den alten vor der
  östlichen Kehre. Wer nur am alten Eingang baut, lässt die Hälfte durch; wer am
  Treffpunkt bündelt, steht stark, aber spät.
- **M6b, Kreuzung:** Zwei Wege kreuzen sich in der Mitte der Ruinen. Ein Turm am Kreuz
  sieht beide; die Insel dort ist der teuerste Ort der Mission.
- **M7, zweiter Eingang im Finale:** Neun Wellen kommen vom gewohnten Eingang, der
  Moorkönig und seine Begleiter im Finale von einem zweiten. Wer die ganze Mission nur
  den ersten Weg verteidigt, steht vor dem Boss falsch; die Wellenvorschau sagt es vorher.

## Umfang

Drei Auslieferungen, je eine Mission, weil jede ihr Diorama neu braucht und jede für sich
spielbar und geprüft sein soll:

| Version | Inhalt |
|---|---|
| 0.60.0 | Regel (mehrere Wege, Welle nennt den Weg), Darstellung aller Wege, Vorschau zeigt den Eingang; **M6a** mit zweitem Eingang, Diorama neu |
| 0.61.0 | **M6b** mit Kreuzung, Diorama neu |
| 0.62.0 | **M7** mit zweitem Eingang im Finale, Diorama neu |

Nicht drin: Gegner, die unterwegs den Weg wechseln oder wählen; Wege, die sich teilen
(ein Gegner kommt immer genau einen Weg entlang); mehr als eine Festung.

## Architektur

**Daten** (`MapConfig`, `SpawnGroup`):

- `map.path` bleibt Weg 0. Neu optional `map.paths: [[Point]]` mit den weiteren Wegen
  (Weg 1, 2 …). Fehlt das Feld, ist alles wie heute; Prüfsummen und alle Missionen bis M5b
  bleiben unverändert.
- `SpawnGroup.path: Int?` nennt den Weg einer Gruppe; fehlt es, Weg 0.
- `ConfigValidation` prüft beim Laden: jeder Weg hat zwei Punkte, **alle Wege enden im
  selben Punkt** (eine Festung, eine Torburg), jede genannte Wegnummer existiert, kein
  Bauplatz und keine Insel liegt näher als `minDistanceFromPath` an irgendeinem Weg.

**Zustand:** `Enemy.route: Int?` (nil = Weg 0). Codable mit Rückfall, damit gesicherte
Missionen (P2-2) weiter laden. Gegner aus einem Zerfall (Pilzbalg) übernehmen den Weg
ihres Elternteils.

**Simulation:** Jede Stelle, die heute `map.path` liest, fragt den Weg des Gegners
(`map.route(of:)`): Position, Reichweite, Heilung, Furt, Durchbruch (Länge je Weg),
Zerfall. Iteration nur über Arrays in fester Reihenfolge (Regel 6).

- **Steinregen und Mondmal** treffen eine Stelle; die Stelle rastet am nächsten Punkt
  **irgendeines** Wegs ein (Gleichstand: kleinere Wegnummer). Getroffen wird, wer dort
  steht, gleich auf welchem Weg.
- **Bollwerk** (Mauer): Die Mauer steht an einer Stelle der Welt. Sie hält jeden Gegner
  auf, dessen Weg dort vorbeiführt und der die Stelle noch nicht passiert hat. Die
  Stelle auf jedem Weg wird beim Wirken einmal berechnet und im Zustand gespeichert.
  Auf einem Teilstück, das zwei Wege gemeinsam haben, hält sie also beide.
- **Bauen:** Abstand zum Weg ist der kleinste Abstand zu allen Wegen.

**Labor und Bots:** `PathGeometry.coverage` wird über alle Wege summiert, gewichtet mit
dem Anteil der Gegner je Weg in der Mission; so wählt der gierige Bot Inseln nach dem, was
dort wirklich vorbeikommt. Neue Labor-Kennzahl `wege|<Mission>`: Jeder Weg muss in den
Siegen der Bots mindestens einen Turm in Reichweite haben, sonst Warnung (ein Weg, den
niemand verteidigen muss, ist kein Weg).

**App:**

- Alle Wege werden gezeichnet (Vorschau-Linie, Spuren `PathView` je Weg, Reichweite beim
  Bauen zeigt die Abdeckung auf allen Wegen).
- Die Torburg steht am gemeinsamen Ende.
- **Wellenvorschau** (D-159): siehe Karte S41 unten.
- Diorama: `tools/kampfplatz-3d` zeichnet jeden Weg aus der Missionsdatei; die Orte
  bekommen ihre zweite Wegspur und einen zweiten Waldrand mit Öffnung als Eingang.

## Bedienung: Woher kommt die Welle? (Karte S41, D-243)

Der Spieler muss vor dem Rufen wissen, welcher Eingang dran ist, sonst ist die Teilung
Glück statt Plan (Säule „fair“).

| Option | Was der Spieler sieht |
|---|---|
| **A (Empfehlung)** | Der Zettel der Wellenvorschau zeigt je Gegnergruppe ihren Eingang, und am Eingang der nächsten Welle leuchtet ein gemalter Pfeil, solange die Welle wartet |
| B | Nur der Pfeil am Eingang, kurz bevor die Welle kommt |
| C | Nichts: Man sieht es, wenn die Gegner kommen |

## Bedienentscheidungen ohne Karte (Claude, umkehrbar)

- D-244: Wegnummer je Gruppe, nicht je Welle: Eine Welle darf beide Eingänge nutzen
  (M6a ab Welle 6).
- D-245: Wege teilen sich nie; ein Gegner bleibt auf seinem Weg.
- D-246: Steinregen, Mondmal und Bollwerk wirken an einer Stelle der Welt, nicht an einem
  Weg (siehe oben).

## Sicherheit

Neue Felder sind Daten aus dem Bündel, werden beim Laden geprüft (Wegnummer, gemeinsames
Ende, Punkte endlich) und kommen in die Prüfsumme der Konfiguration. Ein gesicherter
Spielstand mit `route` außerhalb der Wege wird verworfen wie jeder ungültige Stand.

## Testplan

- `MultiPathTests`: Gegner folgen ihrem Weg; Durchbruch nach der Länge ihres Wegs; Turm
  trifft auf beiden Wegen; Furt nur auf dem Weg, der durch sie führt; Zerfall bleibt auf
  dem Weg; Steinregen trifft auf zwei Wegen an einer Kreuzung; Bollwerk hält auf dem
  gemeinsamen Stück beide Wege; ohne `paths` ist jeder Lauf bitgleich zu vorher
  (Prüfsumme aller Missionen bis M5b unverändert).
- `ConfigValidationTests`: verschiedenes Ende, unbekannte Wegnummer, Insel zu nah an Weg 1.
- `SuspendedBattleTests`: Stand mit `route` lädt; ohne `route` auch.
- Missionstests M6a: Bauweisen, die nur den alten Eingang verteidigen, verlieren; die
  Mischungen gewinnen beim ersten Spielen; D-075 (Blitz allein verliert) hält.
- Labor: `wege|m6a` ohne Warnung, Kurve D-146 hält (Abweichung ≤ 0,15).
- App: `PathViewTests` je Weg, Vorschau nennt den Eingang, E2E: in M6a erscheinen Gegner
  an beiden Eingängen; Kontaktabzug zeigt beide Wege.

## Risiken

- **Dioramen:** Jede der drei Missionen braucht ihren Kampfplatz neu (Blender, FLUX,
  Freistellen); das ist der größte Teil der Arbeit, wie bei R2-2.
- **Gieriger Bot:** Er plant heute für einen Weg. Mit gewichteter Abdeckung sollte er
  Teilen und Bündeln finden; wenn nicht, bekommt er Bauweisen je Eingang ([HYPOTHESE]).
- **Schwierigkeit:** Ein zweiter Eingang macht M6a schwerer; die Wellen werden danach im
  Labor wieder an die Kurve gelegt (A-8).

## Entscheidungen

| Nr. | Was | Stand |
|---|---|---|
| D-243 | Woher die Welle kommt, sieht der Spieler wie (Karte S41) | entschieden: A „Zettel und Pfeil“ (Steffen, 01.12.2026) |
| D-244 | Weg je Gruppe statt je Welle | Claude, umkehrbar |
| D-245 | Wege teilen sich nie | Claude, umkehrbar |
| D-246 | Fähigkeiten wirken an einer Stelle der Welt | Claude, umkehrbar |
| D-247 | M6a lehrt Teilen: Mit zwei Eingängen liegen die Ruinenformen (Reichweite) vor den Sumpfformen; die passende Form lehren M5a, M5b und M6b (Karte S42) | entschieden: Steffen, 01.12.2026 |
| D-248 | Gepanzerte Gegner kommen in M6b auf dem langen Weg | Claude, umkehrbar |
| D-249 | Der Moorkönig kommt mit Vorboten ab Welle 7 vom zweiten Eingang (Karte S43) | entschieden: Steffen, 02.12.2026 |
| D-250 | Labor-Bot gewichtet Wege gegen den vollsten | Claude, umkehrbar |

## Nachtrag 0.60.0: Regel und Mission 6a

**Weg in M6a.** Weg 1 kommt von Süden bei x 6,5 und mündet bei (8,5 | 7,5) vor der östlichen
Kehre in den alten Weg; das Stück bis zur Torburg teilen sich beide. Welle 1 bis 3 kommen nur
von Westen, damit der Spieler erst baut wie gewohnt; ab Welle 4 schickt jede Welle eine oder
zwei Gruppen von Süden. Zahlen und Ergebnis der Prüfung:
[04, Zwei Eingänge in Mission 6a](../game-design/04-economy-and-balance.md#zwei-eingänge-in-mission-6a-a-9-0600-hypothese).

**Was das Spiel lehrt (D-247).** Mit zwei Eingängen liegen in M6a die Ruinenformen
(Reichweite) vor den Sumpfformen: Wer an der Mündung baut, deckt beide Wege. Steffen hat auf
Karte S42 entschieden, dass M6a so das Teilen und Bündeln lehrt; die passende Form lehren
M5a, M5b und M6b. `MissionSixTests` verlangt für M6a: Ruinen- und freie Formen mindestens
so gut wie Sumpf, die bessere Wahl 0,05 vor Stufe 2.

**Darstellung (D-243).** Der Zettel der Wellenvorschau hat je Art und Eingang einen Eintrag
mit einem kleinen Pfeil in Laufrichtung unten am Bild (höchstens vier Einträge bei zwei Eingängen, sonst drei wie bisher);
VoiceOver liest „20 Flitzer von Süden“. Der Eingang ist der Kartenrand, an dem der Weg
beginnt. Solange eine Welle wartet, leuchtet an jedem Eingang, an dem sie kommt, ein
goldener Pfeil auf dem Weg, kurz hinter dem Waldrand; bei „Bewegung reduzieren“ ohne Atmen.
Mit einem Weg gibt es weder Pfeil noch Eingang am Zettel. Der Pfeil ist vorerst eine Form in
den Farben der Schilder; ein gemalter Pfeil kann ihn ersetzen, ohne die Regel zu ändern.

**Diorama.** `plan.py` zeichnet jeden Weg aus der Missionsdatei: weitere Wege kommen durch
eine eigene Öffnung im Wald und münden in den Hauptweg; Wald, Dinge und Grasbüschel halten
Abstand zu allen Wegen. Herkunft des Bilds: `art/karten/ENTSTEHUNG.md`.

**Nicht geändert.** Missionen ohne `paths` laufen bitgleich zu 0.59 (alle Erstspiele mit
gleicher Prüfsumme), die Wegvorschläge in `art/karten/wegvorschlaege/` tragen die Wege mit.

## Nachtrag 0.61.0: Mission 6b mit Kreuzung

**Weg in M6b.** Weg 1 kommt von Norden bei x 7, kreuzt die obere Gasse und mündet bei
(7 | 7,5) in die untere Gasse; ab dort laufen beide gemeinsam zur Torburg. Die Wege kreuzen
sich, sie teilen sich nicht (D-245 gilt weiter). Bauinseln an der Kreuzung (`nord`,
`kreuz-sued`) decken beide Wege, die Insel `tempel-ost` entfällt (höchstens acht Inseln).

**Gepanzerte Gegner auf dem langen Weg (D-248).** Auf dem kurzen Weg kam Panzerung immer
durch, auch mit wenig Leben. Panzerbestien laufen deshalb nur den langen Weg; Flitzer,
Plünderer und Pilzbälge kommen ab Welle 2 auch von Norden. Zahlen:
[04, Kreuzung in Mission 6b](../game-design/04-economy-and-balance.md#kreuzung-in-mission-6b-a-9-0610-hypothese).

**Zettel.** Missionen mit einem Weg zeigen höchstens drei Einträge, Missionen mit mehreren
Wegen vier, wenn ihre Geometrie es trägt (`HudLayoutTests` prüft je Mission den breitesten
Zettel). M6b bleibt bei drei Einträgen je Welle.

**Diorama.** `plan.py` lässt einen weiteren Weg dort enden, wo er zum ersten Mal auf den
Hauptweg trifft, statt ein Stück auf ihm doppelt zu zeichnen; für M6a ändert sich nichts.

## Nachtrag 0.62.0: Mission 7 mit Vorboten

**Weg in M7.** Weg 1 kommt von Norden bei x 9,5, läuft bis zur Mitte der Lichtung, nach
Westen und hinunter und mündet bei (5,5 | 7,5) vor der Furt in den langen Weg. Die neue
Insel `mitte` liegt in der Schleife und sieht drei Seiten von Weg 1.

**Vorboten (D-249, Karte S43).** Der erste Plan ließ nur das Finale von Norden kommen. Dann
steht vor dem Boss keine Verteidigung: Jede Bauweise verlor, auch auf einem Weg, der bald in
den alten mündet. Steffen hat gewählt, dass ab Welle 7 einzelne Gruppen den neuen Weg
ankündigen; Zettel und Pfeil zeigen es vor jeder Welle. Zahlen:
[04, Zweiter Eingang in Mission 7](../game-design/04-economy-and-balance.md#zweiter-eingang-in-mission-7-a-9-0620-hypothese).

**Bot (D-250).** Der Labor-Bot hatte das Gewicht eines Wegs als Anteil mal Zahl der Wege
gerechnet. Bei einem Weg, der kaum Gegner trägt, verdoppelte das den Hauptweg, und kleine
Gleichstände zwischen Zellen kippten anders als in einer Mission mit einem Weg. Jetzt gilt
Anteil geteilt durch den größten Anteil: Der Hauptweg zählt wie bisher 1. M6a und M6b
bestehen unverändert.

**Diorama.** Neu gerendert und übermalt wie M6a und M6b; Herkunft in
`art/karten/ENTSTEHUNG.md`.

