# Konzept T: Taktik statt Masse (Rebalancing)

Status: Grundsätze **[ENTSCHIEDEN]** (D-440 bis D-442, Steffen 08.12.2026, Karten S50 bis S52), Zahlen **[HYPOTHESE]** bis zum Labor ·
Stand 08.12.2026, Version 0.71.0 · Thread „Spiel taktischer neu ausbalancieren“ ·
D-Block D-440..469, Versionen ab 0.80.0.

Grundlage: [02 Kampf und Türme](../game-design/02-combat-and-towers.md),
[04 Balance](../game-design/04-economy-and-balance.md), [Gesamtbild](gamedesign-gesamtbild.md)
(D-146 Kurve), [Balance-Labor](p2-6b-balance-labor.md), [Marktanalyse](../game-design/market-analysis.md)
Abschnitt 7 und Positionierung („Oddlings lebt von Lesbarkeit und wenigen, klaren Türmen, BTD6 von Masse“).

## 1 Anlass

Steffen, 08.12.2026: Die Balance ist schon sehr gut. Aber in späten Wellen wird es eine Masse,
die nur noch ein Klumpen aus Gegnern ist. Er will weniger Gegner, dafür mehr Taktik: Türme
sollen spezieller sein und nach dem Schere-Stein-Papier-Prinzip gegen bestimmte Gegner stark
oder schwach sein. Gegen Flieger sollen nicht alle Türme greifen.

**Leitplanke:** gezielt umbauen, nicht alles umwerfen. Die Schwierigkeitskurve (D-146), die
Missionstests als Untergrenze, die Regel „jede Monokultur verliert beim ersten Spielen“ (D-071)
und das Gefühl einer Mission bleiben. Was sich ändert, ist *warum* man gewinnt.

## 2 Befund (gemessen, nicht geschätzt)

Messung am 08.12.2026 auf `main` (0.71.0): jede Mission mit ihrer Vorführ-Bauweise
(`demoStrategy`), gieriger Bot, Zwerge, Seed 1. Schaden je Turm und Gegnerart aus den
Treffern jedes Ticks. Werkzeug: Wegwerftest auf Basis von `LabBot` (kommt in T-1 ins Labor).

| Mission | Gegner gesamt | Finale | höchstens gleichzeitig | im Mittel | Anteil Blitzturm am Schaden | Blitz gegen Panzerbestie |
|---|---|---|---|---|---|---|
| M1 | 218 | 53 | 43 | 12 | 42 % | 7 % |
| M2 | 291 | 74 | 66 | 16 | 46 % | 11 % |
| M3 | 321 | 81 | 61 | 13 | 61 % | 16 % |
| M4 (Rüstung!) | 292 | 83 | 52 | 10 | 67 % | 27 % |
| M5a | 369 | 80 | 65 | 19 | 60 % | 13 % |
| M5b | 271 | 68 | 45 | 9 | 68 % | **40 %** |
| M6a | 429 | 91 | 61 | 18 | 59 % | 21 % |
| M6b | 367 | 45 | 39 | 18 | 57 % | 33 % |
| M7 | 416 | 48 | 58 | 16 | 53 % | 28 % |
| 2-1 | 389 | 71 | 41 | 14 | 71 % | 9 % |
| 2-2 | 423 | 81 | 47 | 14 | 64 % | 7 % |
| 2-3 | 487 | 79 | 46 | 11 | 56 % | 5 % |
| 2-4 | 378 | 80 | 40 | 11 | 54 % | 2 % |

Finale: 2,4 bis 3,5 Gegner je Sekunde aus dem Tor. Sporenturm: 1 bis 5 % des Schadens.

**Drei Befunde:**

1. **Masse.** Bis zu 66 Gegner gleichzeitig auf einem 12×12-Brett. Lesbar ist das nicht, und
   Rollen (Heiler hinten, Schild vorn) gehen im Klumpen unter.
2. **Der Blitz ist ein Alleskönner.** Er macht in fast jeder Mission mehr als die Hälfte des
   Schadens, auch gegen die gepanzerte Panzerbestie, gegen die der Wachturm gedacht war. Der
   Grund ist die Masse: Eine Kette mit vier Sprüngen lohnt sich immer, wenn alles dicht läuft.
