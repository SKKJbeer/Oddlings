# T-5 Schwer und taktisch, und das Labor misst es (0.84.1, 0.84.2)

Teil des Rebalancings [Taktik statt Masse](t-taktik-statt-masse.md). Nach Bau 108 schrieb
Steffen, Mission 2 fühle sich zu leicht an (Karte „Anfang und Ganzes schwerer“, 09.12.2026).
Danach, wörtlich: „soll ruhig schwierig sein und taktisch anspruchsvoll, dass man wirklich
überlegen muss, was man baut, und nicht nur Masse. Entwickle dafür auch unser Messkonzept
weiter für die Spielanlage, die immer läuft.“

Die „Spielanlage“ ist das Balance-Labor `oddlings-balance` (P2-6b, D-073), das in jeder CI
läuft. T-5 macht aus ihm eine Prüfung auf **Taktik**: Es soll rot werden oder warnen, wenn
Masse, Monokultur oder planloses Bauen gewinnt, und wenn ein erfahrener Spieler durch die
Missionen spaziert.

## Befund vor T-5 (Labor, Stufe pr, 09.12.2026, Stand main 0.82.2)

| Mission | Menschenbot | Zufallsbot | Ziel Mensch |
|---|---|---|---|
| M1 | 75 % | 100 % | 90 % |
| M2 | 83 % | 42 % | 75 % |
| M3 | 83 % | 17 % | 60 % |
| M4 | 17 % | 0 % | 50 % |
| M5a | 67 % | 0 % | 50 % |
| M5b | 42 % | 0 % | 50 % |
| M6a | 67 % | 0 % | 45 % |
| M6b | 67 % | 0 % | 45 % |
| M7 | 0 % | 0 % | 40 % |

Drei Lücken erklären, warum Steffen das Spiel leichter erlebt, als das Labor es misst:

1. **Das Labor spielt ein anderes Spiel als die App.** Seit der Heldenliste (`HeroRoster`,
   Commit 1db6100) baut die App ihre Kampfkonfiguration aus Volksbonus und der Fähigkeit des
   gewählten **Helden mit seiner Meisterschaft** (`AppFlow.battleMission`). Talente und
   Ausrüstung wirken dort nicht mehr. Das Labor rechnet weiter mit Volksfähigkeit, Talenten und
   Ausrüstung auf Stufe I und kennt keine Helden. Meisterschaft hebt Dauer, Reichweite oder
   Abklingzeit der Fähigkeit bis ×1,4, und Punkte gibt es für jeden Sieg, also auch fürs
   Wiederholen. Diesen Spieler hat das Labor nie gesehen.
2. **Die Ziele sind nur Untergrenzen.** `humanWinRate` warnt, wenn der Menschenbot zu oft
   verliert, nie, wenn er zu leicht gewinnt. M2 und M3 liegen 8 und 23 Punkte über dem Ziel,
   ohne dass etwas meldet.
3. **Planloses Bauen wird nicht bewertet.** Der Zufallsbot gewinnt M2 in 42 % der Läufe. Das
   Labor nutzt ihn nur, um ungenutzte Türme zu finden. Ob ein durchdachter Mix deutlich besser
   ist als „von allem etwas“, misst niemand. Monokultur prüft das Labor nur für Blitz und Sporen,
   die Wache fehlt.

## Ziel

Wer überlegt baut (Konter zur Welle, Türme dort, wo sie wirken), gewinnt. Wer Masse baut, von
allem etwas oder nur einen Turm, verliert ab Mission 2. Das gilt auch für einen Spieler mit
starkem Helden und voller Meisterschaft. Und das Labor sagt es in jeder CI, bevor jemand spielt.

## Neue Messung

### Spielerprofile (D-456)

Das Labor spielt **dieselbe Konfiguration wie die App**. Die Zusammenstellung wandert aus
`AppFlow.battleMission` in den Kern (`BattleSetup`: Mission, Stufe, Volk, Held, Meisterschaft →
fertige `BalanceConfig`), App und Labor rufen dieselbe Funktion. Ein Test hält fest, dass
beide gleich rechnen.

