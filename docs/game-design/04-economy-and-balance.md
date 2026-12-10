# 04 – Wirtschaft und Balance

Status aller Zahlen: **[VORSCHLAG]**, grob durchgerechnet, **nicht spielgetestet**.

**Eine Quelle:** Alle Werte stehen in
[`mvp-mission-01.json`](../../Packages/OddlingsCore/Sources/OddlingsCore/Resources/Balance/mvp-mission-01.json).
Diese Tabelle hier ist eine Lesehilfe; weicht sie ab, gilt die Datei.

## Einheiten

- **Strecke:** Felder (eine Zelle des Bauraster). Karte 16 × 9 Felder.
- **Zeit:** Sekunden. Simulation mit 30 Schritten je Sekunde.
- **Geschwindigkeit:** Felder pro Sekunde.

## Mission 1 – Werte

### Mission

| Wert | Vorschlag | Begründung |
|---|---|---|
| Festungsleben | 20 | Übliche Größenordnung; jeder Durchbruch ist spürbar (5 %), ein einzelner Fehler beendet die Mission nicht |
| Startgold | 150 | Reicht für drei Wachtürme **oder** Wachturm + Blitz **oder** Wachturm + Sporen + Rest. Die erste Entscheidung fällt sofort |
| Aufbauzeit vor Welle 1 | 20 s | Zeit zum Lesen der Karte |
| Takt zwischen Wellen | 15 s nach dem letzten Erscheinen | siehe [01](01-core-gameplay.md#wellentakt-vorschlag) |
| Wellen | 10 | Ergibt in der Rechnung ~5 Minuten, unteres Ende der Hypothese; passt zu einer ersten Mission |
| Erstattung beim Verkauf | 70 % | Experimentieren erlaubt, Hin- und Herbauen kostet aber |
| Weg | 32 Felder, sechs Kurven | Kurven sind die guten Bauplätze; das lehrt Platzierung |

### Türme

| Turm | Kosten | Reichweite | Schaden | Takt | Besonderes | Schaden/s je Ziel | je 100 Gold |
|---|---|---|---|---|---|---|---|
| Wachturm | 50 | 2,5 | 12 | 0,8 s | Einzelziel | 15 | **30** |
| Blitzturm | 80 | 2,2 | 18 | 1,2 s | 4 Sprünge, Radius 1,3, je Sprung ×0,8 | 15 (ein Ziel) / bis 50 (fünf Ziele) | 19 / **63** |
| Sporenturm | 50 | 2,2 | 1 (Puls an alle) | 1,0 s | Tempo ×0,5 für 1,5 s, stapelt nicht | 1 | 2 (+ Wirkung über andere) |

Lesart: Gegen Einzelziele ist der Wachturm am günstigsten. Ab etwa drei Gegnern
in Sprungweite überholt ihn der Blitz deutlich. Der Sporenturm lohnt sich nur
über die Türme, die er unterstützt: Halbe Geschwindigkeit heißt doppelte
Verweildauer in allen Reichweiten, die er überdeckt, und halber Abstand
zwischen den Gegnern.

### Gegner

| Gegner | Leben | Tempo | Gold | Festungsschaden | Zeit für 32 Felder |
|---|---|---|---|---|---|
| Plünderer | 70 | 1,0 | 5 | 1 | 32 s |
| Flitzer | 52 | 2,2 | 4 | 1 | 15 s |
| Panzerbestie | 370 | 0,6 | 20 | 3 | 53 s |

Spätere Wellen multiplizieren das Leben (`hpScale` 1,0 bis 1,6); die Belohnung
bleibt gleich. So wächst der Druck, ohne dass die Wirtschaft mitskaliert.

### Wellen

| Welle | Inhalt | Leben gesamt | Gold | Gold kumuliert | Lehrt |
|---|---|---|---|---|---|
| 1 | 8 Plünderer | 560 | 40 | 190 | Grundlagen |
| 2 | 12 Plünderer | 840 | 60 | 250 | Ausbauen |
| 3 | 10 Flitzer | 520 | 40 | 290 | Abdeckung, Tempo |
| 4 | 14 Plünderer + 6 Flitzer | 1 421 | 94 | 384 | Mischung |
| 5 | 20 Plünderer, dicht | 1 610 | 100 | 484 | **Blitz** |
| 6 | 16 Flitzer, dicht | 998 | 64 | 548 | **Sporen** |
| 7 | 2 Panzerbestien + 16 Plünderer | 2 418 | 120 | 668 | Zähe Ziele |
| 8 | 25 Plünderer + 12 Flitzer | 3 324 | 173 | 841 | Druck |
| 9 | 4 Panzerbestien + 20 Flitzer | 3 780 | 160 | 1 001 | Tempo gegen Zähigkeit |
| 10 | 30 Plünderer + 20 Flitzer + 3 Panzerbestien | 6 800 | 290 | 1 291 | Finale |

Gold gesamt in der Mission: 1 291. Das reicht für rund 20 Türme.

### Sieg und Niederlage

- **Sieg:** Alle zehn Wellen sind erschienen, kein Gegner lebt, Festung > 0.
- **Niederlage:** Festungsleben ≤ 0, sofort.
- **[VORSCHLAG]** Bewertung mit Sternen nach verbleibendem Leben (z. B. 20 / ≥ 15 /
  ≥ 1) erst ab Phase 3, wenn es eine Kampagne gibt, in der sie etwas bedeuten.

## Wie die Werte geprüft wurden

Die Balancetests im Simulationspaket
([`BalanceTests`](../../Packages/OddlingsCore/Tests/OddlingsCoreTests/BalanceTests.swift),
Bot in [`LabBot`](../../Packages/OddlingsCore/Sources/OddlingsLab/LabBot.swift))
spielen Mission 1 mit der echten Simulation und lassen sieben
Bauweisen gegeneinander antreten. Ein einfacher Bot baut, sobald das Gold reicht,
den nächsten Turm seiner Liste auf den Platz mit der größten Wegabdeckung;
Sporen setzt er dorthin, wo die meisten anderen Türme schießen, Blitze in die
Nähe der Sporen.

Gemessen wird die **Reserve**: der größte Faktor auf das Leben aller Gegner, bei
dem die Bauweise noch gewinnt. 1,35 heißt: Die Gegner dürften 35 % mehr Leben
haben, und es reichte noch.

```
swift test -c release -Xswiftc -enable-testing --package-path Packages/OddlingsCore --filter BalanceTests
```

Die Tests prüfen Beziehungen (Blitz + Sporen mehr als 0,3 vor Blitz allein,
Mischung mehr als 0,1 vor nur Wachtürmen, nur Wachtürme über 1,0), keine genauen
Zahlen. Die Bauweisen stehen unter `simStrategies` in der Missionsdatei.

### Ergebnis der Prüfung

Bis WP-10 rechnete ein Python-Skript (Phase 0) mit eigener, vereinfachter
Nachbildung der Regeln. Seit WP-10 rechnet die echte Simulation (25.10.2026):

| Bauweise | Ergebnis (Swift) | Reserve Swift | Reserve Phase 0 |
|---|---|---|---|
| Blitz + Sporen, keine Wachtürme | Sieg | **1,36** | 1,42 |
| Mischung aus allen dreien | Sieg | 1,35 | 1,35 |
| Wachturm + Blitz | Sieg | 1,20 | 1,20 |
| Wachturm + Sporen | Sieg | 1,19 | 1,14 |
| Nur Wachtürme | Sieg | 1,18 | 1,10 |
| Nur Blitztürme | Niederlage in Welle 6 | 0,86 | 0,86 |
| Nur Sporentürme | Niederlage in Welle 3 | 0,51 | 0 |

Die Rangfolge ist dieselbe (Abnahme WP-10). **Befund:** Die Abstände sind
kleiner geworden. Nur Wachtürme steigt von 1,10 auf 1,18, weil die Simulation
keine Schüsse an schon tödlich Getroffene verschwendet ([02](02-combat-and-towers.md));
das Skript tat das, und Einzelzieltürme litten am meisten darunter. Wachturm +
Sporen liegt nur noch 0,01 vor reinen Wachtürmen, Blitz + Sporen nur noch 0,01
vor der Mischung. Die Kernsynergie (Blitz mit Sporen gegen Blitz allein) trägt
weiter deutlich. Für Mission 1 ist das vertretbar; ob Sporen neben Wachtürmen
spürbar helfen, ist eine Frage an den Spieltest und an die Werte in Phase 2.

Was das sagt:

1. **Die Synergie trägt.** Blitz allein verliert, Blitz mit Sporen ist die
   stärkste Bauweise. Genau das soll das Spiel belohnen.
2. **Monokultur wird schwächer, scheitert aber noch nicht.** Nur Wachtürme
   gewinnt mit knapper Reserve. Für eine erste Mission ist das gewollt: Wer das
   Spiel nicht versteht, kommt trotzdem durch. Spätere Missionen sollen hier
   rot werden.
3. **Mission 1 ist für den Bot leicht.** Alle Siege ohne einen Durchbruch. Der
   Bot platziert aber mit voller Kenntnis der Karte; Menschen bauen schlechter.
   Ob die Schwierigkeit stimmt, sagt erst der Spieltest.

### Was in der Rechnung aufgefallen ist

Die ersten, naheliegenden Werte (Sporen 60 Gold, 3 Schaden, Tempo ×0,6; Blitz
14 Schaden, 3 Sprünge, ×0,7) machten den **Sporenturm schädlich**: Mischung mit
Sporen hatte weniger Reserve (1,05) als nur Wachtürme (1,28), und Sporen allein
gewannen wegen ihres Flächenschadens trotzdem fast. Daraus folgen die heutigen
Werte: kaum Eigenschaden, stärkere Verlangsamung, günstiger. Und eine Lehre fürs
Spiel: Unterstützende Türme müssen im Zweifel großzügig sein, weil ihr Nutzen
für Spieler schwer zu sehen ist (Risiko P1 in der
[Analyse](../production/phase-0-analyse.md)).

### Bauinseln in Mission 1 (A-4, 0.38.0) [HYPOTHESE]

Mission 1 baut nur noch auf sechs Inseln mit 41 Feldern (D-141, D-167) statt auf
114 freien Feldern. Gemessen mit `oddlings-balance --mission m1`, gieriger Bot, erstes
Spielen, Reserve der Bauweise:

| Bauweise | ohne Inseln | erster Entwurf (36 Felder) | Inseln 0.38.0, Zwerge | Elfen |
|---|---|---|---|---|
| Mix Wach/Sporen/Blitz | 1,40 | 1,18 | 1,40 | 1,42 |
| Nur Wachtürme | 1,31 | 1,19 | 1,22 | 1,18 |
| Nur Blitztürme | 0,99 | **1,09 (gewinnt)** | 0,99 | 0,86 |
| Nur Sporentürme | 0,51 | 0,00 | 0,51 | 0,55 |
| Blitz + Sporen | 1,31 | 1,28 | 1,31 | 1,91 |

Der erste Entwurf verstreute kleine Inseln über die Karte. Das zwang Blitztürme
auseinander, half ihrer Kette und ließ Blitz allein gewinnen (bricht D-071 und D-075);
die Mischung verlor ihre guten Plätze. Die ausgelieferten Inseln umfassen das Innere
beider Schleifen, dort ballen sich die besten Plätze wie zuvor. Alle `BalanceTests` und
die Labor-Invarianten laufen grün. Die Wachturm-Monokultur verliert dabei 0,09 und liegt
weiter hinter der Mischung.

### Steinregen (R-3, 25.10.2026) [HYPOTHESE]

Prüfung aus [03](03-races-and-avatar.md#eine-aktive-festungsfähigkeit-phase-2):
Der Bot wirft, sobald der Stein bereit ist, auf die Stelle mit den meisten
Gegnern im Kreis (mindestens zwei, ohne vorauszuzielen). Die Reserve der
Mischung darf um höchstens 0,1 steigen. Gemessen mit der Mischung (ohne Stein
1,35):

| Schaden | Anhalten | Abklingzeit | Reserve mit Stein | Zuwachs |
|---|---|---|---|---|
| 40 | 1,0 s | 25 s | 1,64 | +0,29 |
| 20 | 1,0 s | 25 s | 1,50 | +0,15 |
| 30 | 1,0 s | 40 s | 1,47 | +0,12 |
| 20 | 0,5 s | 30 s | 1,42 | +0,07 |
| **20** | **1,0 s** | **35 s** | **1,42** | **+0,075** |

Die ersten, gerechneten Werte (40 / 1 s / 25 s) waren fast dreimal zu stark: Der
Stein trifft gerade dann, wenn sich Gegner vor den Türmen stauen, und das
Anhalten lässt sie länger im Feuer stehen. Gewählt ist die letzte Zeile: Ein
deutliches Anhalten fühlt sich besser an als ein kurzes, dafür kommt der Stein
etwa jede zweite Welle. `BalanceTests` hält die Grenze fest. Der Zuwachs springt
bei kleinen Änderungen (15 Schaden ergab mehr als 20), weil einzelne Würfe über
eine Welle entscheiden; deshalb liegt der Wert mit Abstand unter der Grenze.

### Völker Zwerge und Elfen (R-4, 26.10.2026) [HYPOTHESE]

Werte in `Balance/races.json`. Prüfung aus [03](03-races-and-avatar.md):
Völker verändern den Spielstil, sind aber nie Voraussetzung. Je Volk darf die
Reserve der Mischung mit Fähigkeit um höchstens 0,1 über der Mission ohne
Fähigkeit liegen (1,35), und Zwerge und Elfen dürfen höchstens 0,05
auseinanderliegen. Der Bot setzt das Bollwerk auf den Wegpunkt mit den meisten
Angriffstürmen in Reichweite, vor dem mindestens zwei Gegner auf drei Feldern
heranlaufen; das Mondmal wirft er wie den Stein. Gemessen mit Abklingzeit 35 s:

| Volk | Werte | Reserve | Zuwachs |
|---|---|---|---|
| Zwerge | Mauer 2 s | 1,35 | ±0 |
| Zwerge | Mauer 3 s | 1,35 | ±0 |
| **Zwerge** | **Mauer 4 s** | **1,40** | **+0,05** |
| Zwerge | Mauer 5 s | 1,33 | −0,02 |
| Elfen | Faktor 1,3, Mal 4 s, Sporen ×1,0 | 1,38 | +0,03 |
| Elfen | Faktor 1,3, Mal 4 s, Sporen ×1,1 | 1,37 | +0,02 |
| Elfen | Faktor 1,5, Mal 4 s, Sporen ×1,0 | 1,38 | +0,03 |
| **Elfen** | **Faktor 1,5, Mal 4 s, Sporen ×1,1** | **1,42** | **+0,07** |

Zum Vergleich der Steinregen ohne Volk: 1,42. Gewählt sind die fetten Zeilen,
Zwerge und Elfen liegen 0,02 auseinander. Zwei Befunde: Eine längere Mauer hilft
nicht von selbst (5 s war schwächer als 4 s), weil sich dahinter eine Traube
sammelt, die nach dem Fall auf einmal durchläuft. Und eine Mauer an der
dichtesten Traube statt vor den Türmen half gar nicht (erster Bot, 1,31 bis
1,36); das Bollwerk lohnt sich nur vor der eigenen Feuerlinie, das muss die
Oberfläche beim Zielen zeigen.

**Wachturm der Zwerge (D-062, 26.10.2026).** Die Zwerge zahlen für den Wachturm
10 % weniger (50 → 45 Gold). Nachgemessen mit derselben Rechnung:

| Bauweise | ohne Fähigkeit | Zwerge vorher | Zwerge mit 45 Gold | Elfen |
|---|---|---|---|---|
| Mischung | 1,35 | 1,40 | 1,40 | 1,42 |
| Nur Wachtürme | 1,18 | 1,10 | 1,31 | 1,18 |

In der Mischung ändert sich fast nichts, Zwerge und Elfen liegen 0,01 auseinander.
Die reine Wachturm-Bauweise gewinnt dagegen deutlich (+0,13 gegenüber ohne
Fähigkeit), weil jeder Turm früher steht. Sie bleibt aber hinter der Mischung
zurück (1,31 gegen 1,40). `BalanceTests.racesKeepMixAhead` hält fest, dass die
Mischung mit jedem Volk mindestens 0,05 vor der Monokultur liegt. Ob Zwerge im
Spieltest zum Wachturm-Spam verleiten, ist eine Frage für WP-15.

### Talente (R-6) [HYPOTHESE]

Faktoren in `Balance/races.json` (`talents`), Begründung im
[Konzept](../konzepte/r-6-avatarrang.md#talente-vorschlag-zahlen-hypothese).
`BalanceTests.talentsStayEven` rechnet jede spielbare Kombination (31 je Volk, vier
Reihen, D-065) mit den vier gewinnenden Mischungen und nimmt den Schnitt der Reserve.
Jede Kombination muss besser sein als ohne Fähigkeit, höchstens 0,06 von der Mitte
ihres Volks abweichen und die Mischung mehr als 0,05 vor „Nur Wachtürme“ lassen; die
Mitte darf höchstens 0,05 über der Grundform liegen. Gemessen am 27.10.2026:

| | Grundform | Mitte | größte Abweichung | kleinster Abstand Mischung |
|---|---|---|---|---|
| Zwerge | 1,353 | 1,381 | 0,054 | 0,062 |
| Elfen | 1,442 | 1,462 | 0,028 | 0,191 |

Die Streuung von etwa ±0,05 kommt aus der Rechnung selbst (ein Wurf, eine Welle
früher), nicht aus einem Talent. Die Balancetests laufen deshalb im Release-Bau:
Im Debug-Bau brauchten 62 Kombinationen über 20 Minuten.

### Ausrüstung (R-7a) [HYPOTHESE]

Faktoren in `Balance/equipment.json`, Obergrenze +10 % Reserve (D-069).
`BalanceTests.equipmentBounded` rechnet jede volle Belegung (ein Stück je Platz, acht
je Volk) mit den vier gewinnenden Mischungen und nimmt den Schnitt; jede muss helfen
und darf höchstens das 1,10-Fache der Reserve ohne Ausrüstung erreichen. Die stärkste
Belegung wird zusätzlich mit jeder Talentwahl des höchsten Rangs gerechnet, und die
Mischung bleibt dort mehr als 0,05 vor „Nur Wachtürme“. Gemessen am 01.11.2026:

| | schwächste volle Belegung | stärkste |
|---|---|---|
| Zwerge | ×1,042 | ×1,093 (Sturmbanner, Mondamulett, Schatzsiegel) |
| Elfen | ×1,034 | ×1,092 (dieselbe) |

**Schmiede (R-7b).** Seit 0.21.0 (D-072) rechnet derselbe Test jede volle Belegung zweimal: auf
Stufe I und auf der höchsten Schmiedestufe. Damit Stufe III unter der Obergrenze
bleibt, ist Stufe I schwächer als die Stücke aus R-7a (Wachbanner +2 statt +3 %).
Gemessen am 02.11.2026:

| | Stufe I, schwächste bis stärkste | Stufe III, schwächste bis stärkste |
|---|---|---|
| Zwerge | ×1,038 bis ×1,043 | ×1,082 bis ×1,095 (Sturmbanner, Flinkes Amulett, Schatzsiegel) |
| Elfen | ×1,025 bis ×1,037 | ×1,068 bis ×1,092 (Sturmbanner, Mondamulett, Schatzsiegel) |

Das Flinke Amulett III steht bei 0,94 statt 0,93: Mit 0,93 lag die Mischung der
Zwerge nicht mehr 0,05 vor „Nur Wachtürme“.

**Erz [HYPOTHESE].** Ein Sieg gibt 4, jeder neue Stern 7, höchstens 999 im Bestand;
Stufe II kostet 20, Stufe III 40. Wer jede der neun Missionen der Region einmal mit
drei Sternen gewinnt, hat 225 Erz, die sechs Stücke ganz zu schmieden kostet 360: rund
zwei Drittel ohne Wiederholen, wie im Konzept verlangt. Wiederholen gibt 4 je Sieg,
also fünf Siege für eine Stufe II. Mit Mission 1 bis 4 sind es heute 100 Erz.

Das Festungsleben ist als Feld vorgesehen, aber kein Stück nutzt es: +10 % Leben
trugen „Nur Blitztürme“ mit Zwergen zum Sieg, weil mehr Gegner durchlaufen dürfen.
Säule 1 gilt beim ersten Spielen (D-071, `monocultureLosesOnFirstPlay`): vor Mission 1
gibt es weder Talente noch Ausrüstung, und Blitz- wie Sporen-Monokultur verlieren mit
jedem Volk. Zwerge liegen dabei knapp (Reserve 0,99 mit „Nur Blitztürme“); mit Rang V
gewinnen sie Mission 1 auch so.

### Grenzen der Rechnung

- Keine Menschen: perfekte Platzierung, keine Reaktionszeit, kein Verkaufen.
- Bot kauft nur nach fester Liste.
- Keine Ziellogik-Varianten; Zielwahl ist immer „erster".
- Eine Karte, ein Weg.

Seit WP-10 gibt es nur noch diese eine Rechnung; das Python-Skript ist gelöscht.

## Zwergenbank (Phase 2)

**[ENTSCHIEDEN D-026]** Steffen, 25.10.2026 (E-3). Zahlen sind Zielgrößen für die erste Rechnung; die Werte kommen in die Missionsdatei.

Herkunft: Übergabe Nr. 8, klärt D-010.

**[ENTSCHIEDEN]** Kein Kampfschaden, kostet beim Bau, erträgt nach Verzögerung,
konkurriert mit Verteidigung.

### Für wen (D-010)

Die Übergabe nennt die Bank zugleich „Zwergen-Kennzeichen" und Wirtschaftsturm
des Einzelspielers. **Die Bank ist ein Grundturm für alle** (der
vierte, ab Phase 2). Zwerge haben ihren passiven Zug an der Bank ([03](03-races-and-avatar.md#wie-ein-volk-wirkt-phase-3)) und die
Bank ist im Aussehen ein Zwergenbau. Grund: Die Bank trägt die Säule „Echte
Entscheidungen" (jetzt verteidigen oder später ernten). Diese Entscheidung soll
jeder Spieler haben, nicht nur wer Zwerge wählt.

### Regeln


- Kein Kampfschaden, belegt eine Zelle wie jeder Turm.
- Ertrag beginnt nach der Verzögerung, dann fester Betrag je Intervall, bis der
  Deckel erreicht ist. Danach steht sie leer da (sichtbar) und kann verkauft
  werden. Verkaufen erstattet 70 % der Baukosten, unabhängig vom Ertrag.
- Die Zeit läuft ab Bau, auch in der Aufbauzeit. Eine Bank im ersten Moment
  ist also zur ersten Welle bereit; das ist der Reiz und das Risiko zugleich,
  denn die 100 Gold fehlen in Welle 1 und 2.
- Höchstzahl je Mission.
- Jeder Ertrag ist ein Ereignis (`bankPaid`) mit sichtbarer Goldzahl an der Bank
  (E1). Die Bank hat keine Aufwertungen in der ersten Fassung.
- Keine Zinsen, kein Wachstum mit der Zeit. Beides schneeballt.

### Startwerte

**[VORSCHLAG] – Startwerte zur ersten Rechnung in Phase 2**, nicht für den MVP:

| Wert | Startpunkt | Gedanke |
|---|---|---|
| Kosten | 100 | Zwei Wachtürme Verzicht |
| Verzögerung | 20 s | Spürbar ungeschützter Moment |
| Ertrag | 5 Gold je 4 s | 75 Gold/Minute |
| Amortisation | 20 s + 80 s ≈ **100 s** | Etwa ein Drittel von Mission 1: lohnt früh gebaut, nicht mehr spät |
| Höchstzahl | 2 je Spieler | Gegen Schneeball |
| Ertrag pro Bank gedeckelt | 300 Gold | Zweite Bremse; prüfen, ob nötig |

### Kennzahl


Eine Bank in Welle 1 rechnet sich etwa ab Welle 4 und bringt
in Summe ungefähr so viel, wie zwei Wachtürme an Durchbrüchen verhindert hätten.
In den `BalanceTests` heißt das: Die beste Bauweise mit Bank liegt höchstens
0,05 Reserve über oder unter der besten ohne Bank. Liegt sie deutlich darüber,
ist die Bank Pflicht; deutlich darunter, ist sie bedeutungslos.

### Bauinseln in Mission 2 und 3, Ergebnis der Prüfung (0.51.0) [HYPOTHESE]

Review 2, R2-2 (D-210, D-212): M2 hat sieben, M3 sechs Inseln (`map.zones`). Gelegt nach der
Regel aus A-4: Jede Insel enthält die Zellen, die der Bot nach Wegabdeckung am höchsten
wertet, Inseln füllen die Innenseiten der Kehren, keine Zelle in Zeile 0 unter einem Schild
der Kopfleiste, zwei Inseln berühren sich nicht. Labor, Stufe `pr`, gegen den Stand ohne
Inseln:

| Mission | Volk | gierig | Menschenbot | Zufallsbot | Reserve, größte Abweichung |
|---|---|---|---|---|---|
| m2 | Zwerge | 3/6 | 4/6 | 2/6 | 0,00 (alle zwölf Bauweisen gleich) |
| m2 | Elfen | 3/6 | 5/6 | 3/6 | 0,00 |
| m3 | Zwerge | 5/6 | 6/6 | 0/6 | −0,02 („Nur Wachtürme“ 1,05 → 1,03) |
| m3 | Elfen | 4/6 | 5/6 | 2/6 | −0,02 („Nur Wachtürme“ 0,96 → 0,94) |

Keine Verletzung, keine Warnung. Menschenbot in M2 75 % beim ersten Spielen (Ziel 75 %);
in einem früheren Entwurf ohne Vorposten oben links fiel er auf 58 %.

### Bauinseln in Mission 6b und 7, Ergebnis der Prüfung (0.54.0) [HYPOTHESE]

Gleiche Regeln wie für M2 bis M6a: M6b hat acht, M7 sieben Inseln. Labor, Stufe `pr`, gegen
den Stand ohne Inseln:

| Mission | Volk | gierig | Menschenbot | Zufallsbot | Reserve, größte Abweichung |
|---|---|---|---|---|---|
| m6b | Zwerge | 5/13 | 4/6 | 0/6 | −0,02 („Nur Wachtürme“ 0,64 → 0,62) |
| m6b | Elfen | 5/13 | 2/6 | 0/6 | −0,02 („Nur Wachtürme“ 0,62 → 0,60) |
| m7 | Zwerge | 4/15 | 1/6 | 0/6 | −0,05 („Mix mit Aufwertung“ 0,95 → 0,90) |
| m7 | Elfen | 4/15 | 4/6 | 0/6 | −0,02 („Mix mit Sumpf-Spezialisierungen“ 0,94 → 0,92) |

Keine Verletzung. Die stärksten Bauweisen bleiben gleich (M7 „Gewitterkronen mit Fäulnis“
1,40 und 1,77, „Fäulnis mit Falkenhorsten“ 1,43 und 1,44). Die Warnung „kein Zufallslauf
gewonnen“ stand für M6b und M7 schon vorher im Bericht. Menschenbot beim ersten Spielen:
M6b 50 % (Ziel 45 %), M7 42 % (Ziel 40 %).

### Bauinseln in Mission 5b und 6a, Ergebnis der Prüfung (0.53.0) [HYPOTHESE]

Gleiche Regeln wie für M2 bis M5a: M5b hat fünf, M6a sieben Inseln. Labor, Stufe `pr`, gegen
den Stand ohne Inseln:

| Mission | Volk | gierig | Menschenbot | Zufallsbot | Reserve, größte Abweichung |
|---|---|---|---|---|---|
| m5b | Zwerge | 4/9 | 5/6 | 0/6 | −0,05 („Nur Wachtürme“ 0,57 → 0,52) |
| m5b | Elfen | 4/9 | 5/6 | 0/6 | −0,01 („Nur Wachtürme“ 0,53 → 0,52) |
| m6a | Zwerge | 6/13 | 6/6 | 0/6 | +0,02 („Nur Wachtürme“ 0,73 → 0,75) |
| m6a | Elfen | 5/13 | 3/6 | 0/6 | −0,03 („Nur Wachtürme“ 0,70 → 0,67) |

Keine Verletzung. Die größte Abweichung trifft die schwächste Bauweise, die ohnehin verliert;
die Mix-Bauweisen bleiben gleich. Die Warnung „kein Zufallslauf gewonnen“ stand für M5b und
M6a schon vorher im Bericht. Menschenbot beim ersten Spielen: M5b 83 %, M6a 75 %.

### Veteran-Stufe (A-10, 0.63.0) [HYPOTHESE]

Gespielt wird Veteran frühestens nach dem Sieg auf Normal, gemessen also mit Rang, Talenten
und Ausrüstung aus drei Sternen in dieser und allen vorigen Missionen. Anzahl ×1,1 und
Startgold ×1 gelten überall (Anzahl allein bringt mehr Gold durch Erledigte und macht kaum
schwerer; Startgold ×0,9 traf M6a und M7 zu hart). Gestellt wird über die Leben je Mission
(`veteran.hpScale`, D-260):

| Mission | Leben | beste Reserve Zwerge | Elfen |
|---|---|---|---|
| M1 | ×1,35 | 1,07 | 1,47 |
| M2 | ×1,12 | 1,08 | 1,04 |
| M3 | ×1,38 | 1,08 | 1,07 |
| M4 | ×1,17 | 1,07 | 1,08 |
| M5a | ×1,18 | 1,07 | 1,18 |
| M6a | ×1,11 | 1,08 | 1,11 |
| M5b | ×1,30 | 1,07 | 1,10 |
| M6b | ×1,21 | 1,09 | 1,18 |
| M7 | ×1,07 | 1,09 | 1,14 |

Keine Monokultur gewinnt eine Veteran-Stufe. `VeteranBalanceTests` hält das schwächere Volk
im Band 1,0 bis 1,2 und den Abstand der Völker unter 0,45 (D-262); in M1 trägt das Mondmal
der Elfen ab Rang II weit. Am Gerät ungeprüft.

### Zweiter Eingang in Mission 7 (A-9, 0.62.0) [HYPOTHESE]

Werte in `mission-07.json`. Weg 1 kommt von Norden bei x 9,5, windet sich durch die Mitte
der Lichtung um die neue Insel `mitte` und mündet bei (5,5 | 7,5) vor der Furt in den langen
Weg. Weg je Gruppe (D-249): Welle 1 bis 6 nur der alte Weg; Welle 7 die Flitzer, Welle 8
Plünderer und Flitzer, Welle 9 Flitzer und Pilzbälge von Norden; im Finale der Moorkönig mit
allen Begleitern.

Ein König allein über einen unbebauten Weg war nicht zu halten: In jeder geprüften Form
(kurzer Weg, langer Weg, Weg mit früher Mündung) verlor auch die beste Bauweise, oder eine
reine Bauweise kam nicht bis zum Boss. Mit Vorboten bauen Bot und Spieler rechtzeitig um.
Leben je Welle danach ×0,67 0,71 0,77 0,83 **0,95 1,1 1,4 1,5 1,6 1,45** (vorher ab Welle 5
×0,9 0,99 1,59 1,72 1,91 1,44).

| | 0.61.0 | 0.62.0 |
|---|---|---|
| Reserve beste Bauweise im Labor, Mittel der Völker | 1,25 | 1,21 (Kurve 1,12 ±0,15) |
| Menschenbot beim ersten Spielen | – | 42 % (Ziel 40 %) |
| `wege|m7` | – | jeder Weg hat in Siegen einen Turm in Reichweite |

Unverändert erfüllt (`MissionSevenTests`): Ruinen-Mischung und Fäulnis mit Falkenhorsten
gewinnen, jede Monokultur verliert, reine Gruppen- und reine Einzelziel-Bauweise erreichen
den Boss und verlieren an ihm, der Sieg der Mischung führt durch den Schild, keine
Kombination liegt mehr als 0,3 vor der besten Mischung. Warnung wie vorher: Nur
`kehre-ost` trägt einen Sieg als Schwerpunkt; `mitte` bebaut der Bot nie (der Weg trägt
weniger als ein Fünftel der Gegner).

### Kreuzung in Mission 6b (A-9, 0.61.0) [HYPOTHESE]

Werte in `mission-06b.json`. Ein zweiter Weg kommt von Norden (x 7) und kreuzt die obere
Gasse, bevor er bei (7 | 7,5) in die untere Gasse mündet; der kurze Weg spart die westliche
Schleife. Panzerbestien kommen auf dem langen Weg (D-248): Auf dem kurzen Weg lief jede
Panzerung durch, egal wie viel Leben sie hatte. Flitzer, Plünderer und Pilzbälge kommen ab
Welle 2 teils von Norden. Je Welle höchstens drei Einträge auf dem Zettel; im Finale fallen
dafür die Flitzer weg, die Panzerbestien sind dort mehr. Die Insel `tempel-ost` entfällt,
`nord` und `kreuz-sued` stehen an der Kreuzung.

| | 0.60.0 | 0.61.0 |
|---|---|---|
| Reserve beste Bauweise im Labor | 1,37 | 1,32 (Kurve 1,20 ±0,15) |
| Menschenbot beim ersten Spielen | 50 % | 58 % (Ziel 45 %) |

Reserve ohne Volk (Missionstests), geteilt gegen alles auf einem Weg:

| Bauweise | geteilt | ganz |
|---|---|---|
| Mix mit freier Wahl | 1,143 | 1,163 |
| Mix mit Ruinen-Spezialisierungen | 1,129 | 1,156 |
| Mix mit Sumpf-Spezialisierungen | 0,979 | 1,047 |
| Fäulnis und Falkenhorst | 1,163 | – |
| Nur Aufwertung auf Stufe 2 | 0,965 | – |
| Gewitterkronen und Fäulnis | 1,286 | – |
| Nur Blitz, Gewitterkronen | 0,965 (verliert) | – |

Die Ruinenformen bleiben die bessere Wahl (D-077, D-079), Teilen kostet Reserve, alle vier
Mischungen gewinnen, Monokulturen verlieren. Warnung wie vorher: Frühe Wellen kosten im
Labor so viele Leben wie der Höhepunkt.

### Zwei Eingänge in Mission 6a (A-9, 0.60.0) [HYPOTHESE]

Werte in `mission-06a.json`. Ein zweiter Weg kommt von Süden (x 6,5) und trifft den alten
vor der östlichen Kehre (8,5 | 7,5); ab dort laufen beide gemeinsam. Weg je Gruppe (D-244):
Welle 1 bis 3 nur Westen, ab Welle 4 kommt je Welle eine oder zwei Arten von Süden (Flitzer
in 4, 6, 7, 9, 10; Panzerbestien in 5, 8, 10; Moorhexen in 6, 8, 9). Anzahl und Arten der
Gruppen sind unverändert.

Mit zwei Eingängen war M6a deutlich schwerer (Reserve der besten Bauweise 1,02, Kurve 1,20).
Alle Leben ×0,85, Wellen 1 bis 6 darauf ×1,03:

| | 0.59.1 | 0.60.0 |
|---|---|---|
| Reserve beste Bauweise, Mittel der Völker | 1,29 | 1,19 (Zwerge 1,16, Elfen 1,22; Kurve 1,20) |
| Menschenbot beim ersten Spielen | 50 % | 58 % (Ziel 45 %) |
| `wege|m6a` | – | jeder Weg hat in Siegen einen Turm in Reichweite |

Die Form der Wahl dreht sich (Karte S42, D-247): Mit einem Weg lagen die Sumpfformen vorn
(ohne Volk 1,108 gegen Ruinen 1,026), mit zwei Eingängen in acht geprüften Verteilungen der
Gruppen die Ruinenformen (heute ohne Volk Sumpf 1,081, Ruinen 1,115, frei 1,108, Stufe 2
0,883). Reichweite deckt beide Wege an der Mündung. Steffen hat entschieden, dass M6a damit
das Teilen lehrt; die passende Form lehren M5a, M5b und M6b. Unverändert: Blitz allein
verliert (D-075), Monokulturen verlieren beim ersten Spielen. Warnungen wie vorher: kein
Zufallslauf gewinnt, nur `kehre-ost` trägt einen Sieg als Schwerpunkt.

### Schwierigkeit und Wellenbogen (A-8, 0.59.0) [HYPOTHESE]

Die Wellen 7 bis 10 sind schwerer, in M5b die Wellen 2 bis 4 etwas leichter
([Konzept](../konzepte/a-8-schwierigkeit-und-wellenbogen.md), D-241). Gemessen in einem
Raster aus Labor (Stufe `pr`) und Missionstests; gewählt ist je Mission das schwerste, bei
dem alle Missionstests halten. Reserve der besten Bauweise im Mittel von Zwergen und Elfen
und Siegquote des Menschenbots beim ersten Spielen:

| | M2 | M3 | M4 | M5a | M5b | M6a | M6b | M7 |
|---|---|---|---|---|---|---|---|---|
| Faktor Wellen 7–10 | 1,10 | 1,05 | 1,15 | 1,30 | 1,35 | 1,04 | 1,00 | 1,25 |
| Reserve 0.58.0 → 0.59.0 | 1,22 → 1,19 | 1,47 → 1,44 | 1,30 → 1,23 | 1,51 → 1,29 | 1,44 → 1,34 | 1,42 → 1,39 | 1,26 | 1,65 → 1,38 |
| Kurve D-146 | 1,32 | 1,34 | 1,24 | 1,30 | 1,30 | 1,20 | 1,20 | 1,12 |
| Menschenbot | 75 % | 92 % | 92 → 75 % | 75 % | 83 → 67 % | 75 % | 50 % | 42 % |

Die neue Prüfung `kurve` (Abweichung höchstens 0,15) hält M2 bis M5b und M6b. M1, M6a und M7
stehen als bekannte Befunde in `labor.json`: In M6a verlöre die passende Spezialisierung
ihren Vorsprung vor Stufe 2, in M7 verlöre bei 1,12 die freie Mischung ohne Rang und
Ausrüstung. Strenger geht es nur, wenn diese Missionstests fallen (Karte S40).

**Nachtrag 0.59.1 (Karte S40, D-240):** Steffen hat die Zielkurve für alle Missionen gewählt.
M6a bekommt auf die Wellen 7 bis 10 noch einmal ×1,1 (Reserve 1,39 → 1,29, Menschenbot 50 %),
M7 ×1,15 (Reserve 1,38 → 1,25, Menschenbot 42 %); beide liegen damit innerhalb der Abweichung
0,15, die bekannten Befunde `kurve|m6a` und `kurve|m7` entfallen. Näher an 1,20 und 1,12
ging es nicht: In M6a kehrt sich darunter die Wahl um (beim ersten Spielen läge die
Ruinen-Form vor der Sumpf-Form), in M7 fällt der Menschenbot ab ×1,2 von 42 auf 25 %.
Beim Boss gewinnen beim ersten Spielen nur noch die Ruinen-Mischung (1,05 bis 1,09), Fäulnis
mit Falkenhorsten (1,20 bis 1,25) und Gewitterkronen mit Fäulnis; die freie Mischung
(0,96) und alle Monokulturen verlieren. Ohne Rang und Ausrüstung verliert dort jede Bauweise.

Der erste Entwurf mit leichteren frühen Wellen traf die Kurve fast überall, machte aber in
M2 die Bank zur Pflicht (mit 1,30, ohne 1,05) und in M3 das Aufwerten wertlos; verworfen.
Schwerpunkt-Inseln, neu gemessen als reichste Insel je Sieg (D-242): überall mindestens zwei.
Der Höhepunkt liegt in M4, M5b und M7 an Spitze oder Finale; in M2, M3, M5a, M6a und M6b
kosten frühe Wellen den Menschenbot noch so viel wie der Höhepunkt (Warnung).

### Leveldesign im Labor, erster Lauf (A-6, 0.57.0) [HYPOTHESE]

Die Bauweisen rechnen unverändert: Keine Mission hat in 0.57.0 Gelände, und die Rollen der
Wellen ändern nichts an der Simulation (D-235). Neu sind drei Kennzahlen je Mission (D-234),
gemessen an den gewonnenen Zufalls- und Menschenläufen der Stufe `pr` (420 Läufe):

| Kennzahl | Ziel | Ergebnis |
|---|---|---|
| Inseln in Siegen bebaut | ≥ 60 % | überall erfüllt (75 % bis 100 %); nie bebaut: M4 `torweg`, M6a `nord-ost`, M6b `tempel-ost` und `nord`, M7 `anhoehe` |
| Inseln, die einen Sieg als Schwerpunkt tragen | ≥ 2 | M2, M4 und M7 nur eine (`kehre-ost`, `torhang`, `kehre-west`) |
| Spitze kostet die meisten Leben | keine Welle davor mehr | in keiner Mission: Der Menschenbot verliert seine Leben in den ersten Wellen, solange er noch baut; die Spitze (Welle 9) kostet meist 0 Leben |

Lesart: Die Inseln tragen, die Lösungsvielfalt ist in M2, M4 und M7 eng, und der Wellenbogen
hat seine schwerste Stelle am Anfang statt an der Spitze. Die Insel `anhoehe` in M7 wird nie
bebaut; genau dort setzt A-7 die Anhöhe mit Reichweite an. Wellenzahl und Gewicht der Spitze
stimmt A-8 ab. Alle drei bleiben Warnungen, bis der Spieltest die Ziele bestätigt.

### Gelände in Mission 4, 5a und 7 (A-7, 0.58.0) [HYPOTHESE]

Jeder Ort ging zuerst durch das Labor (Stufe `pr`), dann durch die Missionstests
([Konzept](../konzepte/a-7-gelaende-in-region-1.md), D-237 bis D-239). Ergebnis mit dem
gewählten Ort:

| Mission | Gelände | Volk | gierig | Menschenbot | Zufallsbot | Inseln in Siegen bebaut |
|---|---|---|---|---|---|---|
| m4 | Anhöhe (8,2) | Zwerge | 3/7 | 6/6 | 0/6 | 8 von 8 (vorher 8 von 9, `torweg` nie) |
| m4 | | Elfen | 3/7 | 5/6 | 0/6 | |
| m5a | Furt (6, 3 bis 5) | Zwerge | 5/8 | 5/6 | 0/6 | 7 von 7, drei tragen einen Sieg |
| m5a | | Elfen | 5/8 | 4/6 | 1/6 | |
| m7 | Anhöhe (7,6), Furt (y 7) | Zwerge | 5/15 | 1/6 | 0/6 | 6 von 6 (vorher `anhoehe` nie) |
| m7 | | Elfen | 5/15 | 4/6 | 0/6 | |

Menschenbot beim ersten Spielen: M4 92 %, M5a 75 %, M7 42 % (Ziel 40 %), alle wie vorher.
Keine Verletzung. Verworfen: die Anhöhe an der westlichen Kehre von M4 (Menschenbot 75 %,
macht die stärkste Stelle stärker), jede Furt mit Tempo × 0,85 in M5a („Nur Blitz,
spezialisiert“ gewinnt, gegen D-075) und die Furt unten am Steg (die Gewitterkrone trägt ihre
Bauweise nicht mehr). Die Warnungen zur Vielfalt (M4, M7 nur eine Schwerpunkt-Insel) und zur
Spitze bleiben für A-8 (siehe dort).

### Weniger Masse, trotzdem Tempo, Ergebnis der Prüfung (0.84.2) [HYPOTHESE]

[T-5](../konzepte/t-5-schwer-und-taktisch.md#0842-weniger-masse-trotzdem-tempo-d-464-bis-d-467), D-464 bis D-467.

- **Mission 2**: Wellen 1 bis 3 wieder 4, 6, 5 Plünderer, `hpScale` 1,30, 1,30, 1,35. Veteran
  `hpScale` 1,08.
- **Finale**: Plünderer M1 15→13, M3 19→15, N1 16→13, N2 17→14, `hpScale` höher. Größtes
  Gedränge der besten Bauweise jetzt 21 bis 24.
- **Vorlauf** zur ersten Welle 20 s (M2, M3, M5b, M6a, M7, N2), M6b 10 s. Erster Treffer 26 bis
  28 s, Leerlauf 0 bis 7 %, längste Pause 13 s.
- **M3** Wellen 1 und 2 `hpScale` 1,75 und 1,95, Finale 4,4. **N2** Wellen 7 bis 10 ×0,9.
  **2-3** alle Wellen ×0,96 (Kerntests mit Startheld).

### Schwer und taktisch, Ergebnis der Prüfung (0.84.1) [HYPOTHESE]

[T-5](../konzepte/t-5-schwer-und-taktisch.md), Karten S55 und S56, D-456 bis D-463. Werte in
`mission-02.json` und `mission-03.json`, Ziele in `labor.json`.

- **Mission 2**: Plünderer je Welle 1 bis 3 von 4, 6, 5 auf 6, 8, 6; `hpScale` aller Wellen ×1,08.
  Mehr Gegner statt nur mehr Leben am Anfang: Leben allein machte den Start zur engsten Stelle und
  brach `racesBounded` (Zwerge) und `bankIsAChoice`. Labor: Reserve der besten Bauweise 1,20
  (Kurve 1,32, erlaubt ±0,15).
- **Mission 3**: `hpScale` Welle 1 ×1,12, Welle 2 ×1,05. Reserve 1,37 bis 1,42.
- Das Labor rechnet seit 0.84.1 wie die App (Held statt Talente und Ausrüstung). Menschenbot beim
  ersten Spielen (Stufe pr): M1 75 %, M2 67 %, M3 92 %, M4 42 %, M5a 42 %, M5b 42 %, M6a 17 %,
  M6b 83 %, M7 50 %, N1 75 %, N2 33 %. Ziel nach S56: M2 60, M3 55, M4 bis M6 45, M7 35 %.
- **Denkprämie** (bester Mix minus „von allem etwas“): M2 −0,44, M3 −0,02 bis 0,16, N1 −0,05 bis
  0,05; ab M4 0,53 bis 1,42. In den frühen Missionen gewinnt Masse noch, ab M4 nicht mehr.
- Kerntests: 558 grün.

### Wache entlasten über die Gegner, Ergebnis der Prüfung (0.82.1) [HYPOTHESE]

Karte S53, D-454, [Konzept T §9b](../konzepte/t-taktik-statt-masse.md). Ab M5b ein Teil der
Panzerbestien als zähe Plünderer-Trupps; Wachwerte unverändert. Labor `--stufe pr`: Die Wache
macht in der besten Bauweise 56 bis 63 % des Schadens (vorher 72 bis 86 %), M6a mit Elfen 77 %.
Kein roter Befund, 60 statt 66 Warnungen. Menschenbot M6a und M6b 67 %, M7 0 % (vorher 8 %).
Alle 549 Kerntests grün.

### Taktik statt Masse, Region 1, Ergebnis der Prüfung (0.81.0) [HYPOTHESE]

T-2 aus [Konzept T](../konzepte/t-taktik-statt-masse.md) (D-440 bis D-450). Gemessen mit dem
Labor (`--stufe pr`), erstes Spielen mit Rang und Ausrüstung, Reserve der besten Bauweise:

| Mission | Kurve | Zwerge | Elfen | beste Bauweise | höchstens gleichzeitig |
|---|---|---|---|---|---|
| M1 | 1,45 | 1,48 | 1,48 | Mix Wach/Sporen/Blitz | 24 / 26 |
| M2 | 1,32 | 1,32 | 1,43 | Mix ohne Bank | 23 |
| M3 | 1,34 | 1,38 | 1,39 | Wenige Plätze, tief | 24 / 28 |
| M4 | 1,24 | 1,38 | 1,25 | Mix nach Kontern | 19 / 21 |
| M5a | 1,30 | 1,30 | 1,35 | Mix mit Bank und Spezialisierung | 23 / 22 |
| M5b | 1,30 | 1,40 | 1,33 | Fäulnis mit Falkenhorsten / Mix nach Kontern | 24 / 19 |
| M6a | 1,20 | 1,30 | 1,17 | Fäulnis mit Falkenhorsten | 21 / 22 |
| M6b | 1,20 | 1,25 | 1,30 | Fäulnis mit Falkenhorsten | 19 |
| M7 | 1,12 | 1,12 | 1,39 | Mix nach Kontern, Blitz vorn / Fäulnis mit Falkenhorsten | 34 / 46 (Finale) |
| N1 | 1,25 | 1,25 | 1,16 | Mix nach Kontern | 25 / 27 |
| N2 | 1,25 | 1,25 | 1,29 | Mix mit Bank und Aufwertung | 25 |

Keine Monokultur gewinnt, auch nicht der Wachturm (bis 0.80.0 gewann er M1, M2, M4 und N1).

**Fähigkeit und Völker** (Mischung ohne Fähigkeit gegen mit, ohne Rang): Steinregen +0,19 in
M1, +0,20 in M2, sonst bis +0,09; Zwerge bis +0,14 (M5b), Elfen bis +0,29 (M3). Daher die
Grenzen 0,2 und in M3, M6, M7 0,3 (D-447). Ein kürzerer Stun (0,6 s) ließ M1 bei +0,16 und machte
den Wurf ab M4 wertlos; verworfen.

**Offen:** Der Wachturm trägt in M5b bis M7 70 bis 86 % des Schadens; der Menschenbot gewinnt
M4, M6a, M6b und M7 nur zu 8 bis 25 % (Ziel 40 bis 50 %). Beides prüft T-3 (Lesbarkeit) und der
Spieltest.

### Bauinseln in Mission 4 und 5a, Ergebnis der Prüfung (0.52.0) [HYPOTHESE]

Gleiche Regeln wie für M2 und M3: M4 hat acht, M5a sieben Inseln. Labor, Stufe `pr`, gegen
den Stand ohne Inseln:

| Mission | Volk | gierig | Menschenbot | Zufallsbot | Reserve, größte Abweichung |
|---|---|---|---|---|---|
| m4 | Zwerge | 3/7 | 6/6 | 0/6 | ±0,01 („Mix ohne Aufwertung“ 1,07 → 1,08) |
| m4 | Elfen | 3/7 | 5/6 | 0/6 | ±0,01 |
| m5a | Zwerge | 5/8 | 5/6 | 0/6 | −0,01 („Nur Wachtürme“ 0,76 → 0,75) |
| m5a | Elfen | 5/8 | 4/6 | 1/6 | 0,00 |

Keine Verletzung. Die Warnung „m4: kein Zufallslauf gewonnen“ stand schon vor den Inseln im
Bericht (wie für M5b bis M7), sie kommt nicht von den Inseln. Menschenbot beim ersten
Spielen: M4 92 %, M5a 75 % (Ziel 50 %).

### Mission 2 – Ergebnis der Prüfung (0.16.0) [HYPOTHESE]

Werte in `mission-02.json`, gerechnet mit den `BalanceTests` (Reserve der
Festung am Ende, 1,0 = alle Leben). Die Startwerte oben gelten unverändert;
Startgold 180, erste Welle nach 25 s, Bonus 0,5 Gold je eingesparter Sekunde.
Wellen etwas härter als in Mission 1 (Lebenspunkte ×1,3, Anzahl ×1,15).

| Bauweise | Reserve | Ergebnis |
|---|---|---|
| Mix ohne Bank | 1,19 | Sieg |
| Mix, Bank spät | 1,15 | Sieg |
| Mix mit Bank (früh) | 1,09 | Sieg |
| Blitz allein (mit Fähigkeit) | 0,94 | Niederlage |
| Wach + Bank | 0,86 | Niederlage |
| Nur Wachtürme | 0,83 | Niederlage |
| Zwei Banken zuerst | 0,57 | Niederlage |

Stand 0.23.0 (P2-11, D-075): Flitzer 2,6 statt 2,2 Felder je Sekunde, Lebenspunkte
aller Wellen ×1,1. Davor gewann Blitz allein mit 1,18 (Mix ohne Bank 1,382, Bank spät
1,348, Bank früh 1,197).

Die beste Bauweise mit Bank liegt 0,04 unter der besten ohne: innerhalb der
Kennzahl (±0,05), also weder Pflicht noch bedeutungslos. Wer zwei Banken vor dem
ersten Turm baut oder nur auf Wachtürme setzt, verliert; das ist gewollt
(„Ernten oder verteidigen“). Zum Vergleich Mission 1, Mix: 1,348. Dass die frühe
Bank beim Bot schlechter abschneidet als die späte, liegt an seiner starren
Reihenfolge; ob Menschen sie früh lohnend finden, zeigt erst der Spieltest
(WP-15, D-080).

### Mission 3 – Aufwerten, Ergebnis der Prüfung (0.18.0) [HYPOTHESE]

Werte in `mission-03.json` (Abschnitt `upgrades`, D-084). Startgold 200, Bank und
Bonus fürs frühe Rufen wie in Mission 2 (D-086, Steffen).
Wellen gegenüber Mission 2: Anzahl ×1,1, Lebenspunkte ×1,29; Welle 6 bringt zwei
Panzerbestien. Stufe 2: Wach- und Sporenturm 35 Gold, Blitzturm 56 (70 % des
Grundturms, D-024); Schaden ×1,5, beim Sporenturm Kreis ×1,15 und Verlangsamung ×0,8.

| Bauweise | Reserve | Ergebnis |
|---|---|---|
| Mix ohne Aufwertung | 1,35 | Sieg |
| Mix mit Aufwertung | 1,35 | Sieg |
| Wenige Plätze, tief | 1,34 | Sieg |
| Mix mit Bank und Aufwertung (Vorführung) | 1,21 | Sieg |
| Nur Wachtürme | 0,94 | Niederlage |
| Blitz allein (mit Fähigkeit) | 0,90 | Niederlage |
| Nur Wachtürme, aufgewertet | 0,84 | Niederlage |

Stand 0.23.0 (P2-11, D-075): Flitzer 2,6 statt 2,2 Felder je Sekunde. Davor gewann Blitz
allein mit Volk und Talent (bis 1,14); Mix ohne Aufwertung 1,40, Vorführung 1,29.

**Kennzahl:** Die beste Bauweise mit Aufwertung liegt vor der ohne, höchstens 0,15
darüber (`MissionThreeTests.upgradingIsAChoice`): Vertiefen lohnt sich an den
Plätzen der Haarnadel, ist aber nie Pflicht. Die Monokultur verliert auch
aufgewertet (D-071). Der beste Platz sieht 9,8 Felder Weg, in Mission 2 9,0.

**Völker** (gemessen vor 0.23.0). Gemessen wie in Mission 1 und 2 an der Vorführbauweise, die alles nutzt:
Zwerge 1,33, Elfen 1,33 gegen 1,29 ohne Volk, also innerhalb der Grenze +0,1. An
einzelnen Bauweisen liegt der Abstand höher: „Mix ohne Aufwertung“ mit Zwergen
1,525 (+0,12), „Wenige Plätze, tief“ mit Elfen 1,51 (+0,09). Bemerkt, nicht
geändert: Die Grenze gilt für die Vorführbauweise, und die Zahlen sind Hypothesen
bis zum Spieltest (WP-15). Fällt der Abstand dort auf, zuerst Bollwerk und Mondmal
ansehen, nicht die Türme.

### Mission 4 – Panzerung, Ergebnis der Prüfung (0.20.0) [HYPOTHESE]

Werte in `mission-04.json`. Gold, Leben, Sterne, Bank, Bonus und Aufwertungen wie in
Mission 3. Panzerbestie 330 Leben (M1 bis M3: 370), **Rüstung 8, Mindestanteil 0,25**:
Wachturm 12 → 4, auf Stufe 2 18 → 10, Blitz 18 → 10, Sporenpuls 1 → 0,25,
Steinregen 20 → 20. Panzerbestien ab Welle 2 und in jeder Welle danach, Welle 6
nur Panzerbestien; Lebenspunkte der Wellen ×0,81 bis ×1,80 (unter M3, weil die
Rüstung den Rest trägt). Die Bots stellen aufgewertete Wachtürme gegen Panzerung
auf „stärkster“, wie ein Spieler es täte.

| Bauweise | Reserve | Ergebnis |
|---|---|---|
| Mix mit Aufwertung | 1,25 | Sieg |
| Mix mit Bank und Aufwertung (Vorführung) | 1,20 | Sieg |
| Mix ohne Aufwertung | 1,06 | Sieg, 3 Leben verloren |
| Nur Blitz, aufgewertet | 0,95 | Niederlage |
| Nur Wachtürme, aufgewertet | 0,86 | Niederlage |
| Nur Blitz | 0,81 | Niederlage |
| Nur Wachtürme | 0,62 | Niederlage |

**Kennzahl Panzerung** (`MissionFourTests.armorRewardsUpgrading`): Mit Aufwertung
liegt mindestens 0,1 vor ohne (1,25 gegen 1,06), und die Rüstung ist der Grund:
Ohne sie käme „Mix ohne Aufwertung“ auf 1,375 und „Mix mit Aufwertung“ auf 1,59.
Ohne Rüstung gewönne sogar die Monokultur; mit Rüstung verlieren alle vier (D-071).

**Völker** an der Vorführbauweise: Zwerge 1,22, Elfen 1,25 gegen 1,20 ohne Volk,
innerhalb +0,1. Die Vorführbauweise baut ihre zweite Bank etwas später als in M3;
mit der Reihenfolge aus M3 lagen die Zwerge 0,02 unter „ohne Volk“, ein Zufall der
Bauzeitpunkte (die billigeren Wachtürme verschieben alles). An einzelnen Bauweisen
liegen die Elfen höher: „Mix mit Aufwertung“ +0,12, „Mix ohne Aufwertung“ +0,08.
Mit dem Mondmal vor der Rüstung waren es +0,15; deshalb rechnet die Simulation
erst die Rüstung, dann das Mal (02). Bemerkt, nicht weiter geändert, wie in M3.

### Mission 2-1 – Passfuß, Ergebnis der Prüfung (0.70.0) [HYPOTHESE]

Erste Mission des Eisengipfels (D-370, D-371). Das Labor spielt sie nach Region 1 mit drei Sternen.
Die Serpentine legt die Hangstücke drei Felder auseinander, so dass ein Blitzturm zwei davon trifft.
Erste Fassung mit der Wellenmischung von M7: Blitz allein gewann, der Menschenbot gewann 92 %. Was
geholfen hat: viele Flitzer und Plünderer in **lockeren Reihen** (Abstand ×1,5 gegenüber M5a), denn
der Kettenblitz springt nur zu Nachbarn in 1,3 Feldern; die Mischung trifft einzeln und verliert
dadurch nichts. Startgold 230.

| Bauweise | Zwerge | Elfen |
|---|---|---|
| Nur Blitz | 0,94 (verliert) | 0,90 (verliert) |
| beste Mischung | 1,23 | 1,20 |
| Mittel der besten Bauweise | 1,22 (Kurve 1,30, erlaubt ±0,15) | |
| Menschenbot | 67 % (Ziel 55 %) | |

Ohne jeden Fortschritt (kein Stern, kein Talent, keine Ausrüstung) gewinnt die beste Bauweise noch
(Test `testBestBuildWinsTwoOneWithoutProgress`, Untergrenze 1,02). Warnungen wie in M5a: kein
Zufallslauf gewinnt, frühe Wellen kosten so viel wie der Höhepunkt (die beste Bauweise verliert dort
kein Leben).

### Mission 2-6b – Schmiedeherz, Ergebnis der Prüfung (0.86.1) [HYPOTHESE]

Bekanntes in neuer Mischung (D-435 bis D-439): Stollen im Mittelstück, Moorhexen im Schritt der
Schildträger, Flieger. Die erste Fassung (Wellen aus 2-5b) war mit Hexen unter dem Schild zu schwer
(beste Bauweise 0,81 bis 0,88); die Lebenspunkte wurden in drei Schritten gesenkt, im Finale ×1,95
und ×2,05.

| Bauweise | Zwerge | Elfen |
|---|---|---|
| Nur Blitz | 0,92 (verliert) | 0,94 (verliert) |
| Nur Wachtürme | 0,00 (verliert) | 0,00 (verliert) |
| beste Mischung (Fäulnis mit Falkenhorsten) | 1,20 | 1,31 |
| Mittel der besten Bauweise | 1,26 (Kurve 1,20, erlaubt ±0,15) | |
| Menschenbot | 67 % (Ziel 50 %) | |

Alle fünf Inseln werden in Siegen bebaut, Eingang und Amboss tragen Siege als Schwerpunkt. Die Esse
ist eine Zelle schmaler als zuerst geplant, damit sie den Amboss nicht berührt (`art-check`); der
Menschenbot stieg dadurch von 42 auf 50 %, mit der Mischung „Fäulnis und Falkenhorste“ unter den
Musterbauweisen auf 67 %. Das Rebalancing (0.80.0 ff.) stellt die Region-2-Missionen
später um.

### Mission 2-6a – Eisbruch, Ergebnis der Prüfung (0.80.1) [HYPOTHESE]

Bekanntes in neuer Mischung (D-430 bis D-434): zwei Eingänge, Lawine in Welle 6, Flieger mit
Schildträgern. Startgold 240. Erste Fassung aus den Wellen von 2-5a mit Südeingang ab Welle 3 bestand
das Labor ohne Nachstellen.

| Bauweise | Zwerge | Elfen |
|---|---|---|
| Nur Blitz | 0,92 (verliert) | 0,95 (verliert) |
| Nur Wachtürme | 0,50 (verliert) | 0,52 (verliert) |
| beste Mischung (Gewitterkronen mit Fäulnis) | 1,31 | 1,32 |
| Mittel der besten Bauweise | 1,31 (Kurve 1,20, erlaubt ±0,15) | |
| Menschenbot | 67 % (Ziel 50 %) | |

Alle sechs Inseln werden in Siegen bebaut, jeder der vier Wege hat in Siegen einen Turm in Reichweite.
Warnungen: nur der Eisbruch trägt Siege als Schwerpunkt (Ziel 2), weil er oben und unten sieht; kein
Zufallslauf gewinnt (wie 2-1, 2-4, 2-5a, 2-5b).

### Mission 2-5b – Tiefenhalle, Ergebnis der Prüfung (0.72.1) [HYPOTHESE]

Erste Mission mit dem Stollen (D-420 bis D-429). Der Weg liegt von Strecke 3 bis 11,5 im Berg; dort
ist kein Gegner zu treffen. Startgold 240, Flieger auf eigener Linie über dem Berg. Erste Fassung zu
leicht (Reserve 1,84, Blitz allein gewann): Leben ×1,5, frühe Wellen noch einmal angehoben, danach
Wellen 1 bis 10 und Spitze ×0,92. Tunnel später von Strecke 5 auf 3 vorgezogen, damit die Strecke
im Berg spürbar lang ist (D-429).

| Bauweise | Zwerge | Elfen |
|---|---|---|
| Nur Blitz | 0,77 (verliert) | 0,80 (verliert) |
| Nur Wachtürme | verliert | verliert |
| beste Mischung | 1,29 | 1,34 |
| Mittel der besten Bauweise | 1,31 (Kurve 1,22, erlaubt ±0,15) | |
| Menschenbot | 42 % (Ziel 50 %) | |

Gemessen (D-429): Drei Wachtürme, die nur den Berg sehen, erlegen in vier Wellen keinen Läufer;
dieselben drei an Mundloch und Biegung erlegen welche. Alle fünf Inseln werden in Siegen bebaut,
Torweg und Biegung tragen Siege als Schwerpunkt. Warnungen: Menschenbot 42 % (unter dem Ziel, weil
er auch am Eingang baut, das ist die Lektion), kein Zufallslauf gewinnt (wie 2-1, 2-4, 2-5a).

### Mission 2-5a – Gletscherweg, Ergebnis der Prüfung (0.72.0) [HYPOTHESE]

Erste Mission mit der Lawine (D-410 bis D-419). Bis Welle 6 laufen Bodengegner den kurzen Weg übers
Eisfeld, ab Welle 7 den Umweg unter dem Hang. Startgold 240, Flieger auf eigener Linie.

| Bauweise | Zwerge | Elfen |
|---|---|---|
| Nur Blitz | 0,81 (verliert) | 0,86 (verliert) |
| Nur Wachtürme | verliert (Welle 6) | verliert (Welle 6) |
| beste Mischung | 1,20 | 1,27 |
| Mittel der besten Bauweise | 1,23 (Kurve 1,22, erlaubt ±0,15) | |
| Menschenbot | 58 % (Ziel 50 %) | |

Gemessen (D-419): Sechs Wachtürme nur am kurzen Weg treffen nach der Lawine 0 Bodengegner, dieselben
Türme an Gabel und Tor 7. Die Warnung „vor der Spitze so teuer wie der Höhepunkt“ bleibt mit Absicht:
Menschenbots, die nur für den kurzen Weg gebaut haben, verlieren direkt nach der Lawine in Welle 7
und 8; das ist die Lektion der Mission, kein Fehler der Kurve. Weitere Warnungen: kein Zufallslauf
gewinnt (wie 2-1 und 2-4), nur die Gabelinsel trägt Siege als Schwerpunkt, weil sie beide Äste sieht.

### Mission 2-4 – Runentor, Ergebnis der Prüfung (0.71.0) [HYPOTHESE]

Erste Mission mit dem Schildträger (D-395, D-398). Der Träger geht ab Welle 3 vorn, Plünderer
1,5 s dahinter in seiner Deckung. Erste Fassung mit einer Klippe am Wegende: Blitz allein gewann,
weil die Kolonne dicht lief. Was geholfen hat: Klippe raus, lange Gerade mit Inseln beidseits,
Plünderer und Flitzer in lockeren Reihen (Abstand ×1,3). Startgold 240.

| Bauweise | Zwerge | Elfen |
|---|---|---|
| Nur Blitz | 0,96 (verliert) | 0,96 (verliert) |
| Nur Wachtürme | 0,55 | 0,57 |
| beste Mischung | 1,30 | 1,27 |
| Mittel der besten Bauweise | 1,28 (Kurve 1,24, erlaubt ±0,15) | |
| Menschenbot | 67 % (Ziel 50 %) | |

Gemessen: Ob alle Türme frontal am Ende oder seitlich stehen, unterscheidet die Bots kaum, weil
Türme mit Ziel „erster“ den Träger meist schon von hinten treffen. Der Kerntest prüft darum, dass
der Schild die Mission spürbar schwerer macht (Reserve ohne Schild mehr als 0,05 über der mit).
Die Plünderer (1,0 Felder je Sekunde) überholen den Träger (0,7) nach wenigen Feldern; am Torfeld gilt Ziel „erster“ dann ihnen, und der Schild bekommt dort nichts ab (Kernsimulation: 0 Abpraller mit drei Wachtürmen am Torfeld, 7 am Eingang). Warnung wie in 2-1: kein Zufallslauf gewinnt.

### Moorhexe und Pilzbalg in M6a, M6b und M7, Ergebnis der Prüfung (0.42.0) [HYPOTHESE]

Regeln D-175, D-176, Einsatz D-177 ([Konzept](../konzepte/a-6-heiler-und-teiler.md)).
Werte in den Missionsdateien:

| Gegner | Leben | Tempo | Belohnung | Durchbruch | Besonderes |
|---|---|---|---|---|---|
| Moorhexe | 160 | 0,6 | 10 | 2 | heilt alle 2 s im Umkreis 1 um 6 % |
| Pilzbalg | 150 | 0,7 | 4 | 2 | zerfällt in 3 Sporlinge, Abstand 0,35 |
| Sporling | 34 (× Wellenstärke des Balgs) | 2,0 | 2 | 1 | – |

**M6a** bekommt Hexen ab Welle 2 (eine, leicht), dann zwei bis vier hinter den Wänden;
Welle 4 bis 10 sind dafür 5 bis 10 % leichter. **M6b** bekommt Pilzbälge ab Welle 2 (drei),
dafür weniger Panzerbestien. **M7** zeigt in Welle 2 eine Hexe und einen Balg, danach
kommen beide je dreimal einzeln oder gemischt.

Was die Prüfung zeigt: Die Heilung trifft viele kleine Treffer. In M6a fällt „Salven mit
Moorherz“ von 1,19 auf 0,55, „Fäulnis mit Falkenhorsten“ verliert kaum (Test
`healingPunishesSmallHits`). Der Zerfall kostet die Mischungen in M6b nur etwa 0,02,
weil Blitz und Salve die Sporlinge mitnehmen; ohne Gruppenschaden kommen sie durch.

Labor, Stufe pr:

| Mission | Zwerge | Elfen | Menschenbot |
|---|---|---|---|
| M6a | Gewitterkronen mit Fäulnis 1,38 vor Mix mit freier Wahl 1,23 (0,14) | Gewitterkronen mit Fäulnis 1,45 vor Mix mit freier Wahl 1,23 (0,22) | 83 % (Ziel 45 %) |
| M6b | Gewitterkronen mit Fäulnis 1,24 vor Mix mit Ruinen-Spezialisierungen 1,14 (0,10) | Gewitterkronen mit Fäulnis 1,27 vor Fäulnis mit Falkenhorsten 1,16 (0,12) | 50 % (Ziel 45 %) |
| M7 | Fäulnis mit Falkenhorsten 1,43 vor Gewitterkronen mit Fäulnis 1,40 (0,03) | Gewitterkronen mit Fäulnis 1,77 vor Fäulnis mit Falkenhorsten 1,44 (0,33) | 42 % (Ziel 40 %) |

**Offen:** Elfen liegen in M7 mit 0,33 knapp unter der Grenze 0,35. Mehr Hexen in M7
schieben sie darüber, weil die Heilung Fäulnis mit Falkenhorsten stärker trifft als die
Gewitterkrone. Wird mit A-8 (Zielkurve) wieder angesehen.

### Mission 7 – der Moorkönig, Ergebnis der Prüfung (0.28.0) [HYPOTHESE]

Werte in `mission-07.json`: Startgold 290, zehn Wellen, Flitzer und Panzerbestien
gemischt (Lebenspunkte ×0,74 gegenüber M6), alle sechs Spezialisierungen wie M6. Der
Moorkönig hat 4000 Leben, Tempo 0,35, Rüstung 14 (Mindestanteil 0,3), Verlangsamung
halb, Schild bei der Hälfte für 10 s, ruft alle 1,5 s acht Flitzer mit vollem Leben.
Er kommt in der letzten Welle, mit 20 Flitzern und 8 Panzerbestien hinter sich.

Abgestimmt in dieser Reihenfolge: Erst verloren auch gute Mischungen früh, dann gewannen
reine Falkenhorste und reiner Einzelschaden. Weniger Leben der Wellen, mehr Startgold,
mehr Rüstung am König und mehr Gerufene in kürzerem Takt trennen beides.

Ohne Volk (`MissionSevenTests`, Reserve): freie Wahl 1,29, Ruinen-Mischung 1,34, Fäulnis
mit Falkenhorsten 1,43, Gewitterkronen mit Fäulnis 1,39 gewinnen. „Nur Einzelschaden“
(0,92, König bis auf 24 % herunter) und „Nur Gruppenschaden“ (0,52, König nie unter den
Schild) verlieren am Boss, ebenso alle Monokulturen und die Sumpf-Mischung (0,90).

Labor, Stufe pr:

| Mission | Zwerge | Elfen | Menschenbot |
|---|---|---|---|
| M7 | Mix mit Ruinen-Spezialisierungen 1,48 vor Fäulnis mit Falkenhorsten 1,42 (0,07) | Gewitterkronen mit Fäulnis 1,81 vor Fäulnis mit Falkenhorsten 1,50 (0,30) | 42 % (Ziel 40 %) |

**Offen für den Spieltest:** Ob sich der Schild wie ein Auftritt anfühlt oder wie eine
Pause, und ob zehn Sekunden zu lang sind. Elfen liegen mit 0,30 nahe an der Grenze 0,35.
Der Zufallsbot gewinnt nie (Warnung, wie M4, M5b und M6b).

### Mission 6a und 6b – Wahl zwischen zwei Spezialisierungen, Ergebnis der Prüfung (0.27.0) [HYPOTHESE]

Werte in `mission-06a.json` (Sumpfpfad II, Flitzer vorn) und `mission-06b.json` (Ruinen
II, Panzerbestien vorn). Startgold 240, Wege vom Grafik-Thread, je zehn Wellen. Jeder
Turm bietet beide Spezialisierungen (D-079): Salve 35, Falkenhorst 45, Gewitterkrone 55
(drei Sprünge mehr, Sprungweite ×1,4), Funkensäule 50, Moorherz 45, Fäulnis 40;
Aufwertung des Blitzturms 75, Lebenspunkte ×0,95 gegenüber dem ersten Entwurf.

**Gewitterkrone ohne Sporen-Vorteil (S16).** Mit `keepsDamageOnSlowed` lag „Gewitterkronen
mit Fäulnis“ 0,4 bis 0,68 vor jeder anderen Bauweise, über der Dominanzgrenze 0,35. Teurere
Kronen oder schwächere Fäulnis halfen nicht; ohne den Vorteil liegt sie im Feld.

Labor, Stufe pr (beste Bauweise gegen die zweitbeste, je Volk):

| Mission | Zwerge | Elfen | Menschenbot |
|---|---|---|---|
| M6a | Gewitterkronen mit Fäulnis 1,38 vor Salven mit Moorherz 1,25 (0,13) | 1,50 vor Mix mit Sumpf-Spezialisierungen 1,20 (0,29) | 83 % |
| M6b | Gewitterkronen mit Fäulnis 1,28 vor Fäulnis mit Falkenhorsten 1,19 (0,09) | 1,33 vor 1,21 (0,12) | 50 % |

Ohne Volk (`MissionSixTests`): In M6a liegt die Sumpf-Mischung (1,13) vor der Ruinen-Mischung
(1,03), in M6b umgekehrt (1,12 gegen 1,03); die passende Wahl liegt vor der Mischung nur
mit Stufe 2. Alle Monokulturen verlieren, auch spezialisiert. In M6b verlieren „Mix mit
Aufwertung“ und „Salven mit Moorherz“; der Zufallsbot gewinnt dort nie (Warnung, wie M4
und M5b).

**Offen für den Spieltest:** Gewitterkronen mit Fäulnis bleibt die stärkste Kombination,
jetzt unter der Grenze. Elfen liegen in M6a mit 0,29 nahe daran. Ob die Wahl sich wie
eine Wahl anfühlt, zeigt erst das Spielen.

### Mission 5b – Ruinen, Ergebnis der Prüfung (0.26.0) [HYPOTHESE]

Werte in `mission-05b.json`. Grundlage Mission 4, Startgold 240, Weg vom Grafik-Thread
(Becken). Zehn Wellen, in jeder Panzerbestien, eine reine Panzerwelle, mehr als doppelt
so viele Panzerbestien wie in M5a; Lebenspunkte ×0,85 bis ×1,9. Spezialisierungen:
Falkenhorst 45 Gold (Reichweite ×1,3, Schaden ×2,5, Takt ×1,5), Funkensäule 50 (Schaden
×1,8, Takt ×1,25, drei Sprünge weniger), Fäulnis 40 (verwundbar ×1,4 für die Dauer der
Verlangsamung).

Labor, Stufe pr:

| Bauweise | Zwerge | Elfen |
|---|---|---|
| Funkensäulen mit Fäulnis | 1,40 | 1,41 |
| Fäulnis mit Falkenhorsten | 1,27 | 1,48 |
| Mix mit Spezialisierung (Vorführung) | 1,25 | 1,37 |
| Mix mit Aufwertung | 1,11 | 1,14 |
| Mix mit Bank und Spezialisierung | 0,92 (verliert) | 0,97 (verliert) |
| Nur Blitz, spezialisiert | 0,94 | 0,92 |
| Falkenhorste | 0,91 | 0,91 |
| Nur Blitz | 0,86 | 0,88 |
| Nur Wachtürme | 0,54 | 0,54 |

Menschenbot gewinnt 92 %, alle Monokulturen verlieren, Abstand der besten Bauweise 0,12
(Zwerge) und 0,08 (Elfen). Ohne Volk (`MissionFiveBTests`): Spezialisieren hebt die
Mischung um 0,19; ohne Fäulnis sinkt „Fäulnis mit Falkenhorsten“ von 1,25 auf 1,05, ohne
Falkenhorst auf 1,07; Falkenhorste liegen 0,37 vor „Nur Wachtürme“.

**Offen für den Spieltest:**
- Die **Funkensäule** ist schwer abzustimmen. Stärker (Schaden ×1,7 bis ×2 ohne
  langsameren Takt) gewinnt der reine Blitz allein, schwächer lohnt sie nur im reinen Blitz.
  In der Mischung kostet sie die Kette; dort ist sie gerade neutral.
- Die **Bank** lohnt in den Ruinen nicht: Frühe Panzerbestien bestrafen das Sparen. Darum
  führt der Mitspieler hier „Mix mit Spezialisierung“ vor, nicht die Mischung mit Bank.
- **Elfen** passen zur Fäulnis: Ihre Sporentürme reichen weiter, die Mischung gewinnt
  +0,16 Reserve (sonst höchstens 0,1). Unter der Dominanzgrenze, im Test mit 0,2 begrenzt.
- Menschenbot 92 % wie die erste, zu leichte Fassung von M5a. Härter (Lebenspunkte) ließe
  „Mix mit Aufwertung“ verlieren; erst der Spieltest zeigt, ob M5b zu leicht ist.

### Mission 5a – Spezialisierungen, Ergebnis der Prüfung (0.25.0) [HYPOTHESE]

Werte in `mission-05a.json`. Grundlage Mission 4 (Türme, Aufwertung, Bank, Bonus,
Fähigkeit, gepanzerte Panzerbestie), Startgold 220, Flitzer 2,6 Felder je Sekunde,
Weg vom Grafik-Thread. Zehn Wellen, mehr als die Hälfte aller Gegner Flitzer, eine
reine Flitzerwelle; Lebenspunkte ×1,1 bis ×2,47. Spezialisierungen: Salve 35 Gold
(zwei Ziele), Gewitterkrone 45 (zwei Sprünge mehr, Sprungweite ×1,4, kein Abfall auf
verlangsamten Zielen), Moorherz 45 (Kreis ×1,2, Verlangsamung ×0,6, Dauer ×1,5).

Labor, Stufe pr (gieriger Bot, erstes Spielen, je Volk):

| Bauweise | Zwerge | Elfen |
|---|---|---|
| Gewitterkronen mit Sporen | 1,57 | 1,71 |
| Mix mit Spezialisierung | 1,42 | 1,37 |
| Mix mit Aufwertung | 1,19 | 1,20 |
| Mix mit Bank und Spezialisierung (Vorführung) | 1,03 | – |
| Nur Blitz, spezialisiert | 1,04 (verliert beim ersten Spielen) | – |
| Salven | 0,92 | – |
| Nur Blitz | 0,94 | – |
| Nur Wachtürme | 0,76 | – |

Menschenbot gewinnt 75 % (Ziel S10 für M4: ≥ 50 %), alle Monokulturen verlieren,
der Abstand der besten Bauweise liegt bei den Elfen mit 0,34 knapp unter der Grenze
0,35. Ohne Volk (`MissionFiveATests`): Spezialisieren hebt die Mischung um mehr als
0,1, ohne Gewitterkrone sinkt die Kombination, Salven liegen vor „Nur Wachtürme“ und
gekrönter Blitz vor „Nur Blitz“. **Offen:** Das Moorherz zeigt seinen Wert nur mit
der Verlangsamung der Elfen; ohne Volk entscheidet in der Kombination die Panzerbestie.
Ob es sich lohnt anfühlt, klärt der Spieltest. Erste Fassung mit gerader Strecke und
billigeren Spezialisierungen war zu leicht (Menschenbot 92 %).

**Nachgestimmt in 0.27.0 (D-079, S16):** Die Gewitterkrone verliert den Sporen-Vorteil
und kostet dafür 30 statt 45 Gold, springt drei- statt zweimal zusätzlich, Sprungweite
×1,5. Labor: „Gewitterkronen mit Sporen“ 1,46 (Zwerge) und 1,52 (Elfen) vor „Mix mit
Spezialisierung“ 1,36, Abstand 0,10 und 0,16 statt 0,34; Menschenbot 75 %. Ohne Volk
trägt die Krone die Kombination weiter (1,35, ohne Krone 1,20).

## Balance-Labor: erster Lauf (P2-6b, 03.11.2026)

Gerechnet mit `oddlings-balance --stufe pr` (164 Läufe, Zwerge und Elfen, je Mission
mit dem, was ein Spieler beim ersten Versuch hat, D-071). Zielwerte vorläufig (D-073).

| Befund | Messung | Stand |
|---|---|---|
| Blitz-Monokultur, Mission 2 | gewinnt bei Zwergen und Elfen, ohne Volk Reserve 1,18 | gegen D-071, bekannt, Karte offen |
| Blitz-Monokultur, Mission 3 | gewinnt mit Volk und Talent (bis 1,14), ohne Volk 0,96 | gegen D-071, bekannt, Karte offen |
| Dominanz Mission 1, Elfen | Blitz + Sporen 0,49 vor der zweitbesten (Grenze 0,35) | bekannt |
| Menschenbot | M1 100 %, M2 92 %, M3 100 %, M4 92 % | über allen Zielen „Steigend“, eher zu leicht |
| Zufallsbot | gewinnt Mission 3 (Zwerge) und 4 nie | Warnung |
| Invarianten | keine Verletzung | ok |

**Behoben in 0.23.0** (P2-11, D-075): Blitz allein verliert jetzt in M2 (0,92 bis 0,94) und
M3 (0,88 bis 0,91) beim ersten Spielen; der Menschenbot gewinnt M2 noch 75 %, M3 92 %.
`BalanceTests.monocultureLosesOnEveryFirstPlay` hält es für jede Mission fest.

Die `BalanceTests` sahen die Blitz-Monokultur in M2 und M3 nicht: Sie rechnen dort
ohne Volk und Talente oder nur mit einzelnen Bauweisen. Der Bericht jeder CI-Stufe
liegt im Artefakt `balance-labor`.

### Bonus für frühes Rufen (D-009, E8)


Gehört zur selben Wirtschaftsrunde und wird mit der Bank zusammen gerechnet:
Wer die nächste Welle früher ruft, bekommt einen kleinen Goldbetrag je
eingesparter Sekunde. Klein genug, dass Abwarten nie ein Fehler ist.
Umgesetzt ab Mission 2 als `mission.earlyCallBonus` (0,5 Gold je Sekunde,
abgerundet); Mission 1 hat keinen, damit der Spieltest WP-15 unverändert läuft.

## Koop-Ressourcen [HYPOTHESE]

Persönliches Gold, gemeinsame Teamressource, Kampagnenfortschritt. Nicht vor
einer Koop-Phase präzisieren.