3. **Kein Konter ist nötig.** Die beste Mischung ist überall fast dieselbe (viel Wache, viel
   Blitz, etwas Sporen). Welche Gegner kommen, ändert die Bauweise kaum.

Daraus folgt: Weniger Gegner allein machen den Blitz schwächer, aber nicht taktischer. Es
braucht beides, Trupps statt Masse **und** klare Stärken und Schwächen.

## 3 Zielbild in einem Satz

> Jede Welle ist eine kleine Aufgabe aus zwei bis vier Trupps, und wer liest, wer kommt, und
> den passenden Turm stellt, gewinnt mit weniger Gold.

## 4 Baustein A: Trupps statt Masse

| Regel | heute | Ziel [VORSCHLAG] |
|---|---|---|
| Gegner im Finale | 45 bis 91 | **höchstens 40** (Region 2: 45) |
| Gegner je Mission | 218 bis 487 | etwa die Hälfte |
| gleichzeitig auf dem Brett | bis 66 | **höchstens 25** (Labor-Grenze) |
| Takt aus dem Tor | bis 3,5 je s | höchstens 1,5 je s innerhalb eines Trupps |
| Aufbau einer Welle | lange Ketten je Gegnerart | **2 bis 4 Trupps** mit Rolle (z. B. „Panzerzug, Hexe dahinter“, „Flitzerrudel“), dazwischen mindestens 4 s Luft |

**Ausgleich, damit die Kurve hält:** Das Leben je Gegner steigt über `hpScale` der Welle, die
Belohnung je Gegner steigt so, dass das Gold einer Mission gleich bleibt. Kein Gegner bekommt
neue Grundwerte; nur Wellenzahlen und Belohnung ändern sich. Leichter wird es nicht: Die
Reserven der besten Bauweise bleiben in der Spanne von D-146 (Labor-Prüfung `difficultyCurve`).

Nebenwirkung, gewollt: Der Kettenblitz verliert mit weniger Gegnern von selbst an Wert, und
die Leistung auf älteren iPhones (S4, L-1) wird besser.

## 5 Baustein B: Konter (Schere, Stein, Papier)

Jeder Turm bekommt eine klare Rolle. Stärke und Schwäche wirken als Faktor auf den Schaden
gegen eine Gegnerart, vor Rüstung und Schild. „Stark“ und „schwach“ heißen dabei immer
dasselbe (Stufe nach D-441), damit der Spieler zwei Wörter lernt, nicht eine Tabelle.

**Rollen:**

| Turm | Rolle | stark gegen | schwach gegen |
|---|---|---|---|
| **Wachturm** (Geschoss) | Einzelziel, präzise, Luftabwehr | Flitzer, Schattenflieger, Moorhexe (Zielwahl „stärkster“) | Panzerbestie (Rüstung, bleibt), Schildträger von vorn (bleibt) |
| **Blitzturm** (Kette) | Trupps und Schwärme | Sporlinge, Plünderer-Trupps, Moorhexe (die Kette erreicht sie hinter den anderen), hinter den Schild | **immun:** Panzerbestie (leitet ab), Flieger; schwach: Flitzer |
| **Sporenturm** (Bremse) | verlangsamt, macht verwundbar | Flitzer, Sporlinge | **Pilzbalg** (frisst Sporen: keine Bremse), Flieger (nie) |

**Stufen [ENTSCHIEDEN] (D-441, „hart“):** stark ×1,5, schwach ×0,5, **immun ×0**. Immunität ist
eine echte Regel: Ein immuner Gegner nimmt von diesem Turm keinen Schaden, beim Sporenturm auch
keine Bremse. Damit das fair bleibt (Säule 5), gelten zwei Schranken in der Prüfung der
Missionsdateien: Jeder Bodengegner hat **mindestens zwei Kampftürme, die ihn treffen** (Regel
`needsTwoAnswers`; Flieger haben nach D-442 mit Absicht nur die Wachturm-Linie), und eine Immunität ist immer **sichtbar**, bevor der Gegner zum ersten
Mal kommt (Wellenzettel, §7).

**Matrix [HYPOTHESE bis zum Spieltest, in Region 1 gebaut mit 0.81.0]:** ++ stark, o neutral, − schwach, ✕ immun.

