# A-7: Gelände in Region 1 (0.58.0)

Stand 30.11.2026 · Paket A-7 des [AAA-Schnitts](aaa-review.md) · Regeln aus
[A-6](a-6-gelaende-und-wellenbogen.md) · Steffen hat am 30.11.2026 „Anhöhe und Furt“ gewählt
(Karte S39, D-230).

## Was A-7 noch zu tun hatte

Die Dioramen von M2 bis M7 hat Review 2 schon gebaut (R2-2, 0.51.0 bis 0.54.0). Offen war
nur das Gelände: A-6 hat die Regeln für Anhöhe und Furt gebracht, aber keine Mission hat
sie bekommen. Grund war D-235: Eine Regel, die man auf der Karte nicht sieht, gibt es nicht.
A-7 setzt Anhöhe und Furt deshalb **mit ihrem Bild** in die Missionen:

| Mission | Gelände | Ort | Frage an den Spieler |
|---|---|---|---|
| M4 Ruinenrand | Anhöhe | altes Turmfundament oben im Ruinenhof (8,2), 2 Felder | Lohnt der teure Platz in der Mitte, oder die Kehre? |
| M5a Sumpfpfad | Furt | Abstieg zwischen Kehre und Steg (x 6, y 3 bis 5) | Sporen vor der Furt, Blitz an der Furt |
| M7 Moorkönig | Anhöhe und Furt | Anhöhe am Ufer (7,6), Furt darunter (y 7, x 6 bis 9) | beides an einer Stelle, die der König passiert |

## Wie die Orte gewählt wurden (D-237)

Jeder Ort ist zuerst durch das Labor gegangen (Stufe `pr`, je Mission 42 bis 58 Läufe).
Danach kamen die Missionstests, die Beziehungen festhalten. Gewählt wurde der Ort, der eine
Insel ins Spiel bringt, ohne eine Regel zu brechen:

- **M4:** Gerechnet wurden vier Orte. Die Anhöhe oben im Ruinenhof macht aus „8 von 9
  Inseln“ „alle Inseln in Siegen bebaut“. Der Menschenbot bleibt bei 92 %. Die Ecke der
  westlichen Kehre senkt ihn auf 75 %; dort würde sie die stärkste Stelle noch stärker
  machen. Weil sich zwei Inseln nicht berühren dürfen (Grafik 11), bleibt zwischen Anhöhe
  und Ruinenhof eine Reihe frei. Damit es höchstens acht Inseln bleiben, entfällt
  `torweg`, die einzige Insel, die nie bebaut wurde.
- **M5a:** Jede Furt mit Tempo × 0,85 ließ „Nur Blitz, spezialisiert“ gewinnen. Das bricht
  D-075 (Blitz allein verliert). Mit **Tempo × 0,9** (D-239) und der Furt am Abstieg halten
  alle Tests. Unten am Steg hält es nicht: Dort trägt die Gewitterkrone ihre Bauweise nicht
  mehr.
- **M7:** Die alte Insel `anhoehe` in der Mitte der Lichtung lag so weit vom Weg, dass
  sie nie bebaut wurde und auch mit Reichweite × 1,2 nichts erreicht. Die Anhöhe rückt
  deshalb ans Ufer über der langen Geraden. Die Lichtung `lichtung-sued` würde sie berühren
  und entfällt. Der Menschenbot bleibt bei 42 % (Ziel 40 %).

Die Werte der Furt stehen je Mission in `terrain`. M5a und M7 nehmen beide 0,9 und 1,3.

## Das Bild (D-238)

- **Anhöhe:** derselbe Grashügel wie jede Insel, aber 2,5-mal so hoch, mit einer
  Stirnseite aus gesetztem Stein und einer geschlossenen Mauer aus größeren Steinen. So
  liest man ein altes Fundament und keinen Hügel wie die anderen. `diorama.py` rückt sie
  um ihre eigene Höhe nach vorn, damit ihre Oberseite genau die Zellen deckt (wie A-4).
- **Furt:** flaches, helles Wasser über dem Weg, so weit die Furt reicht. Darin liegen
  Trittsteine in der Spur, außen eine dunkle Uferkante. Es ist heller als die Tümpel des
  Sumpfs, damit man die Furt nicht mit Deko verwechselt (`plan.py`, Maske
  `maske-furt.png`).
- Danach geht es den Weg jedes Kampfplatzes: rendern, FLUX mit Stärke 0,3, hochrechnen,
  Atlas. Herkunft steht in `art/karten/ENTSTEHUNG.md`.

## Wer was darf

Die Simulation kennt Anhöhe und Furt nur über die Missionsdatei (A-6). Werkzeuge lesen
dieselbe Datei. Die App zeigt das Gelände nur im gemalten Bild und auf der Tafel
(„Reichweite · Anhöhe“, D-236). Es gibt keinen neuen Code in der App.

## Tests

- `RegionTerrainTests`:
  - Jede Anhöhe in M4 und M7 sieht mit ihrem Faktor mehr als eine Zelle Weg mehr als ohne.
  - In jeder Furt von M5a und M7 läuft ein Gegner langsamer als davor.
  - Die anderen sechs Missionen haben kein Gelände.
  - Rot gesehen mit Faktor 1,0.
- Die Missionstests von M4, M5a und M7 (Monokultur verliert, Spezialisierung lohnt, Völker
  heben höchstens 0,1) halten mit dem Gelände. `RegionZoneTests` gilt weiter: 5 bis 8
  Inseln, keine zwei berühren sich.
- Labor in der CI: keine neue Verletzung.
- Kontaktabzug in der CI zeigt die neuen Bilder.

## Entscheidungen

| Nr. | Was | Stand |
|---|---|---|
| D-237 | Orte: Anhöhe M4 Ruinenhof oben, M7 am Ufer; Furt M5a am Abstieg, M7 unter der Anhöhe; `torweg` (M4) und `lichtung-sued` (M7) entfallen | Claude, gemessen; umkehrbar |
| D-238 | Bild: Anhöhe 2,5-mal so hoch mit Steinstirn, Furt als helles Wasser mit Trittsteinen | Claude, Darstellung |
| D-239 | Furt bremst auf 0,9 statt 0,85, weil sonst Blitz allein in M5a gewinnt | Claude, Zahl in der Datei |

## Risiken

- FLUX kann das Wasser übermalen oder die Steinstirn weichzeichnen. Deshalb Stärke 0,3 wie
  in R2-2, und das Ergebnis wird im Kontaktabzug geprüft.
- Die Anhöhe in M7 macht den Boss leichter, wenn man sie früh baut. Das Labor sagt nein
  (42 % wie vorher). Ob es sich so anfühlt, zeigt der Spieltest.
