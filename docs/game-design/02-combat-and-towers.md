# 02 – Kampf, Türme und Gegner

Zahlenwerte stehen **nicht** hier, sondern ausschließlich in
[`mvp-mission-01.json`](../../Packages/OddlingsCore/Sources/OddlingsCore/Resources/Balance/mvp-mission-01.json).
Begründung und Rechnung dazu: [04-economy-and-balance.md](04-economy-and-balance.md).
Hier stehen Rollen und Regeln.

## Turmprinzipien [ENTSCHIEDEN]

- Jeder Turm hat einen erkennbaren Zweck.
- Türme ergänzen sich; keiner ist in jeder Lage die beste Wahl.
- Werte sind konfigurierbar, nicht im Code verstreut.
- Upgrades kommen nicht in den MVP (**[VORSCHLAG D-008]**), in Phase 2 mit einer Gabelung je Turm:
  [Aufwertungen](#aufwertungen-mit-einer-gabelung-je-turm-phase-2) (D-024).
  Rüstung, Immunität, Bosse, Schattenflieger: [K7](../konzepte/phase-2-3.md#k7--gegner-bosse-rüstung).

## Türme im MVP

### Wachturm – zuverlässiger Einzelschaden [ENTSCHIEDEN: Rolle]

- Schießt auf **ein** Ziel in Reichweite.
- Referenzturm für Kosten und Schaden: das beste Schaden-pro-Gold gegen
  einzelne Ziele.
- **[VORSCHLAG]** Zielwahl „erster": der Gegner, der am weitesten auf dem Weg ist,
  bei Gleichstand der ältere.
- **[VORSCHLAG]** Kein Schuss auf schon tödlich Getroffene: Feuern zwei Türme im
  selben Tick, nimmt der zweite den nächsten Gegner, statt seinen Schuss an einen
  Toten zu verschwenden. Fühlt sich klüger an und ist üblich (seit WP-06 so in der
  Simulation; Folgen für die Balance in [04](04-economy-and-balance.md#ergebnis-der-prüfung)).
- **[VORSCHLAG]** Treffer ohne Flugzeit (sofort). Ein sichtbares Geschoss ist nur
  Darstellung. Begründung: Geschosse mit Flugzeit erzeugen Fehlschüsse auf
  schnelle Ziele, das ist eine zusätzliche Regel, die der MVP nicht braucht.

### Blitzturm – Schaden gegen Gruppen [ENTSCHIEDEN: Rolle]

- Trifft ein erstes Ziel (Zielwahl „erster") und springt dann zum **nächsten
  noch nicht getroffenen** Gegner innerhalb des Sprungradius.
- **[VORSCHLAG]** Jeder Sprung verliert einen festen Anteil Schaden
  (`chainFalloff`). Die Kette endet, wenn kein Ziel im Radius ist oder die
  Sprungzahl erreicht ist.
- Gegen Einzelziele bewusst schwächer als der Wachturm, gegen dichte Gruppen
  deutlich stärker.

### Sporenturm – Kontrolle [ENTSCHIEDEN: Rolle]

- **[VORSCHLAG]** Wirkt als Puls auf **alle** Gegner in Reichweite: geringer
  Schaden, Verlangsamung für eine kurze Dauer, die mit jedem Puls erneuert wird.
- **[VORSCHLAG]** Verlangsamungen **stapeln nicht**; es gilt die stärkste aktive.
  Begründung: Stapeln macht „fünf Sporentürme an eine Stelle" zur Pflichtlösung
  und Gegner stehen still.
- **[VORSCHLAG]** Trifft ein Puls eine laufende Verlangsamung, gelten der
  stärkere Faktor und die längere Restdauer. Ein Puls verkürzt nie, was schon wirkt.
- Der Eigenschaden ist absichtlich gering. Sein Wert entsteht dadurch, dass
  andere Türme länger schießen und der Blitz dichtere Gruppen findet.
- **Immunitäten** gegen Verlangsamung: **[OFFEN]**, nicht im MVP. Kandidat später:
  Bosse mit verringerter Wirkung statt voller Immunität.

### Zwergenbank – Wirtschaft (Phase 2) [ENTSCHIEDEN: Rolle und Zeitpunkt]

Kein Kampfschaden. Erträgt nach einer Verzögerung Gold. Regeln und Kennzahlen in
[04](04-economy-and-balance.md#zwergenbank-phase-2). Spielbar ab Mission 2
(0.16.0, P2-5); Mission 1 bietet sie nicht an.

## Die Kernsynergie und wie Mission 1 sie lehrt

Sporen verlangsamen → Gegner bleiben länger in Reichweite und rücken enger
zusammen → Kettenblitze treffen mehr Ziele. Die Rechnung bestätigt das: Blitz
allein verliert, Blitz mit Sporen ist die stärkste geprüfte Kombination
(Zahlen in [04](04-economy-and-balance.md#ergebnis-der-prüfung)).

Damit Spieler das selbst entdecken, wird es nicht erklärt, sondern provoziert:
Welle 5 ist eine dichte Kolonne Plünderer (Blitz glänzt), Welle 6 eine Welle
schneller Flitzer (Verlangsamung glänzt). **[VORSCHLAG]**

## Aufwertungen mit einer Gabelung je Turm (Phase 2)

**[ENTSCHIEDEN D-024]** Steffen, 25.10.2026 (E-1). Zahlen sind Zielgrößen für die erste Rechnung; die Werte kommen in die Missionsdatei.

Herkunft: Übergabe Nr. 7, Marktanalyse E5 und E6.

**Warum überhaupt.** Alle Marktführer leben von Aufwertungen. Ohne sie gibt es
ab der Mitte einer Mission nur noch eine Frage, „wohin der nächste Turm", und
bei 114 Bauplätzen ist die schnell beantwortet. Aufwertungen bringen die zweite
Frage dazu: verbreitern (neuer Turm, mehr Abdeckung) oder vertiefen (bestehender
Turm, mehr Wirkung an einer Stelle).

**Aufbau.** Drei Stufen, eine Wahl.

| Stufe | Wie man hinkommt | Was sie tut |
|---|---|---|
| 1 | Bauen | Grundturm wie im MVP |
| 2 | Aufwerten, Gold | Gleiche Rolle, spürbar stärker; schaltet die Zielwahl frei (E5) |
| 3 | Spezialisieren, Gold, **eine von zwei** | Verstärkt je eine andere Synergie; die andere ist für diesen Turm weg |

Die Wahl gilt je Turm und je Mission. Zwei Blitztürme dürfen verschieden
spezialisiert sein. Das ist die eigentliche Tiefe: dieselbe Karte wird mit einer
anderen Mischung anders gespielt.

**Spezialisierungen.** Jede stärkt eine Kombination, keine ist reiner Mehrschaden.

| Turm | A | B |
|---|---|---|
| Wachturm | **Falkenhorst:** große Reichweite, schwerer Schuss, langsamer. Gegen Panzerbestien und Bosse | **Salve:** trifft zwei Ziele je Schuss. Gegen Flitzerschwärme |
| Blitzturm | **Gewitterkrone:** mehr und weitere Sprünge. Verstärkt die Kernsynergie über die Menge (der frühere Sporen-Vorteil ist mit D-079 entfallen) | **Funkensäule:** erster Treffer deutlich stärker, weniger Sprünge. Blitz auch gegen zähe Einzelziele |
| Sporenturm | **Moorherz:** größerer Radius, stärkere Verlangsamung. Reine Kontrolle | **Fäulnis:** verlangsamte Gegner nehmen von allen Türmen mehr Schaden. Macht Sporen neben Wachtürmen wertvoll (Befund aus WP-10, siehe [04](../game-design/04-economy-and-balance.md#ergebnis-der-prüfung)) |

Neue Regeln, die das braucht: ein Zustand „verwundbar" (Schadensfaktor mit
Dauer, wie die Verlangsamung, stapelt nicht), Mehrfachziel beim Wachturm,
Abfall abhängig vom Zustand des Ziels. Alle drei passen in die bestehende
Simulation (Ereignisse, Zustand als Wert); keine braucht Zufall.

**Wirtschaft.** Zielgröße: Stufe 2 kostet etwa 70 % des Grundturms und bringt
etwa 50 % mehr Wirkung, ist also je Gold leicht besser als ein zweiter Turm,
deckt aber keinen neuen Wegabschnitt ab. Spezialisierung kostet etwa so viel wie
ein Grundturm. Verkaufen erstattet 70 % von **allem**, was im Turm steckt
(`Tower.spent` gibt es schon).

**Bedienung.** Turm antippen → im Turmmenü aus WP-12 „Aufwerten (Preis)". Auf
Stufe 2 zeigt das Menü zwei Karten nebeneinander, je mit Symbol, einem Satz und
Preis. Zielwahl als Umschalter im selben Menü (erster / letzter / stärkster).
Abhängigkeit zum Thread „Spieloberfläche und Menüs".

**Grafik.** Je Turm Stufe 2 als Anbau am selben Bild, Stufe 3 je eigene Ansicht:
sechs neue Turmbilder. Abhängigkeit zum Thread „AAA-Grafik".

**Prüfung.** `BalanceTests` bekommen Bauweisen mit Aufwertungen. Erwartung:
Mischungen mit passenden Spezialisierungen haben die größte Reserve, und jede
der sechs Spezialisierungen ist in mindestens einer Bauweise die beste Wahl.
Ist eine nie die beste, ist sie falsch, nicht der Test.

**Freischaltung.** In Region 1 kommen Stufe 2 und die Spezialisierungen nach und
nach dazu ([05](05-campaign-and-progression.md#region-1-flüsterwald-kostenlos)), damit Mission 1 so einfach bleibt, wie sie ist.

### Stufe 3 in den Ruinen, wie gebaut (P3-2, 0.26.0)

Ab Mission 5b. Konzept: [p3-2-ruinen-spezialisierungen](../konzepte/p3-2-ruinen-spezialisierungen.md), D-078.

- **Falkenhorst** (Wachturm): weiter, schwerer Schuss, langsamer. Der schwere Schuss
  verliert an der Rüstung (fester Abzug je Treffer) anteilig weniger.
- **Funkensäule** (Blitzturm): ein schwerer Schlag, springt nur einmal weiter, lädt
  langsamer. Gegen gepanzerte Einzelziele.
- **Fäulnis** (Sporenturm): Was der Puls verlangsamt, ist so lange verwundbar und nimmt
  von allen Türmen mehr Schaden. Derselbe Zustand wie das Mondmal der Elfen: beide
  zusammen addieren sich nicht, es gilt der stärkere Faktor. Rüstung zuerst, dann der
  Faktor. Der Puls selbst trifft nicht stärker.

### Stufe 3, wie gebaut (P3-1, 0.25.0)

Ab Mission 5a. Konzept: [p3-1-spezialisierungen-sumpfpfad](../konzepte/p3-1-spezialisierungen-sumpfpfad.md), D-077.

- Je Weg drei, die Wahl zwischen zweien ab M6 (Karte S14). Der Sumpfpfad bietet
  Salve, Gewitterkrone und Moorherz; die Ruinen die anderen drei (P3-2, siehe oben).
- Spezialisieren geht nur aus Stufe 2 und rechnet auf deren Werten: Salve trifft
  zwei Ziele je Schuss nach der Zielwahl, Gewitterkrone springt öfter und weiter
  (ihr Sporen-Vorteil ist mit D-079 entfallen), Moorherz hat einen größeren Kreis
  und bremst stärker und länger.
- Bedienung: derselbe Knopf wie „Aufwerten“, mit Stern; zweimal tippen, die Tafel
  warnt „Endgültig“. Schild „III“ am Turm, die Tafel trägt den Namen der
  Spezialisierung. Zurück nur durch Verkaufen (70 % von allem).
- Ab Mission 6 (P3-3, D-079, Karte S15) stehen je Turm beide Spezialisierungen zur
  Wahl: zwei Sterne nebeneinander, je mit Anfangsbuchstabe und Preis. Der erste Tipp
  zeigt die Vorschau und „<die andere> entfällt endgültig“, der andere Stern wechselt
  nur die Vorschau, der zweite Tipp auf denselben kauft.

### Stufe 2 und Zielwahl, wie gebaut (P2-6, 0.18.0)

Ab Mission 3. Konzept: [p2-6-mission-3-aufwerten](../konzepte/p2-6-mission-3-aufwerten.md).

- Stufe 2 ist ein **Satz Faktoren** auf die Werte der Stufe 1 (D-084): Wachturm und
  Blitzturm mehr Schaden, Sporenturm größerer Kreis und stärkere Verlangsamung. Weil
  die Faktoren auf die Werte nach Volk und Ausrüstung wirken, trägt jeder Bonus mit.
- Der Takt läuft beim Aufwerten weiter; der Turm schießt sofort mit den neuen Werten.
- Aufwerten kostet Gold, nichts sonst, und zählt zum Bezahlten; Verkaufen erstattet
  den Anteil von allem, was im Turm steckt.
- **Zielwahl** nur auf Stufe 2 und nur bei Türmen mit Einzelziel (Wach- und Blitzturm).
  Der Sporenturm trifft alle im Kreis und hat keine. Umschalten kostet nichts.
  - *Erster*: am weitesten auf dem Weg (wie Stufe 1).
  - *Letzter*: am wenigsten weit; bei Gleichstand der ältere.
  - *Stärkster*: höchste **Höchst**lebenspunkte, nicht Restleben, damit der Turm nicht
    zwischen angeschossenen Gegnern springt; bei Gleichstand der weiter vorn.
  - Der Blitz beginnt seine Kette am gewählten Ziel.
- Die Bank hat keine Stufe 2. Mission 1 und 2 bieten kein Aufwerten an.

**Verworfen:** eine lineare dritte
Stufe ohne Wahl: halb so viel Grafik, aber nur „mehr Zahl", das widerspricht
Säule 1 und 3.

## Gegner

| Gegner | Rolle | MVP |
|---|---|---|
| Plünderer | Referenz: mittlere Geschwindigkeit und Zähigkeit | ja |
| Flitzer | Schnell, wenig Leben; bestraft Lücken und fehlende Kontrolle | ja |
| Panzerbestie | Langsam, sehr zäh; prüft nachhaltigen Einzelschaden. Ab Mission 4 mit Rüstung ([unten](#rüstung-wie-gebaut-p2-10-0200)) | **[VORSCHLAG]** in Mission 1 ab Welle 7, abschaltbar, weil datengetrieben fast kostenlos |
| Moorhexe | Heilerin: heilt Nachbarn im Takt, fordert Fokus „zuerst sie“. Ab M6a ([unten](#moorhexe-und-pilzbalg-wie-gebaut-0420)) | nein; ab Phase 3 |
| Pilzbalg | Teiler: zerfällt beim Tod in drei schnelle Sporlinge, fordert Gruppenschaden hinter dem Todesort. Ab M6b | nein; ab Phase 3 |
| Schattenflieger | Fliegt, umgeht etwas | nein, später |
| Schildträger | Beschützer: Schild nach vorn, deckt den Gegner dicht hinter sich; fragt nach dem Ort der Türme. Ab 2-4 ([unten](#schildträger-wie-gebaut-r2-c-0710)) | nein; Region 2 |
| Bosse | Taktische Herausforderung (Phasen, Schild, Beschwörung). Erster Boss: der Moorkönig in Mission 7 ([unten](#der-moorkönig-wie-gebaut-p3-4-0280)) | nein; ab Phase 3 |

**[VORSCHLAG]** Gegner sind im MVP nicht anvisierbar durch den Spieler (kein
„Fokus auf dieses Ziel"). Kandidat für Phase 2.

### Der Moorkönig, wie gebaut (P3-4, 0.28.0)

Boss von Mission 7 (D-090, Empfehlung zu Karte S17). Langsam, gepanzert, viel Leben.
Verlangsamung wirkt bei ihm nur halb (`slowScale`). Bei halbem Leben hält der Treffer an
der Schwelle an und er hebt im selben Tick einen **Schild**: Für eine feste Zeit nimmt er
keinen Schaden, bleibt stehen und **ruft** im Takt Flitzer an seiner Stelle. Dann fällt der
Schild, ein zweites Mal kommt er nicht. Der Steinregen trifft ihn außerhalb des Schilds
voll. Läuft er durch, kostet er alle Leben. Zielwahl „stärkster“ nimmt ihn, wie die
Panzerbestie. Werte in `mission-07.json`, Begründung in
[04](04-economy-and-balance.md#mission-7--der-moorkönig-ergebnis-der-prüfung-0280-hypothese).

Was das prüft: Während des Schilds zählt Gruppenschaden gegen die Gerufenen, danach
Einzelschaden durch die Rüstung. Wer nur eine Seite gebaut hat, verliert.

### Moorhexe und Pilzbalg, wie gebaut (0.42.0)

Zwei Gegnerrollen aus D-143, Regeln D-175 und D-176 ([Konzept](../konzepte/a-6-heiler-und-teiler.md)).
Die **Moorhexe** heilt alle zwei Sekunden jeden anderen verletzten Gegner in einem Feld
Umkreis um einen festen Anteil seines Höchstlebens, nie darüber, nie sich selbst und nie
einen Boss. Betäubt (Steinregen) heilt sie nicht. Antworten: Zielwahl „Stärkster“,
Falkenhorst, Steinregen. Der **Pilzbalg** zerfällt beim Tod in drei Sporlinge am Todesort
und dahinter; sie tragen die Stärke seiner Welle. Bricht er durch, zerfällt er nicht.
Antworten: Blitz und Salve über den Sporlingen, Sporenturm hinter dem Todesort. M7
setzt nur eine Gabel voraus und stellt darum beide früh einzeln vor (D-177).
Alle drei sind seit 0.43.0 eigene 3D-Figuren in drei Blickrichtungen; der Sporling ist
deutlich kleiner als der Balg (0,65 gegen 0,8 Felder), damit man drei aus einem als
„wenig, aber viele“ liest.

### Schattenflieger, wie gebaut (R2-A, 0.69.0)

Die Rolle Flieger aus dem [Region-2-Konzept](../konzepte/region-2-und-weltkarte.md), Regeln
D-360 bis D-366 ([Konzept](../konzepte/r2-a-schattenflieger.md)). Der **Schattenflieger** zieht
auf einer eigenen Fluglinie zur Festung, die kürzer sein darf als der Weg. Ihn treffen nur Türme
mit `hitsAir`; in Region 2 sind das Wach- und Blitzturm, der Sporenturm nie. Sporen, Steinregen,
Mondmal, die Mauer des Bollwerks und die Furt wirken nicht auf ihn, die Moorhexe heilt ihn. Der
Kettenblitz springt zwischen Boden und Luft, also lohnt ein Blitzturm, wo Weg und Fluglinie sich
nahe kommen. Unter der Fluglinie darf man bauen. Antworten: Wachtürme an der Fluglinie, Blitz an
der Kreuzung, im Finale Falkenhorst.

Eingesetzt zuerst in **Mission 2-2 „Krähenschlucht“** (0.70.1, D-375 bis D-381,
[Konzept](../konzepte/r2-b-eisengipfel-teil-2.md)): Die Fluglinie geht gerade über eine Schlucht, in
der nicht gebaut wird, und kreuzt den Weg dreimal, je neben einer Insel. Ab Welle 3 kommen
Flieger, zuerst allein vor den Läufern.

### Schildträger, wie gebaut (R2-C, 0.71.0)

Der Beschützer aus dem [Region-2-Konzept](../konzepte/region-2-und-weltkarte.md) (Karte S47), Regeln
D-390 bis D-399 ([Konzept](../konzepte/r2-c-schildtraeger.md)). Ein Treffer aus einer Quelle, die
höchstens 60° neben seiner Laufrichtung liegt, macht nur ein Viertel; von der Seite und von hinten
trifft es voll. Ein Bodengegner bis ein Feld dicht hinter ihm bekommt vorn denselben Schutz, Flieger
nie, und zwei Träger stapeln nicht. Der Kettenblitz springt ab dem zweiten Ziel aus dem vorigen
Gegner, kommt also oft von hinten; Steinregen und Mondmal fallen von oben und sind voll. Der Schild
teilt vor der Rüstung. Antworten: Türme seitlich langer Geraden und hinter Kehren, Zielwahl
„letzter“ nur wo der Turm von hinten schießt, Blitz in die Kolonne. Am Schild sprühen Funken mit
hellem Klang, damit man sieht, warum ein Turm wenig macht.

Eingesetzt zuerst in **Mission 2-4 „Runentor“** (0.71.0): Ab Welle 3 geht der Träger vorn, Plünderer
dicht dahinter.

## Gelände mit Regel (A-6, 0.57.0; in Missionen ab A-7, 0.58.0) [ENTSCHIEDEN: D-230, Karte S39]

Zwei Geländearten, beide nur als Vorteil, nie als Strafe (Säule 2: Kombination statt Zahl):

- **Anhöhe**: eine kleine Bauinsel (höchstens zwei Felder). Ein Turm darauf reicht
  1,2-mal so weit, auch nach Aufwerten und Spezialisieren. Vorschau und Tafel rechnen
  dasselbe.
- **Furt**: ein Stück Weg im Wasser. Gegner laufen dort 0,9-mal so schnell (D-239, multipliziert
  mit den Sporen), und der Blitz springt von einem Gegner in der Furt 1,3-mal so weit.
  Sporen vor der Furt und Blitz an der Furt sind damit eine Ortslektion der Kernsynergie.
- **Schneewehe** (Region 2, seit 0.70.2, D-383): frischer Schnee über dem Weg. Bodengegner laufen
  0,85-mal so schnell, multipliziert mit Sporen und Furt; Flieger merkt sie nicht; kein Kettenbonus.
- **Klippe** (Region 2, seit 0.70.2, D-384): eine kleine, hohe Bauinsel aus Fels. Ein Turm darauf
  reicht am Boden 1,2-mal so weit wie auf der Anhöhe, gegen Flieger 1,56-mal so weit. Die Tafel nennt
  den Grund: „Reichweite · Klippe“. Erste Mission: 2-3 „Frostwehr“, wo die Wehe dort liegt, wo die
  Fluglinie den Weg nicht kreuzt: Bremsen hilft gegen Läufer, die Luft braucht die Klippe (D-385).
- **Lawine** (Region 2, seit 0.72.0, D-410 bis D-413): An einer Weggabel sperrt zu Beginn einer
  festen Welle ein Schneebrett den kurzen Ast. Bodengegner vor der Gabel und alle, die noch kommen,
  laufen den Umweg; wer schon hinter der Gabel ist, läuft weiter. Flieger merken nichts. Die
  Wellenvorschau sagt „Lawine!“ in genau dieser Welle. Erste Mission: 2-5a „Gletscherweg“, Welle 7.
- **Stollen** (Region 2, seit 0.72.1, D-420 bis D-423): Ein Stück eines Bodenwegs liegt im Berg. Dort
  ist kein Gegner Ziel: kein Turm zielt hinein, die Kette springt nicht hinein, Sporen, Einschläge und
  Steinregen erreichen niemanden. Was schon wirkt (Bremse, Verwundbarkeit), läuft weiter; ein
  Schildträger im Berg deckt niemanden. Flieger fliegen darüber und bleiben Ziel. Erste Mission:
  2-5b „Tiefenhalle“, wo wer nur am Eingang baut, die halbe Strecke verliert.

Die Werte stehen in `terrain` der Missionsdatei (D-232). Seit A-7 (0.58.0, D-237) steht
Gelände mit seinem Bild im Diorama in drei Missionen: eine Anhöhe auf dem alten
Turmfundament im Ruinenhof von M4, eine Furt am Abstieg des Sumpfpfads M5a, und in M7 beides
an einer Stelle, die der Moorkönig passiert. Die Anhöhe ist ein höherer Grashügel mit einer
Stirn aus gesetztem Stein, die Furt helles, flaches Wasser mit Trittsteinen über dem Weg
(D-238, [Konzept](../konzepte/a-7-gelaende-in-region-1.md)). Mit 0,85 gewann in M5a „Nur
Blitz, spezialisiert“ (gegen D-075); deshalb 0,9.

## Schaden

**Ab 0.80.0 gilt Konter (T-1, [Konzept T](../konzepte/t-taktik-statt-masse.md)) [ENTSCHIEDEN: D-441, D-442]:**
Jede Gegnerart kann je Turm oder Spezialisierung stark (×1,5), schwach (×0,5) oder immun (×0)
sein; der Faktor wirkt vor Schild und Rüstung, Immunität beim Sporenturm heißt auch keine
Bremse. Jeder Bodengegner hat mindestens zwei Türme, die ihn treffen; Flieger trifft nur die
Wachturm-Linie. Die Matrix steht im Konzept, die Zahlen nur in den Missionsdateien (ab T-2).

**Seit 0.81.0 in Region 1 (T-2) [VORSCHLAG: D-446 bis D-449]:** Ein Turm zielt nie auf einen
Gegner, gegen den er immun ist; der Kettenblitz springt über ihn hinweg, der Sporenturm pulsiert
nicht, wenn nur Immune in Reichweite sind (D-446). Plünderer kommen als dichter Trupp und sind
die Beute des Blitzes (Wache schwach), Flitzer und Moorhexe die der Wache, die Panzerbestie ist
gegen Blitz immun, der Falkenhorst durchschlägt ihre Rüstung. Sporlinge sind gegen die
Wachturm-Linie immun (D-449). Ohne Wachturm verliert man schon Mission 1, ohne Blitz braucht
man dort den Steinregen.

**[historisch, bis 0.71.0]** Ein Schadenstyp, keine Rüstung, keine Resistenzen im MVP.
Rüstung gegen bestimmte Türme ist ein naheliegender späterer Hebel für die
Panzerbestie, macht aber jede Balancerechnung zweidimensional. Erst wenn der
Grundloop trägt.

### Rüstung, wie gebaut (P2-10, 0.20.0)

Ab Mission 4 „Ruinenrand“ trägt die Panzerbestie Rüstung, in M1 bis M3 nicht.
Konzept: [p2-10-mission-4-ruestung](../konzepte/p2-10-mission-4-ruestung.md),
Herkunft K7. Ob M4 das bringt, entscheidet Steffen noch (Karte S8, Roadmap); bis
dahin gilt die Empfehlung **[VORSCHLAG]**.

- **Fester Abzug je Turmtreffer**, kein Prozent: Viele kleine Treffer (Blitzsprünge,
  Sporenpuls) verlieren viel, wenige große (Wachturm auf Stufe 2) wenig. Ein Anteil
  des Treffers bleibt immer (`armorMinShare`), damit kein Turm wirkungslos wird.
- **Der Steinregen durchschlägt Rüstung.** Die Fähigkeit ist das Werkzeug gegen zähe
  Ziele („aktiv eingreifen“, 05).
- **Erst die Rüstung, dann das Mondmal.** Davor gerechnet hob das Mal die Elfen in
  M4 über die Grenze der Völker (03, Messung in 04).
- Eine Schadensart, keine Resistenzen, keine Rüstung, die bricht. Der Lebensbalken
  zeigt weiter nur Leben.