| Gegner | Wache | Blitz | Sporen | Konter in einem Wort |
|---|---|---|---|---|
| Plünderer | − | ++ | o | Blitz gegen den dichten Trupp (seit T-2, D-448) |
| Flitzer | ++ | − | ++ (Bremse) | Wache hinter Sporen |
| Panzerbestie | o (Rüstung) | ✕ (Eisenhaut leitet ab) | o | Wache gebündelt, Falkenhorst, Fäulnis |
| Moorhexe | ++ | ++ | o | zuerst töten |
| Pilzbalg | o | o | ✕ (frisst Sporen) | Wache, dann Blitz für die Sporlinge |
| Sporling | ✕ (seit T-2, D-449) | ++ | ++ | Blitz und Sporen |
| Schattenflieger | ++ | ✕ (D-442) | ✕ | Wache, Salve, Klippe |
| Schildträger | o (Schild vorn) | ++ (springt dahinter) | o | Blitz, Seitenschuss |
| Moorkönig | o | o | halbe Bremse (bleibt) | Mischung |

**Spezialisierungen werden zu Kontern geschärft** (Stufe 3, eine Wahl je Turm):

| Turm | Spezialisierung A | Spezialisierung B |
|---|---|---|
| Wache | **Salve**: zwei Ziele, stark gegen Flieger und Flitzer | **Falkenhorst**: schwerer Bolzen, **durchschlägt Rüstung** (Panzerbestie, Boss), schwach gegen Flieger |
| Blitz | **Gewitterkrone**: lange Kette gegen Trupps und Schwärme | **Funkensäule**: kurze, harte Kette gegen Einzelne (Hexe, Schildträger von hinten) |
| Sporen | **Sumpfherz**: starke Bremse gegen Flitzer | **Fäulnis**: macht verwundbar, der Panzerknacker im Verbund |

So entsteht die Entscheidung dort, wo sie schon im Spiel ist: bei der Wahl der Spezialisierung.
Neue Türme kommen keine dazu (Gesamtbild §1: Türme wachsen über Spezialisierungen und später
volkseigene Türme).

## 6 Baustein C: Flieger

**[ENTSCHIEDEN] (D-442, Steffen 08.12.2026): nur die Wachturm-Linie.** Wachturm, Salve und
Falkenhorst treffen Flieger, Blitz- und Sporenturm nie, auch nicht spezialisiert. Innerhalb der
Linie gibt es eine Wahl: die **Salve** ist stark gegen Luft (zwei Ziele, Faktor ×1,5), der
**Falkenhorst** schwach (×0,5, der schwere Bolzen ist zu träge). Die Klippe (D-384) wird damit
der wichtigste Bauplatz in Region 2.

Folge: Jede Mission mit Fliegern braucht Bauplätze für Wachtürme, von denen aus die Fluglinie
erreichbar ist; die bestehende Prüfung `noAirDefense` (D-362) bleibt und das Labor misst die
Fluglinie wie bisher. Folge für den Frostwyrm (R2-E, Konzept Region 2 Phase 1 „nur Wach- und
Blitzturm treffen“): Text auf „nur die Wachturm-Linie“ umstellen; das stimmt dieser Thread mit
dem Region-2-Thread ab, bevor R2-E gebaut wird.

## 7 Baustein D: Lesbarkeit (ohne die ist Schere-Stein-Papier Raten)

| Ort | Was | Vorbild ohne Kopie |
|---|---|---|
| Wellenzettel (A-2) | Gegnersymbole der nächsten Welle in Trupps; unter jedem ein kleines Turmsymbol „stark“ | KR-Wellenvorschau |
| Tafel am Turm (UI-02) | Zeile „stark gegen“ / „schwach gegen“ mit Gegnersymbolen; beim Spezialisieren der Vergleich | Steffens Wunsch nach Daten (D-130) |
| Treffer | starker Treffer: heller Funke und kräftigerer Klang; schwacher: grauer Abprall wie beim Schild (D-396) | E1, E3 |
| Kampfbilanz | Schaden je Gegnerart am Turm (die Messung aus §2 als Spielerdaten) | UI-02 |
| Neuheit | beim ersten Auftritt eines Gegners zeigt der Zettel seinen Konter ohne Text, nur wenn man zögert (D-076) | P2-8 |

## 8 Architektur

**Regel bleibt in OddlingsCore, Zahlen nur in den Missionsdateien (Regeln 1, 7).**

