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
   | 0.58.0 | 1,40 / 1,91 | 1,25 / 1,19 | 1,47 / 1,46 | 1,25 / 1,35 | 1,49 / 1,53 | 1,40 / 1,48 | 1,38 / 1,45 | 1,24 / 1,27 | 1,53 / 1,76 |
   | Ziel D-146 | 1,45 | 1,32 | 1,34 | 1,24 | 1,30 | 1,30 | 1,20 | 1,20 | 1,12 |

   Der Boss hat die meiste Luft.
2. **Der Bogen hat seine schwerste Stelle am Anfang.** Der Menschenbot verliert seine Leben
   in Welle 1 bis 5, solange er noch baut. Die Spitze (Welle 9) kostet ihn in fast jeder
   Mission nichts, in M7 verliert er am Boss im Finale.
3. **In M2, M4 und M7 trug laut Labor eine Insel jeden Sieg.**

## Was die Messung zeigte

- **Frühe Wellen leichter machen trifft die falschen.** Ein erster Entwurf (Wellen 2 bis 4
  um bis zu 40 % leichter, 7 bis 10 um bis zu 45 % schwerer) traf die Zielkurve fast überall,
  brach aber die Missionstests: In M2 wurde die Bank zur Pflicht (mit 1,30, ohne 1,05),
  in M3 lohnte Aufwerten nicht mehr, ohne Rang und Ausrüstung verloren die Mischungen ab M5a.
  Wer früh weniger verteidigen muss, gewinnt mit Gier.
- **Die Missionstests sind die Untergrenze.** Sie spielen jede Mission ohne Rang und
  Ausrüstung und verlangen, dass die guten Mischungen gewinnen. Damit ist M7 bei 1,38 am
  Ende: Bei 1,12 verliert die freie Mischung ohne Ausrüstung. Strenger geht es nur, wenn
  diese Regel fällt (Karte S40).
- **Befund 3 war ein Messfehler.** „Schwerpunkt“ hieß „mindestens 34 % des Goldes eines
  Siegs“. In M7 setzt der Menschenbot je rund 30 % auf beide Kehren; keine erreichte 34 %,
  also zählte nur der eine Sieg, in dem eine Kehre mehr trug. Gemessen als Insel mit dem
  meisten Gold je Sieg tragen in M2, M4 und M7 schon heute zwei Inseln.

## Was A-8 ändert

Nur Zahlen in den Missionsdateien und Prüfungen im Labor, keine neue Regel in der App.

### 1. Späte Wellen schwerer (D-241)

`hpScale` der Wellen 7 bis 10, je Mission in einem Raster gemessen (96 Läufe, Labor und
Missionstests zusammen), das schwerste, bei dem alle Missionstests halten:

| | M2 | M3 | M4 | M5a | M5b | M6a | M6b | M7 |
|---|---|---|---|---|---|---|---|---|
| Wellen 7–10 | ×1,10 | ×1,05 | ×1,15 | ×1,30 | ×1,35 | ×1,04 | gleich | ×1,25 |
| Wellen 2–4 | gleich | gleich | gleich | gleich | ×0,90 | gleich | gleich | gleich |

M6b bleibt: Ihre späten Wellen wirken erst ab ×1,6, und dort fällt der Menschenbot von
75 % auf 17 %. M5b wird früh etwas leichter, damit die Spitze dort Leben kostet.

### 2. Kurve im Labor (D-240, Karte S40)

Neue Prüfung `kurve|<Mission>`: Reserve der besten Bauweise, gemittelt über die Völker,
gegen `targets.difficultyCurve` in `labor.json`. Weicht sie mehr als `curveTolerance`
(0,15) ab, ist die CI rot. Drei Missionen stehen als bekannte Befunde mit Grund in
`labor.json`: M1 (die bekannte Elfen-Dominanz), M6a und M7 (die Missionstests, siehe oben).
Wie streng Region 1 werden soll, entscheidet Steffen auf Karte S40.

### 3. Spitze und Schwerpunkt richtig messen (D-242)

- **Höhepunkt:** Die Spitze oder, mit dem Boss, das Finale danach. Gewarnt wird, wenn eine
  Welle vor der Spitze so viele Leben kostet wie der Höhepunkt.
- **Schwerpunkt:** die Insel mit dem meisten Gold je Sieg. Ziel bleibt: zwei verschiedene.
  `targets.focusShare` entfällt. Kein Zuschnitt der Inseln, kein neues Bild.

### 4. Missionstests nach D-146

Ab M4 muss die naive Mischung ohne die Neuheit der Mission nicht mehr gewinnen: in M4
„Mix ohne Aufwertung“, in M5a und M5b „Mix mit Aufwertung“ (Neuheit: Spezialisierung).
Alle anderen Regeln bleiben: Monokulturen verlieren, Aufwerten lohnt in M3, Panzer belohnt
Aufwerten in M4, die Bank bleibt in M2 eine Wahl, Völker heben höchstens 0,1.