| Profil | Held | Meisterschaft | Wofür |
|---|---|---|---|
| **Erstspieler** | Startheld des Volks (Brokk, Lyra) | Stufe I | Untergrenze: ein neuer Spieler kann gewinnen |
| **Erfahren** (neu) | reihum jeder bis dahin freigeschaltete Held des Volks (je Startwert einer) | alle Fertigkeiten auf V | Obergrenze: auch so bleibt es eine Herausforderung |

Die bisherigen Bots (gierig, Mensch, Zufall, Monokultur) laufen im Profil Erstspieler. Der
Menschenbot läuft zusätzlich im Profil Erfahren.

### Neue Bots (D-457)

- **Masse** (`masse`): baut reihum jeden verfügbaren Kampfturm, billigster zuerst, ohne Blick
  auf die Gegner, und wertet nie auf. Das ist der Spieler, der „von allem etwas“ hinstellt.
- **Monokultur auch mit der Wache.** Seit T-2 soll reiner Wachturm verlieren (D-449); jetzt
  prüft es das Labor in jeder Mission, nicht nur ein Kerntest.

### Neue Kennzahlen

| Kennung | Was | Ziel (Vorschlag) | Stufe | D |
|---|---|---|---|---|
| `masse` (Bot) | Masse-Bot gewinnt beim ersten Spielen | verliert ab M2 | rot | D-457 |
| `monokultur` | jetzt auch Wache | verliert | rot (wie bisher) | D-457 |
| `denken` | **Denkprämie**: Reserve der besten Bauweise minus Reserve des Masse-Bots | ≥ 0,25 ab M2 | Warnung, nach Spieltest rot | D-458 |
| `zufall-sieg` | Siegquote des Zufallsbots | M1 frei, M2 ≤ 35 %, ab M3 ≤ 20 % | Warnung | D-459 |
| `mensch` | Siegquote Menschenbot als **Band** statt Untergrenze | Ziel bis Ziel + 0,15 (zu leicht warnt jetzt auch) | Warnung | D-460 |
| `erfahren` | Siegquote des erfahrenen Menschenbots | ≤ Ziel + 0,2, höchstens 85 % | Warnung | D-460 |
| `frueh` | **Frühreserve**: größter Lebensfaktor, bei dem die Wellen 1 bis 3 mit der besten Bauweise ohne Durchbruch bleiben | höchstens 1,5 ab M2 | Warnung | D-461 |

Die Frühreserve ist die Antwort auf „Welle 2 in Level 2 war zu einfach“: Bisher misst die
Reserve nur, ob die ganze Mission hält. Die frühen Wellen konnten beliebig leicht sein, solange
die Spitze schwer war. Jetzt hat auch der Anfang eine Obergrenze.

**Warum erst Warnung:** Die neuen Grenzen sind Hypothesen, bis Steffen sie gespielt hat (wie
D-450). Rot von Anfang an sind nur die Prüfungen, die ein Grundsatz schon verlangt: Monokultur
und Masse verlieren (D-071). Nach dem nächsten Spieltest werden `denken`, `zufall-sieg` und
`frueh` rot (D-462).

### Was bleibt

- Die Kerntests bleiben die **Untergrenze**: Jede gute Mischung gewinnt ohne Rang (Lehre aus
  A-8). Schwerer wird es über Gegner, Trupps und Wellen, nicht über Turmwerte (Steffen, Karte
  S53, D-454).
- `difficultyCurve` bleibt das Ziel der Reserve für die ganze Mission.

## Paketschnitt (D-463)

| Version | Inhalt |
|---|---|
| **0.84.1** | `BattleSetup` im Kern, App nutzt es; Labor mit Profilen, Masse-Bot, Wache-Monokultur und allen neuen Kennzahlen; Bericht mit neuer Tabelle „Taktik“; erste Verschärfung M2 (mehr Gegner in den Wellen 1 bis 3, alle Gegner ×1,08 Leben) und M3 (frühe Wellen zäher) |
| **0.84.2** | Region 1 nach den neuen Messwerten: Frühreserve und Erfahrener-Decke in M1 bis M7, M4 und M7 auf das Menschenziel zurück, ohne die Kerntests zu brechen |