- `EnemyConfig.towerFactors: [String: Double]?` – Schlüssel ist ein Turm (`watch`,
  `lightning`, `spore`) oder eine Spezialisierung (`volley`, `falconHold`, …); die
  Spezialisierung schlägt den Turm. Fehlt der Eintrag, gilt 1. Nur Nachschlagen, keine
  Iteration über das Wörterbuch in der Simulation (Regel 6).
- Angewendet in `Simulation.strike`: Faktor auf den Treffer **vor** Schild und Rüstung, damit
  „stark“ auch gegen Panzer hilft (Reihenfolge Faktor → Schild → Rüstung → Mal, ergänzt D-394).
  Steinregen und Mauer bleiben neutral (kein Turm).
- Bremse: `towerFactors["spore"] == 0` heißt keine Bremse; die bestehende `slowScale` bleibt
  für Bosse.
- Flieger: `TowerConfig.hitsAir` nur noch am Wachturm; `SpecializationConfig.hitsAir: Bool?`
  kann es je Spezialisierung abweichend setzen (heute nicht genutzt, die Schwäche des
  Falkenhorsts kommt über `towerFactors`).
- Fairness: neue Prüfung `needsTwoAnswers` – jeder Bodengegner einer Welle wird von
  mindestens zwei Kampftürmen getroffen; für Flieger gilt weiter `noAirDefense`.
- Durchschlag: `SpecializationConfig.piercesArmor: Bool?` für den Falkenhorst; der Weg
  `strike(piercesArmor:)` besteht schon für den Steinregen.
- `ConfigValidation`: Faktoren zwischen 0 und 3, Schlüssel nur bekannte Türme und
  Spezialisierungen, Takt je Trupp nicht dichter als die Grenze aus dem Labor.
- Ereignis `enemyDamaged` bekommt `effect: .strong / .weak / .normal` (Darstellung hängt am
  Ereignis, Regel 3), damit Funke und Klang ohne Rechnung in der App kommen.
- `TowerSheet` liefert „stark gegen / schwach gegen“ aus derselben Tabelle; die App rechnet
  nichts selbst.
- Spielstand: Eine angehaltene Mission aus einer älteren Fassung hat einen anderen
  Fingerabdruck und wird wie heute verworfen (`SuspendedBattle.problems(for:)`, P2-2); kein
  neues Schema.

**Labor (`OddlingsLab`)** bekommt drei Prüfungen:

| Prüfung | Regel [HYPOTHESE] |
|---|---|
| `crowd` | höchstens 25 Gegner gleichzeitig mit der besten Bauweise, höchstens 40 (Region 2: 45) im Finale |
| `damageShare` | kein Turm macht in der besten Bauweise mehr als 55 % des Schadens |
| `counterNeeded` | für das Thema jeder Mission (z. B. Panzerbestie in M4, Flieger in 2-2): die beste Mischung **ohne** den Konter verliert oder verliert mindestens 0,15 Reserve |

Dazu schreibt der Bericht die Schadensmatrix je Mission (Tabelle aus §2), damit jede spätere
Änderung sieht, ob ein Turm wieder zum Alleskönner wird.

## 9 Pakete

| Paket | Version | Inhalt | Abhängig |
|---|---|---|---|
| **T-1 Regel und Messung** | 0.80.0 | `towerFactors`, `hitsAir`/`piercesArmor` je Spezialisierung, Ereigniswirkung, Validierung, Labor-Messung und Prüfungen (erst als Bericht, noch keine Schranke). Alle Faktoren 1 → kein Spielunterschied | Karten D-440..442 |
| **T-2 Region 1** | 0.81.0 | M1 bis M7, N1, N2: Trupps, Faktoren, Spezialisierungen geschärft, Labor-Schranken scharf, Kurve D-146 nachgemessen | T-1 |
| **T-3 Lesbarkeit** | 0.82.0 | Wellenzettel mit Kontern, Tafel „stark/schwach“, Funke und Klang, Kampfbilanz je Gegnerart | T-1, mit T-2 ausgeliefert, wenn möglich |
| **T-4 Region 2** | 0.83.0 | 2-1 bis 2-4 und was R2-D bis dahin gebaut hat: Trupps, Fliegerregel; Frostwyrm-Text angepasst | T-2, nach R2-D, abgestimmt mit dem Region-2-Thread |

