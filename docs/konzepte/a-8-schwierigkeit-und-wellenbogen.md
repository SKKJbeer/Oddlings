# A-8: Schwierigkeit und Wellenbogen (0.59.0)

Stand 01.12.2026 · Paket A-8 des [AAA-Schnitts](aaa-review.md) · Ziel aus D-146
([Gesamtbild](gamedesign-gesamtbild.md#3-schwierigkeit)) · Kennzahlen aus A-6 (D-234).

## Warum

Steffen schafft alle Missionen (01.12.2026: „es darf spürbar fordernder werden“). Das Labor
bestätigt es mit drei Befunden (Stufe `pr`, 0.58.0):

1. **Die Kurve steigt nicht.** Reserve der besten Bauweise (größter Faktor auf das Leben
   aller Gegner, bei dem sie noch gewinnt), Zwerge / Elfen:

   | | M1 | M2 | M3 | M4 | M5a | M5b | M6a | M6b | M7 |
   |---|---|---|---|---|---|---|---|---|---|
   | heute | 1,40 / 1,91 | 1,25 / 1,19 | 1,47 / 1,46 | 1,25 / 1,35 | 1,49 / 1,53 | 1,40 / 1,48 | 1,38 / 1,45 | 1,24 / 1,27 | 1,53 / 1,76 |
   | Ziel D-146 | 1,45 | 1,32 | 1,34 | 1,24 | 1,30 | 1,30 | 1,20 | 1,20 | 1,12 |

   Der Boss hat die meiste Luft, M6b die wenigste.
2. **Der Bogen hat seine schwerste Stelle am Anfang.** In allen neun Missionen kostet die
   Spitze (Welle 9) den Menschenbot 0 Leben; verloren werden Leben in Welle 1 bis 4, solange
   er noch baut. Die späten Wellen wachsen langsamer als das Gold, das er bis dahin hat.
3. **In M2, M4 und M7 trägt eine Insel jeden Sieg** (`kehre-ost`, `torhang`, `kehre-west`).

## Was A-8 ändert

Nur Zahlen in den Missionsdateien und Prüfungen im Labor. Keine neue Regel, kein neuer Code
in der App.

### 1. Spätes Gewicht statt frühem Druck

Je Mission werden die Wellen 7 bis 10 schwerer (`hpScale` und Anzahl), die Wellen 1 bis 3
nicht. So kostet die Spitze Leben und nicht der Aufbau. Die Neuheit einer Mission steht in
der Spitze, damit man sie dort braucht (D-146: Schwierigkeit aus dem Zwang, die Neuheit zu
benutzen, nicht aus mehr Leben in jeder Welle).

### 2. Kurve nach D-146

Die späten Wellen werden so lange gestimmt, bis die beste Bauweise je Mission die Zielkurve
trifft. Wie streng, entscheidet Steffen (Karte S40, unten).

### 3. Zweite Insel in M2, M4, M7

Die tragende Insel wird um eine Reihe kleiner oder eine zweite Insel rückt näher an den Weg,
bis zwei Inseln Siege tragen. Jeder Ort geht zuerst durchs Labor, wie in A-7 (D-237).

## Wer was darf

Zahlen stehen nur in den Missionsdateien. Die Simulation ändert sich nicht. Das Labor
bekommt die Prüfung `difficultyCurve`: Reserve der besten Bauweise je Mission und Volk
gegen die Zielkurve in `labor.json`, Abweichung höchstens 0,08; die naive Mischung ohne die
Neuheit verliert ab M4. Die Warnungen „Spitze“ und „Schwerpunkt-Inseln“ werden zu Zielen,
die die CI hält, sobald sie überall erfüllt sind.

## Tests

- `LabTests`: `difficultyCurve` meldet eine Mission außerhalb der Kurve und schweigt in ihr
  (einmal rot gesehen).
- Missionstests aller neun Missionen halten: Monokultur verliert, Spezialisierung lohnt,
  Völker heben höchstens 0,1, Blitz allein verliert (D-075).
- Labor in der CI: keine Verletzung, Spitze kostet in jeder Mission die meisten Leben,
  zwei Schwerpunkt-Inseln überall.
- Kontaktabzug unverändert bis auf M2, M4, M7, falls eine Insel wandert (dann Bild neu wie
  A-7).

## Entscheidungen

| Nr. | Was | Stand |
|---|---|---|
| D-240 | Wie fordernd Region 1 wird (Karte S40) | wartet auf Steffen |
| D-241 | Spätes Gewicht: Wellen 7 bis 10 schwerer, 1 bis 3 bleiben | Claude, umkehrbar |
| D-242 | Zweite Schwerpunkt-Insel in M2, M4, M7 über Zuschnitt, gemessen im Labor | Claude, umkehrbar |

## Risiken

- Die Reserve misst den gierigen Bot, nicht Steffen. Ob „fordernd“ sich richtig anfühlt,
  zeigt der Spieltest; die Kurve bleibt [HYPOTHESE].
- Härtere Spitzen können „Nur Blitz, spezialisiert“ wieder nach vorn bringen (wie in A-7).
  Die Missionstests halten das fest.
- Wer früher knapp gewann, verliert jetzt. Sterne bleiben, ein Sieg ist ein Sieg.