T-4 Region 2 (0.84.0) bekommt dieselben Kennzahlen, sobald es gebaut wird.

## Architektur

- **Kern:** `BattleSetup` (neu, rein, nur Foundation) bündelt Volk, Held, Meisterschaft und
  Stufe. `AppFlow.battleMission` ruft es auf, das Labor auch. `HeroTable` liefert
  `heroes(for: race, unlockedBy: stars)`.
- **Labor:** `FirstPlay` bekommt ein Profil (`.first`, `.veteran`). Neue Bots `masse` und
  Monokultur für alle `TowerKind.combat`. `Play.reserve` bekommt eine Variante mit Wellengrenze
  (`untilWave:`), die als Durchbruch nur Wellen bis zur Grenze zählt.
- **Zahlen:** alle neuen Ziele in `labor.json` unter `targets.tactics` (Architekturregel 7).
- **Laufzeit:** Masse-Bot und Frühreserve kosten je Mission und Volk etwa so viel wie zwei
  gierige Bauweisen, der erfahrene Menschenbot so viel wie der heutige. Die Stufe pr wird damit
  etwa ein Drittel länger; gemessen wird es im PR.

## Sicherheit

Keine neuen Eingaben von außen. `BattleSetup` nimmt nur geprüfte Konfiguration und den schon
beim Laden geprüften Spielstand. Kein Netz.

## Testplan

- `BattleSetupTests`: App-Weg und Labor-Weg ergeben dieselbe Konfiguration; Meisterschaft V
  hebt die Fähigkeit; ohne Held gilt die Volksfähigkeit.
- `LabTests`: Masse-Bot verliert M2; Wache-Monokultur steht im Bericht; `denken` rechnet
  bester Mix minus Masse; `mensch` warnt bei zu hoher Quote; `frueh` zählt nur Wellen 1 bis 3.
  Jeder neue Test einmal rot gesehen (Grenze im Test gekippt).
- Kerntests komplett, Labor Stufe pr für Region 1 ohne Rot.
- App: `battleMission` über `BattleSetup` (bestehende AppTests zur Heldenfähigkeit laufen weiter).

## Entschieden

- **S55** „Anfang und Ganzes schwerer“: Mission 2 und 3 in 0.84.1, Rest in 0.84.2.
- **S56** „Etwa jedes zweite Mal“ (Steffen, 09.12.2026): Menschenbot M2 60 %, M3 55 %, M4 bis
  M6 45 %, M7 35 %, N1 50 %; mit vollem Helden höchstens 85 % (D-460).

## Ergebnis 0.84.1 (Stufe pr, alle Regionen)

Kein Rot, sechs bekannte Befunde: Der Masse-Bot gewinnt M2, M3 und N1 für beide Völker. Die
Denkprämie ist dort negativ oder klein (M2: Masse 1,64 gegen „Mix ohne Bank“ 1,20); ab M4 liegt
überlegtes Bauen 0,5 bis 1,4 Reserve vorn, Masse verliert. Die Frühreserve liegt mit dem besten
Mix zwischen 0 und 1,6 (M4 knapp darüber, N2 2,2). Hauptauftrag für 0.84.2: In M2, M3 und N1
muss „von allem etwas“ verlieren, ohne dass die Kerntests (jede gute Mischung gewinnt ohne Rang)
brechen. Ansatz: Wellen mit einem klaren Schwerpunkt je Gegnerart, sodass ein Drittel der Türme
in jeder Welle nichts tut, statt eines gleichmäßigen Mixes.

Hinweis: Die Kerntests rechnen noch mit Talenten und Ausrüstung (`FirstPlay.greedyConfig`);
sie ziehen in 0.84.2 auf `BattleSetup` um.