**Parallelität:** Der Region-2-Thread baut gerade 0.72.x (Lawine, Stollen) in den Dateien
`mission-2-*.json`. T-1 berührt nur Code und keine Missionsdatei; T-2 nur Region 1; T-4 kommt
erst nach R2-D. So gibt es keine gleichzeitigen Änderungen an derselben Missionsdatei.

## 9a Stand nach T-2 (0.81.0, gemessen)

Region 1 (M1 bis M7, N1, N2) spielt mit den Konter-Werten. Gemessen mit dem Balance-Labor
(`--stufe pr`, Zwerge und Elfen, erstes Spielen mit Rang und Ausrüstung):

| | vorher (0.72.0) | nachher (0.81.0) |
|---|---|---|
| Gegner je Mission (M1 bis M7) | 218 bis 429 | 109 bis 173 |
| höchstens gleichzeitig (beste Bauweise) | bis 66 | 19 bis 28, M7-Finale bis 46 (Ruf des Königs) |
| Monokultur gewinnt | Wache in M1, M2, M4, N1 | keine |
| rote Labor-Befunde | 2 bekannte (M1 Elfen) | keine |
| Schwierigkeitskurve D-146 | | alle Missionen innerhalb 0,15 |

Was dafür nötig war, über das Konzept hinaus:

- **Zielregel (D-446):** Ohne sie schossen Blitztürme auf immune Panzerbestien und ließen die
  Plünderer durch; die harte Immunität kostete dadurch mehr als gewollt.
- **Dichte Plünderer-Trupps (D-448):** Plünderer laufen im Abstand 0,45 s. Erst dadurch lohnt
  der Blitz gegen sie, und die reine Wache verliert.
- **Bauweisen „Mix nach Kontern“ (D-448)** in M4 bis M7 und N1. Die alten Mischungen stellen zu
  wenige Wachtürme gegen die Panzerbestie und verlieren jetzt; das ist gewollt.
- **Sporlinge immun gegen Bolzen, mehr Pilzbälge in M7 (D-449):** Sonst gewann reiner Falkenhorst
  Mission 7.
- **Fähigkeit und Volk (D-447):** Ein Wurf in den dichten Trupp bringt mehr als früher; die
  Grenze steigt von 0,1 auf 0,2.

**Offen für den Spieltest und T-3:**

- Der Wachturm trägt in M5b bis M7 70 bis 86 % des Schadens (Grenze 55 %, D-450). Er ist der
  einzige Konter gegen Panzerbestie und Flitzer zugleich. Ob der Blitz dort genug zu tun hat,
  zeigt T-3 mit dem Wellenzettel und das Spiel am Gerät.
- Der Menschenbot gewinnt M4, M6a, M6b und M7 seltener als gewünscht (8 bis 25 %); er baut
  ohne Blick auf die Konter. Genau das soll T-3 lesbar machen.
- Reiner Einzelschaden gewinnt M7 mit Elfen knapp (Reserve 1,01), weit hinter der Mischung.

## 9b Wache entlasten über die Gegner (0.82.1, Karte S53)

Steffen (09.12.2026): Die Werte der Türme bleiben; wenn ein Turm zu stark ist, sollen Gegner und
Umfeld ihn ausbremsen. Ursache der Dominanz war die Mischung der Wellen: In M5b bis M7 stellten
Panzerbestien 37 bis 71 % der Lebenspunkte, und gegen sie ist der Blitz immun.

Umsetzung (D-454): In jeder Welle ab M5b, die nicht nur aus Panzerbestien besteht, wird ein Teil
von ihnen (M5b 30 %, M6a und M6b 40 %, M7 65 %, dort auch die Hälfte der Flitzer) zu
Plünderer-Trupps mit gleichen Lebenspunkten, 1,5 s hinter der Gruppe. Damit es nicht mehr Gegner
werden, sind die Plünderer dort zäher (140 bzw. 180 Leben) und bestehende Trupps entsprechend
kleiner, Beute je Leben gleich. Die Lebenspunkte der Wellen ×0,9 bis ×1,0, damit die Missionen auf
der Kurve D-146 bleiben.