## Ergebnis (Stufe `pr`)

| | M2 | M3 | M4 | M5a | M5b | M6a | M6b | M7 |
|---|---|---|---|---|---|---|---|---|
| Reserve Mittel 0.58.0 | 1,22 | 1,47 | 1,30 | 1,51 | 1,44 | 1,42 | 1,26 | 1,65 |
| Reserve Mittel 0.59.0 | 1,19 | 1,44 | 1,23 | 1,29 | 1,34 | 1,39 | 1,26 | 1,38 |
| Menschenbot 0.58.0 | 75 % | 92 % | 92 % | 75 % | 83 % | 75 % | 50 % | 42 % |
| Menschenbot 0.59.0 | 75 % | 92 % | 75 % | 75 % | 67 % | 75 % | 50 % | 42 % |

Spürbar schwerer werden M4, M5a, M5b und der Boss. Der Menschenbot verliert weiter früh;
die späten Wellen fordern vor allem den, der den Anfang übersteht.

## Nachtrag 0.59.1: M6a und M7 an der Kurve (Karte S40)

Steffen hat am 01.12.2026 „Zielkurve wie D-146“ gewählt. Wieder im Raster gemessen, diesmal
gegen die Kurve und den Menschenbot statt gegen die alten Missionstests:

| | Faktor Wellen 7–10 (auf 0.59.0) | Reserve | Menschenbot | Was kippt, wenn es strenger wird |
|---|---|---|---|---|
| M6a | ×1,10 | 1,39 → 1,29 | 50 % | ab ×1,15 liegt beim ersten Spielen die Ruinen-Form vor der Sumpf-Form, die Wahl der Mission kehrt sich um |
| M7 | ×1,15 | 1,38 → 1,25 | 42 % | ab ×1,2 fällt der Menschenbot auf 25 %, ab ×1,25 auf 17 % |

Beide liegen innerhalb der Abweichung 0,15; `kurve|m6a` und `kurve|m7` sind keine bekannten
Befunde mehr. Gelockert sind genau die Regeln, die Karte S40 benannt hat:

- **M7:** Sieg, Niederlage und Boss gelten für das erste Spielen, mit jedem Volk. Ohne Rang
  und Ausrüstung darf jede Bauweise verlieren. Die freie Mischung reicht am Boss nicht mehr
  (0,96); gewinnen müssen die Ruinen-Mischung und Fäulnis mit Falkenhorsten. Alle
  Monokulturen und die reinen Gruppen- oder Einzelziel-Bauweisen verlieren weiter.
- **M6a:** Die passende Spezialisierung liegt mindestens 0,02 statt 0,05 vor Stufe 2.
- **Alle Missionen:** Die beste Mischung beim ersten Spielen braucht die Kurve minus 0,1,
  höchstens 1,1 (M7: 1,02).

Damit ist M7 die schwerste Mission nach der Reserve neben M2 (1,19, dort trägt die Bank).
Ob die Kurve sich so anfühlt, bleibt [HYPOTHESE] bis zu Steffens Spiel.

## Tests

- `LabTests`: Kurve rot außerhalb, still innerhalb; Schwerpunkt als reichste Insel; das
  Finale zählt als Höhepunkt. Alle drei einmal rot gesehen.
- Missionstests aller neun Missionen grün, mit der Lockerung aus Abschnitt 4.
- Labor in der CI: keine neue Verletzung.

## Entscheidungen

| Nr. | Was | Stand |
|---|---|---|
| D-240 | Wie fordernd Region 1 wird (Karte S40) | Steffen 01.12.2026: Zielkurve wie D-146, umgesetzt in 0.59.1 |
| D-241 | Späte Wellen schwerer, gemessen gegen Labor und Missionstests; naive Mischung darf ab M4 verlieren | Claude, umkehrbar |
| D-242 | Höhepunkt schließt das Finale ein, Schwerpunkt ist die reichste Insel; kein neuer Zuschnitt | Claude, umkehrbar |

## Risiken und Offenes

- Die Reserve misst den gierigen Bot, nicht Steffen. Ob es sich fordernd anfühlt, zeigt
  sein Spiel; die Kurve bleibt [HYPOTHESE]. Steffen am 01.12.2026 nach Karte S40 und
  Spieltest auf Bau 78/79 (vor A-8): „soweit gut“. Das Urteil über die schwereren Wellen
  steht mit Bau 80 (0.59.0) und dem Bau von 0.59.1 aus.
- Der Menschenbot verliert seine Leben in den ersten Wellen. Ob das an den Wellen liegt oder
  an seiner Bauweise (er reagiert langsam und streut die Plätze), ist offen.
- Der Zufallsbot gewinnt in M4 bis M7 keinen Lauf (neu in M5a); die Prüfung „jeder Turm
  wird genutzt“ ist dort nicht messbar (Warnung).
