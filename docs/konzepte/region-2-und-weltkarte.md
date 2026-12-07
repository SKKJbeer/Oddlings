# Konzept: Regionen, Region 2 „Eisengipfel“ und die Weltkarte

Status: **[ENTSCHIEDEN]** in den Kernfragen (Karten S46 bis S49, Steffen 06.12.2026), Rest [VORSCHLAG] · Stand 06.12.2026, nach Version 0.64.2 ·
Thread „Region 2 und Weltkarte konzipieren“ · Entscheidungen D-340 bis D-369 · Versionen ab 0.68.0
Bilder: [art/konzept/region-2](../../art/konzept/region-2/ENTSTEHUNG.md) (Weltkarte gemalt, Stimmungsbild Pass) ·
Klick-Entwurf der Kamerafahrt: <https://claude.ai/artifact/2A2cUNLdyqVnXbddFVD3rw>

Grundlage: [Gesamtbild](gamedesign-gesamtbild.md) (Kampagne in drei Regionen, Kurve D-146),
[05 Kampagne](../game-design/05-campaign-and-progression.md) (D-027: Region 2 „Eisengipfel“ mit
Schattenflieger), [06 Monetarisierung](../game-design/06-monetization.md) (D-015),
[Marktanalyse](../game-design/market-analysis.md) (Abschnitte 3, 5, 7), [Leveldesign](aaa-leveldesign.md)
(Gegnerrollen, Wellenbogen), Heldensystem (`heroes.json`, seit 05.12.2026).

Steffens Auftrag (06.12.2026): „Ich will eine 2. Region. Mache mir ein Konzept, was für Regionen und
Gegner wir haben. Ich will auch eine volle große Landkarte, wo man reinzoomt und in die Regionen
reinspringt. Das soll richtig cool sein und den Haben-Effekt haben. Wenn man eine Region anklickt,
kommt man in die Regionskarte.“

Das Dokument hat drei Teile: (1) die ganze Welt mit allen Regionen, Gegnern, Bossen und der
Schwierigkeit über die Regionen, (2) Region 2 im Detail, (3) die Weltkarte mit der Kamerafahrt.
Teil 4 nennt Reihenfolge, Pakete, Architektur und Tests.

---

## 1 Die Welt

### 1.1 Regeln für jede Region

Aus D-027 und dem Gesamtbild, hier als feste Leitplanken für alle weiteren Regionen:

1. **Ein Thema, das man in einem Satz sagen kann.** Region 1 „lernen, was welcher Turm kann“.
2. **Eine Hauptneuheit bei den Gegnern**, höchstens eine zweite als Nebenrolle. Neue Gegner
   bekommen eine Rolle aus der Rollentabelle (Masse, Tempo, Panzer, Heiler, Teiler, …) und eine
   klare Antwort mit vorhandenen Türmen. Eine Region, die nur mehr Leben bringt, ist keine.
3. **Höchstens zwei neue Geländeregeln**, immer als Vorteil für den, der sie nutzt (D-230).
4. **Eine neue Wegart.** Region 1 hatte Gerade, Schleife, Furt, zwei Eingänge, Kreuzung.
5. **Ein Boss, der die Region zusammenfasst**, nicht einer, der nur viel Leben hat.
6. **Keine neuen Grundtürme je Region.** Neue Möglichkeiten kommen über Spezialisierungen,
   Helden und (in Erweiterungen) volkseigene Türme. So bleiben die Balancetests über alle
   Regionen vergleichbar und kein Spieler muss alte Türme verlernen.
7. **Eigener Ort, eigenes Licht, eigene Musik.** Gleiche Kamera, gleicher Maßstab, gleiche Malweise
   wie Region 1 (D-140 bis D-145). Ein Spieler muss am Standbild sagen können, in welcher Region er ist.
8. **Etwa acht Hauptmissionen plus zwei Nebenmissionen**, mit Gabelung, wie Region 1.

### 1.2 Regionen auf einen Blick

| # | Region | Thema | Neue Gegner | Gelände | Wegart | Boss | Stand |
|---|---|---|---|---|---|---|---|
| 1 | **Flüsterwald** (gratis) | lernen, was welcher Turm kann | Plünderer, Flitzer, Panzerbestie, Moorhexe, Pilzbalg | Anhöhe, Furt | zwei Eingänge, Kreuzung | Moorkönig | gebaut |
| 2 | **Eisengipfel** | Höhe und Luft: Was über den Weg fliegt, fragt nach anderen Türmen | **Schattenflieger** (Flieger), **Schildträger** (Beschützer) | Klippe, Schneewehe | Serpentine, Lawine sperrt einen Weg | **Frostwyrm** (fliegt) | dieses Konzept |
| 3 | **Sturmklamm** | Wege, die sich ändern | **Gräber** (taucht unter), **Sturmrufer** (treibt an) | Windkante, Gewitter | umlegbares Tor, Ebbe und Flut | **Klammkoloss** | Richtung |
| 4 | Glutschlund (Erweiterung) | Feuer und Opfer: Türme kosten Leben | Glutwurm, Aschegeist | Lava, Schlackefeld | brechender Weg | Schmiedeherr | Idee |
| 5 | Mondsee (Erweiterung) | Spiegel: was man im Wasser sieht, kommt zweimal | Spiegelgeist | Spiegelwasser | Inselsprünge | Mondhexe | Idee |