| | 0.81.0 | 0.82.1 |
|---|---|---|
| Anteil Panzerbestie an den Lebenspunkten | M5b 67, M6a 37, M6b 71, M7 51 % | 47, 23, 43, 17 % |
| Schaden der Wache, beste Bauweise | 72 bis 86 % | 56 bis 63 % (M6a Elfen 77 %) |
| Menschenbot M6a, M6b | 25 % | 67 % |
| Menschenbot M7 | 8 % | 0 % (offen, Spieltest) |

Das Umfeld (Gelände, das andere Türme stärkt) bleibt als zweiter Hebel für T-4 und den Spieltest.

## 10 Tests

- **Kern (Simulation):** Faktor 1,5 / 0,5 / 0 auf einen Treffer; Reihenfolge Faktor → Schild →
  Rüstung → Mal; Spezialisierung schlägt Turm; `hitsAir` der Spezialisierung; Pilzbalg ohne
  Bremse; Durchschlag des Falkenhorsts; Ereigniswirkung. Jeder Test einmal rot gesehen.
- **Validierung:** unbekannter Schlüssel, Faktor außerhalb 0..3, zu dichter Trupp.
- **Balance:** bestehende Missionstests (Untergrenze) und `monocultureLosesOnEveryFirstPlay`
  bleiben grün; neu `counterNeededPerMission` und `crowdLimit` je Mission.
- **Labor in der CI:** `damageShare`, `crowd`, `counterNeeded`, `difficultyCurve`.
- **App (`AppTests`) und E2E (XCUITest):** Tafel zeigt „stark gegen“ für den Wachturm;
  Wellenzettel zeigt Trupps; Kontaktabzug je Mission mit der neuen Dichte.

## 11 Risiken

| Risiko | Gegenmittel |
|---|---|
| Missionen fühlen sich leer an | Trupps mit Rolle statt gleichmäßiger Strom; Finale bleibt die Spitze (D-146); Kontaktabzug ansehen |
| Konter wird Raten | Lesbarkeit (T-3) gehört zur Auslieferung, nicht dahinter |
| Zu hart für Gelegenheitsspieler (Immunitäten) | jeder Gegner hat zwei Antworten (`needsTwoAnswers`), Immunität steht vor dem ersten Auftritt im Wellenzettel, Menschenbot-Quoten aus D-073 bleiben |
| Blitz wird nutzlos | `damageShare` hat auch eine Untergrenze (jeder Turm ≥ 15 % in mindestens drei Missionen) |
| Konflikte mit dem Region-2-Thread | Paketschnitt §9, T-4 erst nach R2-D |

## Entscheidungen

| D | Frage | Stand |
|---|---|---|
| D-440 | Wie stark die Gegnerzahl sinkt | [ENTSCHIEDEN] Steffen 08.12.2026 (S50): etwa die Hälfte, Finale ≤ 40 |
| D-441 | Wie stark Stärken und Schwächen wirken | [ENTSCHIEDEN] Steffen 08.12.2026 (S51): hart, stark ×1,5, schwach ×0,5, immun ×0; dazu `needsTwoAnswers` |
| D-442 | Welche Türme Flieger treffen | [ENTSCHIEDEN] Steffen 08.12.2026 (S52): nur die Wachturm-Linie |
| D-443 | Architektur `towerFactors` je Gegner, Faktor vor Schild und Rüstung | [VORSCHLAG] |
| D-444 | Labor-Prüfungen `crowd`, `damageShare`, `counterNeeded` | [VORSCHLAG], seit 0.81.0 als Warnung (D-450) |
| D-446 | Ein Turm zielt nie auf einen Gegner, gegen den er immun ist | [VORSCHLAG], gebaut 0.81.0 |
| D-447 | Grenze für Fähigkeit und Volk 0,2 (M3, M6, M7: 0,3) | [VORSCHLAG], gebaut 0.81.0 |
| D-448 | Werte Region 1: Trupps, Belohnung, „Mix nach Kontern“, Falkenhorst durchschlägt Rüstung | [VORSCHLAG], gebaut 0.81.0 |
| D-449 | Sporlinge immun gegen Bolzen, mehr Pilzbälge in M7 | [VORSCHLAG], gebaut 0.81.0 |
| D-450 | `crowd` und `damageShare` als Warnung | [VORSCHLAG], gebaut 0.81.0 |
| D-445 | Paketschnitt T-1 bis T-4, Region 2 erst nach R2-D | [VORSCHLAG] |