Die Vollversion (D-015) umfasst Region 2 und 3. Region 4 und 5 sind Erweiterungen und bringen
nach D-015 auch ein Volk (Goblins im Glutschlund, Arkanisten am Mondsee, wie in
[03](../game-design/03-races-and-avatar.md#völker) als Idee vermerkt). Sie stehen hier nur, damit die
Weltkarte von Anfang an Platz für sie hat.

### 1.3 Alle Gegner als Rollen

Jeder Gegner bringt eine Frage. Die Antwort ist immer eine Kombination, nie ein einziger Turm.

| Rolle | Gegner | Region | Fordert | Antwort |
|---|---|---|---|---|
| Masse | Plünderer | 1 | Gruppenschaden | Blitzturm |
| Tempo | Flitzer | 1 | Bremsen | Sporenturm |
| Panzer | Panzerbestie | 1 | hoher Einzelschaden | Wachturm II, Falkenhorst, Steinregen |
| Heiler | Moorhexe | 1 | zuerst sie | Zielwahl „Stärkster“, Falkenhorst, Fäulnis |
| Teiler | Pilzbalg, Sporling | 1 | Schaden hinter dem Todesort | Blitzkette, Sporen dahinter |
| **Flieger** | **Schattenflieger** | 2 | Türme, die die Luft erreichen | Wach- und Blitzturm; Sporen wirken nicht; Klippe |
| **Beschützer** | **Schildträger** | 2 | Treffer von der Seite oder von oben | Türme seitlich am Weg, Blitz springt hinter den Schild, Falkenhorst |
| Untertaucher | Gräber | 3 | Abdeckung am Austrittsort | Sporen am Auftauchen, Salve |
| Antreiber | Sturmrufer | 3 | zuerst ihn, sonst wird alles schnell | Falkenhorst, Gewitterkrone |
| Opfer | Glutwurm | 4 | Abstand halten, er sprengt Türme in der Nähe kurz still | Reichweite |
| Doppel | Spiegelgeist | 5 | denselben Gegner zweimal schlagen | Fäulnis, Funkensäule |

Die Heimat-Gegner von Region 1 tauchen in Region 2 mit neuem Kleid auf (Frostplünderer, Eisflitzer:
gleiche Werte, eigenes 3D-Modell in Fell und Raureif). Das ist reine Darstellung über den Ort und
kostet keine Regel. **[VORSCHLAG D-344]**

### 1.4 Die Bosse

| Region | Boss | Phasen | Prüft |
|---|---|---|---|
| 1 | Moorkönig | Marsch, bei halbem Leben Schild und Ruf | Gruppen- und Einzelschaden |
| 2 | **Frostwyrm** | (1) **im Flug**: zieht langsam über die Luftlinie, nur Wach- und Blitzturm treffen, Klippen reichen weiter; (2) bei zwei Dritteln **Eisatem**: vereist angekündigt einen Turm für einige Sekunden, Schattenflieger lösen sich aus seinem Schwarm; (3) bei einem Drittel **landet** er auf dem Weg unter sich und läuft als gepanzerter Bodengegner weiter, Sporen wirken halb | Luftabwehr, dann Einzelschaden am Boden, Türme verteilt statt gebündelt |
| 3 | Klammkoloss | Steinriese aus der Klamm, tritt in jeder Phase durch ein anderes Tor | Bauen für zwei Seiten, Umbauen |
| 4 | Schmiedeherr | heizt Lava auf, Weg bricht | Umbauen unter Druck |
| 5 | Mondhexe | spiegelt sich, der Spiegel heilt sie | Fokus |

**[ENTSCHIEDEN D-343]** Steffen, 06.12.2026, Karte S46: Der Boss von Region 2 fliegt. Damit fasst er
die Hauptneuheit der Region (Luft) zusammen und prüft zum Schluss, ob man auch am Boden bereit ist.
Weil der Frostwyrm der Drache ist, bekommt Region 3 statt des Sturmdrachen einen Boss am Boden, den
Klammkoloss (zwei Drachen hintereinander wären eine Wiederholung). Der Wechsel des Eingangs bleibt
dort die Bossregel.

**„Vereist einen Turm“ ist die erste Regel, die dem Spieler etwas wegnimmt.** Damit sie fair bleibt:
angekündigt (Eisatem sichtbar 1,5 s vorher, Ring am Ziel), kurz, nie derselbe Turm zweimal hintereinander,
nie der einzige Turm im Bereich, Steinregen bricht das Eis. Ohne diese Regeln fliegt die Phase raus.

### 1.5 Schwierigkeit über die Regionen

Maß bleibt die Reserve aus dem Labor (D-073): der größte Faktor auf das Leben aller Gegner, bei dem die
beste Bauweise noch gewinnt, beim ersten Spielen ohne Rang und Ausrüstung (D-071). In Region 1 gilt
der fallende Sägezahn (D-146) von 1,45 auf 1,12.

Über die Regionen setzt sich der Sägezahn eine Stufe tiefer fort: **Jede Region startet etwas
leichter als der Boss davor**, denn sie bringt neue Fragen, und endet schwerer.

| | R1 Anfang | R1 Boss | R2 Anfang | R2 Boss | R3 Anfang | R3 Boss |
|---|---|---|---|---|---|---|
| Reserve Ziel [HYPOTHESE] | 1,45 | 1,12 | 1,30 | 1,08 | 1,25 | 1,05 |

Ab Region 2 rechnet das Labor zusätzlich mit dem Rang und der Ausrüstung, die man nach Region 1
mit zwei Sternen im Schnitt hat (Avatarrang, Ausrüstung bis Stufe II, Held mit Freischaltung bis 18
Sterne). Wer Region 1 mit einem Stern pro Mission durchgezogen hat, muss Region 2 trotzdem schaffen:
Die Zielreserve gilt auch **ohne** diesen Fortschritt mit mindestens 1,02. **[VORSCHLAG D-347]**

Komplexitätsleiter (Dinge, die man im Kopf haben muss, wie im Gesamtbild gezählt): Region 1 endet
bei 24. Region 2 bringt Flieger, Beschützer, Klippe, Schneewehe, Serpentine, Lawine, also sechs, verteilt
auf acht Missionen; nie mehr als zwei neue Dinge in einer Mission, und Mission 2-1 bringt nur eins.

### 1.6 Was Helden, Völker und Sterne in den Regionen tun

- **Helden** (seit 05.12.2026, zehn Helden, freigeschaltet über Sterne bis 27): Heute öffnet Region 1
  allein alle zehn. Mit Region 2 zählen deren Sterne in dieselbe Summe, die späten Helden kommen also
  früher. Vorschlag: Die Freischaltschwellen bleiben, wie sie sind; Region 2 bringt **keinen** neuen
  Helden, aber zwei Helden passen dort erzählerisch hin (Kharvok aus der Tiefenschmiede, Aelion
  „ruft den Sturm aus den Gipfeln“) und bekommen auf der Regionskarte ihren Auftritt. Neue Helden
  mit Erweiterungsregionen. Abzustimmen mit dem Heldensystem, Karte entfällt, solange niemand es ändert.
- **Völker:** keine neuen in der Vollversion, nur in Erweiterungen (D-015, [03](../game-design/03-races-and-avatar.md)).
- **Sterne und Veteran:** je Region eigene Sternsumme auf der Karte; Gesamtsumme auf der Weltkarte.
  Veteran-Stufe für jede Hauptmission wie in Region 1 (D-148).

---

## 2 Region 2 „Eisengipfel“

### 2.1 Ort und Geschichte in drei Sätzen

Hinter dem Flüsterwald steigt das Gebirge an, in dem die Zwerge ihre Tiefenhallen hatten. Seit der
Moorkönig gefallen ist, strömt alles, was er im Sumpf gehalten hat, über den Pass nach Norden, und
über den Gipfeln kreisen Schattenflieger. Der Weg führt vom Passfuß über Schlucht und Mine bis zum
Gletschertor, über dem der Frostwyrm kreist.

Stimmung: kalte blaue Morgenluft, warme Akzente aus Laternen, Schmiedefeuer und Zwergenrunen,
Schnee, der leise fällt. Musik: gleiche Instrumente wie Region 1, tiefere Tonart, Chor für den Boss.

### 2.2 Missionen

```
 2-1 ─ 2-2 ─ 2-3 ─ 2-4 ─┬─ 2-5a Gletscherweg ─ 2-6a ─┬─ 2-7 Frostwyrm
                        └─ 2-5b Tiefenhalle ── 2-6b ─┘
            N3 (ab 6 Sternen der Region)      N4 (ab 15)
```

| Mission | Ort | Neu (kennenlernen) | Prüft (aus der Mission davor) | Wellen |
|---|---|---|---|---|
| **2-1 Passfuß** | Serpentinen am Hang | **Serpentine**: Der Weg kehrt dreimal unter einer Klippe; ein Turm oben sieht drei Kehren | Region 1, alles gemischt | 10 |
| **2-2 Krähenschlucht** | Seilbrücke über eine Schlucht | **Schattenflieger**: fliegen eine eigene, kürzere Linie quer über die Schlucht; Sporen wirken nicht | Serpentine | 10 |
| **2-3 Frostwehr** | Zwergenmauer, verschneit | **Schneewehe** (Gelände): Bodengegner langsamer, Flieger nicht; **Klippe** (Gelände): Turm darauf trifft Flieger weiter | Flieger | 11 |
| **2-4 Runentor** | vor dem Mineneingang | **Schildträger**: hält einen Eisschild nach vorn, Treffer von vorn prallen ab | Flieger + Schneewehe | 11 |
| **2-5a Gletscherweg** | Eisfeld, Gletscherspalten | **Lawine** (Wegart): zweiter Weg, eine Lawine sperrt in Welle X den kürzeren Weg, alles nimmt den Umweg | Schildträger | 12 |
| **2-5b Tiefenhalle** | alte Zwergenmine, Laternenlicht | **Stollen** (Wegart): Gegner verschwinden in einem Stollen und kommen an anderer Stelle heraus; dort ist kein Turm ohne Sicht | Schildträger | 12 |
| **2-6a Eisbruch** | Gletscherabbruch | Flieger und Schildträger zusammen, zwei Eingänge | Lawine | 12 |
| **2-6b Schmiedeherz** | Schmiede in der Mine | Moorhexen und Schildträger zusammen (Heiler hinter dem Schild) | Stollen | 12 |
| **2-7 Gletschertor** | Tor im Eis, Bosslichtung | **Frostwyrm** | alles | 13 |
| N3 | Sturmgrat | Sonderregel: nur Flieger | | 8 |
| N4 | Verlorener Schacht | Sonderregel: kein Bauen nach Welle 5, nur Aufwerten | | 10 |

Wellenzahlen folgen dem Bogen aus A-8 (8 bis 15, Spitze bei etwa zwei Dritteln, Atempause davor). Die
Zahlen hier sind Absichten; Werte stehen in den Missionsdateien, sobald das Labor sie misst.

Region 2 hat wieder eine Gabelung, weil sie in Region 1 funktioniert und Spieler sie schon lesen
können. Auf den Gletscher folgen mehr Flieger (Luft), auf die Tiefenhalle mehr Schildträger und
Heiler (Boden). Beide Wege führen zum Boss.

### 2.3 Neue Gegner im Einzelnen

**Schattenflieger (Flieger, ab 2-2).** Fledermaus-Kobold mit Laterne, Violett-Schwarz mit warmem
Laternenpunkt, damit man ihn über Schnee und Fels sofort sieht ([figuren.md](../art/figuren.md)).
- Fliegt eine eigene Linie (`map.airPaths`), kürzer als der Weg, von einer Felskante zur Festung.
- Wird nur von Wach- und Blitzturm getroffen; Sporen und Schneewehe wirken nicht, der Steinregen
  trifft ihn nicht (er schlägt am Boden ein).
- Wenig Leben, mittlere Geschwindigkeit, kostet ein Leben wie ein Plünderer.
- Schatten am Boden zeigt, wo er ist, auch wenn er über einem Turm fliegt (Lesbarkeit, E3).
- Antwort: Wachtürme entlang der Fluglinie, Klippe, Blitz an der Stelle, wo Flug- und Bodenlinie
  sich kreuzen (Kettensprung zwischen Luft und Boden ist erlaubt: das ist die Kombination).

**Schildträger (Beschützer, ab 2-4).** Gedrungener Eiskobold mit einem Schild aus Gletschereis.
- Treffer, die von vorn kommen (im Winkel von höchstens 60° zur Laufrichtung), machen nur einen
  kleinen Anteil Schaden. Treffer von der Seite oder von hinten voll.
- Gegner direkt hinter ihm (bis ein Feld) sind ebenfalls geschützt, solange er lebt.
- Blitzsprünge, die hinter ihm landen, gelten als „von der Seite“.
- Antwort: Türme seitlich am Weg statt am Wegende, Blitzkette, Falkenhorst von der Klippe (von oben).
- Warum diese Rolle: Sie belohnt die Stelle, an der man baut, und passt zur Bauinsel-Welt (D-141).
  Keine andere Rolle fragt so direkt nach dem Ort.

**[ENTSCHIEDEN D-342]** Steffen, 06.12.2026, Karte S47: Schildträger. Verworfen: Sprengkobold, keine zweite Gegnerart.

### 2.4 Neues Gelände und neue Wege

| Baustein | Regel | Warum Vorteil (D-230) |
|---|---|---|
| **Klippe** (Gelände) | wie Anhöhe, dazu: Turm darauf trifft Flieger mit 1,3-facher Reichweite | belohnt Höhe, die Antwort auf Luft |
| **Schneewehe** (Gelände) | Bodengegner laufen 0,85-mal so schnell, Flieger nicht | eine Bremse ohne Sporen, aber nie gegen Flieger |
| **Serpentine** (Wegart) | ein Weg mit drei Kehren am Hang; reine Wegform | eine Insel oben sieht drei Abschnitte |
| **Lawine** (Wegart) | ein Weg wird in einer festen Welle gesperrt (angekündigt in der Wellenvorschau, mit Bild im Diorama: Schneebrett rutscht), alle nehmen danach den zweiten | Bauen für jetzt und für später |
| **Stollen** (Wegart) | ein Wegabschnitt ist unsichtbar und nicht treffbar; Gegner tauchen am anderen Ende wieder auf | der Ausgang ist die Stelle, wo es zählt |

Lawine und Stollen sind beide Daten am Weg (`segments` mit `blockedFromWave`, `hidden`), keine neuen
Systeme. Was die Simulation dafür lernt, steht in 4.3.

### 2.5 Kampfplätze

Alle als Diorama in der gemeinsamen Kamera (40°) mit Bauinseln und Torburg wie Region 1
(`tools/kampfplatz-3d`, D-210). Neue Ortsteile je Mission, ein Bausatz für die Region:

- Fels, Klippe mit Steinstirn, Schneedecke als Boden, Eis mit Rissen, Kiefern mit Schnee
- Seilbrücke (2-2), Zwergenmauer mit Runen (2-3), Runentor und Mineneingang (2-4), Gletscherspalten (2-5a),
  Stollen mit Laternen und Lorenschienen (2-5b), Schmiedeesse mit Glut (2-6b), Eistor mit Säulen (2-7)
- Licht: kühles Morgenlicht, warme Punktlichter in der Mine (das Licht je Ort, `kampfplatzlicht.json`)
- Torburg der Festung: gleiche Burg, verschneit (Schnee auf Zinnen und Dach), keine neue Festung
- Wetter: leiser Schneefall als Effektschicht über dem Diorama, im Effektbudget (D-181)

Stimmungsbild: `art/konzept/region-2/pass-5.jpg`.

---

## 3 Die Weltkarte

### 3.1 Ziel

Die Weltkarte ist die erste Fläche, auf der ein Spieler sieht, **wie groß das Spiel ist**. Sie
trägt drei Aufgaben:

1. **Haben-Wollen** (D-015): Region 1 ist frei, die anderen liegen schon sichtbar auf der Karte, mit
   Leben (Rauch aus der Schmiede, Blitze über der Klamm), aber hinter Wolken. Wer Region 1 beendet,
   soll wissen, was ihn erwartet, und es wollen.
2. **Fortschritt zeigen:** Sterne je Region, besiegte Bosse als Banner auf der Karte, eroberte Regionen
   in vollen Farben, offene in Wolken.
3. **Ankommen:** Der Wechsel in eine Region ist eine Kamerafahrt, kein Schnitt. Er macht aus einem
   Menü einen Ort.

Marktvergleich ohne Kopie: Kingdom Rush zeigt eine große gemalte Karte mit Fahnen an festen Punkten,
Regionen sind dort Abschnitte derselben Karte. Bloons TD 6 hat eine Kartenauswahl als Raster.
Beides hat keinen Übergang in eine tiefere Ebene. Oddlings hat zwei Ebenen (Welt und Region) und
verbindet sie mit **einer durchgehenden Fahrt durch die Wolken in dasselbe Bild**. Das ist die
Abgrenzung, und es passt zur Diorama-Welt (alles ist ein Modell, man kann hineinfliegen).

### 3.2 Wie sie aussieht

Ein kleiner Kontinent auf einem tiefblauen Meer, als **gemaltes Diorama** von schräg oben, im Stil der
Kampfplätze. Südwesten grüner Flüsterwald mit Sumpf und Ruinen, Norden der Eisengipfel mit Zwergentor
und Schmiedeglut, Osten die Sturmklamm mit Leuchtturm unter Gewitterwolken, Südosten der Glutschlund
unter dichten Wolken (Erweiterung), Westen der Mondsee als Inselgruppe (Erweiterung). Ein goldener
Weg verbindet die Regionen in der Reihenfolge, in der man sie spielt.

Ebenen (von hinten nach vorn), damit die Karte lebt:

| Ebene | Inhalt | Bewegung |
|---|---|---|
| Meer | Wasser mit langsamen Wellen, Glanz | Schimmer, sehr langsam |
| Kontinent | das gemalte Bild | steht |
| Leben je Region | Rauch, Schmiedeglut, Wasserfall, Blitze über der Klamm, Vögel | kleine Schleifen, je Region eine |
| Wegmarken | goldener Weg, Fahne je Region, besiegter Boss als Banner | Fahne weht |
| Wolken | über gesperrten Regionen dichte Wolkenbank, über offenen nur Fetzen | ziehen langsam |
| Vordergrundwolken | zwei, drei große, halbtransparente Wolken am Rand | Parallaxe beim Zoomen |

Bedienung: Die Karte passt ganz auf den Schirm (Querformat, D-004). Kein Scrollen, kein freies Zoomen
mit zwei Fingern (das wäre eine zweite Navigation neben dem Tippen). Eine Region antippen genügt.

### 3.3 Die Fahrt hinein (Kernstück)

Ablauf beim Antippen einer offenen Region, gesamt etwa 1,6 Sekunden, jederzeit mit einem Tippen
überspringbar:

| Zeit | Bild | Ton |
|---|---|---|
| 0,00 s | Region hebt sich leicht an (Schatten wächst), goldener Rand leuchtet auf, Fahne schlägt einmal | tiefer, weicher Schlag, wie ein Stempel auf Pergament |
| 0,15 s | Kamera beginnt zu fahren: Zoom auf die Region, langsam an, schnell in der Mitte, weich aus (ease in-out) | Wind schwillt an |
| 0,40 s | Vordergrundwolken ziehen an der Kamera vorbei (Parallaxe, doppelte Geschwindigkeit), Ränder werden weich (Tiefenschärfe) | Wind, ein Ruf der Region (Vogel, Glocke, Horn) |
| 0,90 s | die Kamera taucht in eine Wolkenschicht: Bild wird hell und weiß | Wind am lautesten |
| 1,10 s | aus der Wolke tritt **die Regionskarte**: gleicher Bildausschnitt, gleiche Orte am gleichen Fleck, aber hoch aufgelöst und mit Knoten (Match-Cut) | Musik der Region setzt ein |
| 1,30 s | Knoten fallen nacheinander auf die Karte (je 60 ms versetzt, kleiner Staub), erledigte zeigen ihre Sterne, die nächste offene Mission pulsiert | kurze Klänge je Knoten |
| 1,60 s | Missionstafel gleitet von rechts herein | |

Zurück (Knopf „Welt“ oben links auf der Regionskarte) ist dieselbe Fahrt rückwärts, etwas schneller
(1,1 s): Knoten heben ab, Wolke, Kamera zieht heraus.

**Das Wichtigste für den Effekt ist der Match-Cut.** Die Regionskarte muss im Ausschnitt der
Weltkarte liegen: Wald links, Sumpf unten, Höhle oben rechts, genau dort, wo sie auf der Weltkarte
sind. Dann wirkt der Wechsel wie ein Hineinfliegen in dasselbe Land, nicht wie ein neuer Schirm.
Deshalb entsteht die Weltkarte **aus den Regionskarten**, nicht umgekehrt (3.5).

### 3.4 Der Moment, in dem eine Region aufgeht

Der stärkste Haben-Effekt ist nicht das Hineinzoomen, sondern **das Aufreißen der Wolken**, wenn
eine Region frei wird (nach dem Sieg über den Moorkönig, später nach dem Kauf der Vollversion):

1. Nach dem Bosssieg führt „Weiter“ nicht zurück auf die Regionskarte, sondern auf die Weltkarte.
2. Die Kamera zieht aus Region 1 heraus (Rückfahrt), der Banner des Moorkönigs fällt auf seine Region.
3. Der goldene Weg zeichnet sich von Region 1 nach Norden, Feld für Feld (1,5 s).
4. Die Wolkenbank über dem Eisengipfel bricht auf: Sonnenstrahlen, Wolken treiben zur Seite, die
   Region wird von Grau in volle Farbe gefärbt (1,2 s), Schnee glitzert.
5. Die Fahne der Region steigt auf, Fanfare, Titel „Eisengipfel“ in der Schrift der Holzschilder.
6. Ein Tippen auf die Region startet die Fahrt hinein.

Gesperrte Regionen zeigen unter den Wolken Leben (ein Leuchtturmlicht blinkt in der Klamm, Glut
schimmert durch die Wolke über dem Glutschlund). Beim Antippen bebt die Wolke und eine Tafel nennt,
was dort wartet (Thema, Boss als Schattenriss, „Vollversion“ oder „Nach dem Sieg über …“).
**Kein Kaufknopf auf der Karte, kein Countdown, keine Rabatte.** Säule 5 und Marktanalyse E13.

Bis es einen Kauf gibt (Phase 5), öffnet der Sieg über den Moorkönig die Region 2 im TestFlight-Bau
direkt. Die Sperre „Vollversion“ ist ein Zustand in den Daten (`gate: purchase`), der heute immer als
erfüllt gilt. **[VORSCHLAG D-352]**

### 3.5 Wie das Bild entsteht

Erprobter Weg (spielgrafik, Grafik 05 bis 11):

1. **Regionskarten zuerst.** Region 1 hat ihr Bild (0.10.2). Region 2 bekommt ihres mit
   `regionscollage.py` aus Teileblättern (Fels, Kiefern, Mine, Gletscher), Knoten an festen Lagen.
2. **Weltkarte als Collage aus den Regionskarten:** verkleinert an ihre Lage gesetzt, Landbrücken,
   Küste und Meer dazwischen aus eigenen Teilen, dann **ein** Bild-zu-Bild-Lauf mit geringer Stärke
   (0,3, `VERSCHIEBUNG=0.5`), damit die Malweise eins wird und die Orte liegen bleiben.
3. **Hochrechnen** (Real-ESRGAN) auf 2732 px Breite, damit auch das größte iPad scharf ist.
4. Wolken, Rauch, Glut, Fahnen als eigene Teile mit Freistellung, im Atlas, nicht im Bild.
5. Prüfung: `art-check` misst, dass jede Regionskarte in ihrem Ausschnitt der Weltkarte liegt
   (Kantenvergleich der verkleinerten Regionskarte gegen den Ausschnitt, Abweichung begrenzt).
   Ohne diese Prüfung bricht der Match-Cut beim ersten Nachmalen.

Die beiden Bilder `art/konzept/region-2/welt-*.jpg` sind **Stimmungsbilder**, frei gemalt,
nicht der Weg aus Schritt 2. Sie zeigen Farbe, Aufbau und Lage der Regionen, nicht das fertige Bild.

---

## 4 Umsetzung

### 4.1 Reihenfolge ([ENTSCHIEDEN D-354], Karte S49: Weltkarte zuerst)

| Paket | Version | Inhalt | Hängt an |
|---|---|---|---|
| **W-1 Weltkarte** | 0.68.0 | Weltkarte mit Region 1 offen, Region 2 und 3 unter Wolken, Fahrt hinein und heraus, Aufreißen nach dem Moorkönig (öffnet vorerst nur die Wolken, Region 2 zeigt „bald“) | Bild Weltkarte |
| R2-A Schattenflieger | 0.69.0 | Luftlinie, Treffbarkeit, Figur, Labor | Konzept-Teil 2.3 |
| R2-B Region 2 Karte und 2-1 bis 2-3 | 0.70.0 | Regionskarte, Serpentine, Klippe, Schneewehe, drei Kampfplätze | R2-A |
| R2-C Schildträger, 2-4 | 0.71.0 | Richtung des Treffers, Schutz dahinter, Figur | R2-B |
| R2-D Gabelung 2-5a bis 2-6b | 0.72.0 | Lawine, Stollen, vier Kampfplätze | R2-C |
| R2-E Frostwyrm, 2-7 | 0.73.0 | Boss mit drei Phasen (Flug, Eisatem, Landung), 3D-Figur mit Flügelschlag, Bossmusik | R2-D |
| R2-F Nebenmissionen N3, N4, Veteran | 0.74.0 | | R2-E |

Die Weltkarte zuerst, weil sie sofort zeigt, dass Oddlings größer ist als eine Region, weil sie für
Region 1 allein schon Wert hat (Ende von Region 1 bekommt seinen Moment) und weil sie keine
Simulationsänderung braucht, also parallel zu 0.65.x und 0.66.x laufen kann.

### 4.2 Architektur Weltkarte

- **Kern (`OddlingsCore`, nur Foundation):** `WorldConfig` (Regionen mit Kennung, Lage im Bild als
  Rechteck in Anteilen, Reihenfolge, Bedingung `gate`: `free`, `afterBoss(region)`, `purchase`),
  `WorldProgress` leitet aus `CampaignProgress` je Region ab: offen, gesperrt, beendet, Sternsumme.
  Daten in `Resources/Campaign/world.json`, beim Laden geprüft (Rechtecke im Bild, keine Überlappung,
  Bedingungen zeigen auf vorhandene Regionen). Keine neue Spielregel, keine Iteration über Dictionaries.
- **Spielstand:** *(überholt durch D-355, siehe [W-1](w-1-weltkarte.md): ein Fortschritt für alle Regionen, kein neues Schema)* Schema 5 mit `regionProgress` je Region statt einem Fortschritt; Region 1 wird beim
  Laden aus Schema 4 übernommen (Migrationstest). Dazu `revealedRegions`, damit das Aufreißen genau
  einmal läuft.
- **App:** `App/World/WorldMapView` (SwiftUI-Hülle) mit `WorldScene` (SpriteKit, `SKCameraNode`),
  weil Kamera, Parallaxe und Partikel dort flüssig laufen und der Kampfplatz denselben Weg nutzt.
  Der Übergang endet in der bestehenden `CampaignMapView`, die für die Fahrt ihren Hintergrund als
  Bild bereitstellt (Match-Cut ohne zweite Karte). `AppFlow` bekommt den Schirm `world` zwischen
  Hauptmenü und Regionskarte; „Spielen“ führt dorthin, „Weiter“ springt wie heute direkt in die
  Mission.
- **Leistung:** Weltbild 2732×1708 als Kachelung in vier Texturen (je unter 2048 auf iPhone XS,
  D-006), Wolken und Leben im Atlas, Effektbudget (D-181). Messpunkt in der Leistungsprobe (D-214):
  Fahrt mit 60 Bildern je Sekunde auf dem ältesten Zielgerät.
- **Barrierefreiheit:** „Bewegung reduzieren“ ersetzt die Fahrt durch eine kurze Überblendung,
  VoiceOver liest Regionen als Knöpfe mit Zustand.

### 4.3 Architektur Region 2 (Simulation, je Paket ein Konzept)

- Flieger: `EnemyConfig.flying`, `map.airPaths`, Treffbarkeit je Turmart in der Turmdatei
  (`hitsAir`), Sporen und Gelände prüfen `flying`. Ein Kettensprung darf zwischen Luft und Boden wechseln.
- Schildträger: Trefferwinkel aus Turmposition und Laufrichtung (vorhanden über Blickrichtung, A-1),
  `shield { frontArc, frontScale, coverRange }`.
- Lawine, Stollen: Wegsegmente mit `blockedFromWave`, `hidden` in `map.paths`.
- Boss Frostwyrm: Phasen als Liste statt eines Schilds (D-090 sah drei Phasen für Region 2 vor),
  je Phase `flying`, `freezeTower { warn, duration, notSameTwice }`, `land` (nächster Wegpunkt unter
  der Luftposition, weiter auf dem Weg ab dort).
- Labor: neue Bauweisen mit Luftabwehr, Prüfung „ohne Luftabwehr verliert ab 2-3“, Kurve für Region 2.

### 4.4 Tests

| Ebene | Was |
|---|---|
| Kern | `WorldConfigTests` (Laden, Prüfung, Bedingungen), `WorldProgressTests` (Zustände aus Fortschritt), Migration Schema 4 → 5 |
| App | `WorldMapTests`: Regionen an Lage, Zustand je Region, Übergang liefert Ausschnitt der Regionskarte |
| E2E | `WorldE2ETests`: Spielen → Weltkarte → Region 1 antippen → Regionskarte → Welt → zurück; nach Bosssieg erscheint das Aufreißen einmal; gesperrte Region zeigt Tafel; Überspringen per Tippen |
| Bild | `art-check`: Regionskarte liegt im Ausschnitt der Weltkarte; Wolkenteile im Atlas mit Herkunft |
| Leistung | Leistungsprobe um die Fahrt erweitert |

### 4.5 Nicht drin

Kauf und Kaufschirm (Phase 5), Region 3 im Detail, Erweiterungen, neue Helden, neue Völker,
freies Zoomen und Schwenken auf der Weltkarte, Online-Funktionen.

---

## 5 Fragen (Karten, alle beantwortet am 06.12.2026)

| Karte | Frage | Empfehlung | Steffen |
|---|---|---|---|
| S46 | Wer ist der Boss von Region 2? | Frostriese am Boden | **Frostwyrm (fliegt)** |
| S47 | Welche zweite Gegnerart bringt Region 2? | Schildträger (Beschützer) | Schildträger |
| S48 | Wie fährt man in eine Region hinein? | Wolkenflug mit Match-Cut in die gemalte Regionskarte | Wolkenflug mit Match-Cut |
| S49 | Was bauen wir zuerst? | Weltkarte (W-1, 0.68.0), dann Region 2 Paket für Paket | Weltkarte zuerst |

## 6 Entscheidungen

| D | Inhalt |
|---|---|
| D-340 | Leitplanken je Region (1.1) |
| D-341 | Regionen und Themen: Flüsterwald, Eisengipfel, Sturmklamm in der Vollversion; Glutschlund, Mondsee als Erweiterungen (1.2) |
| D-342 | Neue Gegner Region 2: Schattenflieger als Hauptneuheit, Schildträger als zweite (entschieden) |
| D-343 | Boss Region 2: Frostwyrm, fliegt (entschieden); Region 3 bekommt den Klammkoloss |
| D-344 | Region-1-Gegner in Region 2 im Winterkleid, gleiche Werte |
| D-345 | Missionsplan Region 2 mit Gabelung Gletscher oder Tiefenhalle (2.2) |
| D-346 | Gelände Klippe, Schneewehe; Wegarten Serpentine, Lawine, Stollen (2.4) |
| D-347 | Schwierigkeit über Regionen, Labor mit und ohne Fortschritt aus der Vorregion (1.5) |
| D-348 | Region 2 bringt keinen neuen Helden; Heldenschwellen bleiben |
| D-349 | Weltkarte mit zwei Ebenen, kein freies Zoomen (3.2) |
| D-350 | Übergang: Wolkenflug mit Match-Cut (entschieden) |
| D-351 | Wolken reißen nach dem Bosssieg auf; kein Kaufknopf auf der Karte (3.4) |
| D-352 | Sperre `purchase` als Datenzustand, bis Phase 5 immer erfüllt |
| D-353 | Weltkarte entsteht aus den Regionskarten, `art-check` hält den Match-Cut (3.5) |
| D-354 | Reihenfolge: Weltkarte zuerst (entschieden) |
