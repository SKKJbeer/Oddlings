# 07 – Oberfläche und Bedienung

Status: **[VORSCHLAG]**, soweit nicht anders markiert · Stand 27.10.2026 (umgesetzt bis 0.12.0)

Klickbare Entwürfe aller Schirme (iPhone 15, Querformat 852 × 393 pt):
[Oddlings – Spieloberfläche](https://claude.ai/artifact/PKpZrLVV42wje1isSfvB8z).
Die Entwürfe zeigen Aufteilung, Größen und Abläufe. Grafik ist Platzhalter; die
gemalten Bilder kommen aus dem Asset-Vertrag (`docs/art/asset-vertrag.md`,
Abschnitt „Oberfläche").

Maßstab für alles hier ist die Liste „AAA-Anmutung" der
[Marktanalyse](market-analysis.md#3-was-aaa-anmutung-bei-diesen-spielen-konkret-heißt):
wenige große Knöpfe, jede Handlung mit Bild, Ton und Haptik, Zahlen zählen hoch,
keine Ladezeit zwischen Mission und Ergebnis.

## 1 Grundsätze

1. **Die Karte ist der Bildschirm.** 16 × 9 Felder füllen im Querformat die volle
   Höhe (D-004). Alles andere ist klein, randständig und verschwindet, wenn es
   nicht gebraucht wird.
2. **Lesen oben, Handeln unten.** Im Querformat liegen die Daumen an den unteren
   Ecken. Anzeigen (Leben, Gold, Welle) stehen oben, häufige Knöpfe (Welle rufen,
   Tempo) unten. Pause liegt oben rechts, damit man sie nicht versehentlich trifft.
3. **Wählen am Ort.** Gebaut und verkauft wird direkt am Feld, nicht über eine
   Leiste am Rand (**[ENTSCHIEDEN]** D-031, Steffen 25.10.2026).
4. **Zweimal tippen für Gold.** Alles, was Gold kostet oder bringt, braucht eine
   Bestätigung durch zweites Tippen. Das erste Tippen zeigt die Folge
   (Reichweite, Erstattung). Kein Dialogfenster.
5. **Tippziele ≥ 44 pt**, Knöpfe im Kreismenü 54 pt.
6. **Farbe hat eine Bedeutung** und nie die einzige: Rot = Festung und Leben,
   Blau = Blitz, Grün = Sporen und verlangsamt, Orange = Gefahr und Flitzer, warmes
   Gold = Gold. Jeder Turm hat zusätzlich eine eigene Form. Kontur dunkles Braun
   `#22160F`. Quelle der Farben: `docs/art/art-direction.md`.
7. **Ein Ereignis, eine Rückmeldung.** Jede Bedienhandlung hat Bild, Ton und
   Haptik (Tabelle in Abschnitt 5).

## 2 Raster und Bildschirm

| Gerät | Bildschirm (pt) | Feld (pt) | Randstreifen je Seite | Sicherer Bereich |
|---|---|---|---|---|
| iPhone SE (3. Gen.) | 667 × 375 | 41,7 | 0 | ganzer Schirm |
| iPhone 15 | 852 × 393 | 43,7 | 76,5 | links/rechts je 59 pt, unten 21 pt |
| iPhone 16 Pro Max | 956 × 440 | 48,9 | 87 | links/rechts je 62 pt, unten 21 pt |

Folgerungen:

- **Die Szene skaliert auf volle Höhe**, das Feld ist `Höhe / 9`. Die Karte liegt
  mittig. Auf breiteren Telefonen zeigen die Randstreifen Kulisse: links die
  Höhle, aus der die Gegner kommen, rechts die Festung. Die Karte selbst liegt
  dann vollständig im sicheren Bereich.
- **Auf dem iPhone SE gibt es keinen Rand.** Das HUD muss deshalb auf der Karte
  liegen. Damit es keine Bauplätze verdeckt, reserviert jede Mission vier
  Eckbereiche (**D-030**, vorgeschlagen; Steffen hat am 25.10.2026 entschieden, erst den Spieltest WP-15 abzuwarten: Treten mit der heutigen Kopfleiste Fehltipps auf, kommt der Vorschlag wieder auf den Tisch):

| Ecke | Felder (Mission 1) | Inhalt | Warum dort |
|---|---|---|---|
| oben links | Zeile 0, Spalten 0–3 | Leben, Gold, Welle x/10 | Lesestart, weit weg von den Daumen |
| oben rechts | Zeile 0, Spalte 15 | Pause | schwer versehentlich zu treffen |
| unten links | Zeile 8, Spalten 0–1 | Nächste Welle rufen, mit Countdown-Ring | linker Daumen |
| unten rechts | Zeile 8, Spalte 15 | Tempo 1×/2× | rechter Daumen |

Die Ecken gelten **auf jedem Gerät gleich**. Sonst hätte ein Spieler mit großem
Telefon mehr Bauplätze, und Balancetests wären geräteabhängig.
Mission 1 verliert dadurch 8 von 114 Bauplätzen; der Weg berührt keine Ecke.

**Stand 0.45.0 (D-180):** Die Kopfleiste ist kein Band mehr, sondern einzelne
Holzschilder, die über dem gemalten oberen Rand der Karte schweben. Das Raster hält
dort einen Rand (`BattleStyle.boardTop`) frei, liegt also wie unter dem früheren Band;
die HUD-Ecken auf voller Kartenhöhe (D-030) bleiben bis zum Spieltest zurückgestellt.
Leben, Gold und Welle stehen links mit gemalten Symbolen, „Welle rufen“ (goldenes
Schild mit Horn), Tempo und Pause rechts ([Konzept A-5 Teil 2](../konzepte/a-5-kopfleiste-und-effektbudget.md)).

Festungsleben steht zusätzlich als kleines Schild an der Festung selbst. Wer auf
den Ausgang schaut, sieht dort, was ein Durchbruch kostet.

## 3 Schirme und Abläufe

Umgesetzte Schirmfolge (`AppFlow`, Stand 0.12.0):

```
                    (nur beim ersten Mal)
Hauptmenü ──Spielen──▶ Avatar-Aufbau ──▶ Weltkarte ──Region──▶ Kampagnenkarte ──Starten──▶ Schlacht ◀──Weiter── Pause
   │  ▲                                    │   ▲                        │
   │  │                                    │   └────── Karte ─── Ergebnis (Sieg / Niederlage) ──Nochmal──▶ Schlacht
   │  └────────────── Zurück ──────────────┤
   └── Avatarschild ──▶ Avatar-Menü ◀── Avatarschild
                        (Zurück führt dorthin, wo es geöffnet wurde)
```

Ohne Avatar führt jeder Weg zur Karte erst durch den Aufbau (D-063). Pause und
Ergebnis sind Überlagerungen der Schlacht, keine eigenen Schirme.

**Fortsetzen (P2-2, 0.22.0, D-074):** Lief beim Beenden der App eine Mission, öffnet
die App nicht im Hauptmenü, sondern direkt in dieser Mission, angehalten, mit der
Zeile „Hier warst du stehen geblieben.“ auf der Pausentafel (Karte S12, Empfehlung).
Hat ein Update die Mission geändert oder ist der Stand beschädigt, beginnt sie neu,
ebenfalls angehalten und mit Hinweis. „Zurück“ aus der Schlacht beendet die Mission;
danach gibt es nichts fortzusetzen. [Konzept](../konzepte/p2-2-fortsetzen.md)

### Hauptmenü
Gemaltes Bild links, Knöpfe rechts im Daumenbereich: großes „Spielen" (64 pt
hoch), darüber eine Karte „Weiter mit Mission 1" mit Wellenzahl und Dauer, darunter
Einstellungen (Regler für Klänge und Musik, Schalter Vibration und Hinweise in einer Zeile; P2-3, P2-8) und Mitwirkende. Unten links „Offline ·
ohne Konto" (Lücke 5 der Marktanalyse). Kein Ladebildschirm, kein Anmeldefenster.

### Schlacht und HUD
Aufteilung siehe Abschnitt 2. Weitere Regeln:

- **Welle rufen** zeigt die Nummer der kommenden Welle und einen Ring, der bis
  zum automatischen Start abläuft (D-009). Während eine Welle noch Gegner
  entsendet, ist der Knopf gedimmt.
- **Tempo** wechselt 1× ↔ 2×, bei 2× goldfarben.
- **Zahlen zählen** bei Änderungen kurz hoch oder runter; Gold blinkt orange,
  wenn ein Kauf daran scheitert; Leben wackeln bei Durchbruch.
- Lebensbalken an Gegnern nur bei Schaden, Verlangsamung als grüner Ring
  (Marktanalyse E3).
- **Einstieg ohne Erklärtext** (P2-8, K8, D-076, umgesetzt 0.24.0): Mission 1 zeigt,
  solange sie nie gewonnen wurde, zwei stille Zeichen, nur wenn der Spieler zögert:
  eine Hand tippt auf die beste Bauzelle (nach 6 s ohne Turm), danach wippt ein Pfeil
  unter „Welle 1“ und der Knopf glüht (nach 5 s am Knopf). Beim ersten Sporenfunken
  überhaupt steht unter „Sporenfunke!“ ein Satz. Jedes Zeichen einmal je Gerät, eins
  zur Zeit, fängt kein Tippen ab; Tippen auf die Karte überspringt; Pause blendet aus;
  Schalter „Hinweise“ in den Einstellungen. VoiceOver liest den Hinweis am Knopf bzw.
  an der Karte. [Konzept](../konzepte/p2-8-synergie-sichtbar.md)

### Bauen

**[ENTSCHIEDEN]** Kreismenü am Feld (D-031).

1. Freies Feld antippen → Feld wird umrandet, drei Turmknöpfe erscheinen im Bogen
   darüber (in den oberen zwei Zeilen darunter), jeweils mit Preisschild.
2. Turm antippen → der Turm steht blass an seinem Platz, der Wegabschnitt in seiner
   Reichweite leuchtet, der Kreis bleibt eine feine Linie (D-155, D-156, ab 0.44.0).
3. Denselben Turm erneut antippen → gebaut: Er wächst aus dem Boden, ein Gerüst steht
   kurz und fällt weg (kein Fallen, kein Bildschirmstoß). Anderes Feld oder leere
   Stelle → abgebrochen.
- Nicht leistbar: Knopf gedimmt, Schild orange „fehlt 30". Antippen zeigt einen
  kurzen Hinweis und gibt Warnhaptik, öffnet nichts.
- Der Bogen klappt an Rändern nach innen und weicht den HUD-Ecken aus.
- **Bauplätze** [ENTSCHIEDEN] (D-121, Steffen 08.11.2026) sind nur zu sehen, solange gebaut wird: vor der
  ersten Welle und solange ein freies Feld gewählt ist, als abgerundete helle Felder;
  belegte Felder zeigen keins. Sonst bleibt die gemalte Wiese ohne Raster (0.29.1).
  Ab 0.44.0 (D-157) nur um den Finger: voll bis 1,5 Felder um die gewählte Zelle,
  weich auslaufend bis 3 Felder; vor der ersten Welle alle gedämpft.
- **Infotafel** (D-158) legt sich dorthin, wo sie am wenigsten Weg und nie die
  Festung verdeckt; Fähigkeitsknopf und Wellenzettel bleiben frei. Jede Zeile passt
  in voller Größe (`TextFitTests`).
- **Aufwerten** zeigt vorher das Bild der nächsten Stufe blass über dem Turm; danach
  steigt eine Lichtsäule auf und der Turm streckt sich. **Spezialisieren** hat einen
  eigenen Auftritt: Der Turm sinkt in einen Wirbel und kommt in neuer Gestalt hoch.

### Wellenvorschau
Unter dem Knopf „Welle n" hängt ein Zettel (D-159, ab 0.44.0): je Gegnerart Bild und
Anzahl der nächsten Welle, höchstens drei Arten (bei zwei Eingängen vier Gruppen, A-9), eine neue Art mit rotem
Ausrufezeichen. VoiceOver: „Welle 2: 8 Plünderer, 4 Flitzer, neu: 4 Flitzer".
Ab 0.57.0 (D-236) hat der Zettel vor der Spitze und vor dem Finale einen roten Rand, die
Größe bleibt; VoiceOver: „Welle 9, Spitze: …“. Auf der Tafel am Turm heißt die Kachel eines
Turms auf einer Anhöhe „Reichweite · Anhöhe“.
Ab 0.82.0 (T-3, D-451) trägt jedes Gegnerbild unten rechts ein kleines Turmbild im goldenen
Ring: der Turm, gegen den diese Art stark ist. Keiner stark, kein Zeichen. VoiceOver:
„8 Plünderer (Blitzturm stark)“. In der Titelzeile der Turmtafel stehen die Gegner der
Mission, gegen die der Turm stark ist (grün gerahmt), und die, gegen die er nichts
ausrichtet (grau, durchgestrichen), höchstens drei je Seite (D-452). Im Kampf funkeln starke
Treffer golden und klingen hell, schwache grau und dumpf (D-453). Hinter der Kampfbilanz steht
ab 0.82.2 das Hauptziel des Turms: Bild der meistgetroffenen Gegnerart mit ihrem Anteil am
Schaden, grüner Ring bei stark, grauer bei schwach (D-455).

### Turm antippen, verkaufen
Reichweite, Infotafel auf der freien Bildschirmseite (Name, eine Zeile Rolle,
eine Zeile Zusammenspiel, z. B. „Macht Blitze stärker") und ein Knopf
„Verkaufen +56". Zweites Tippen verkauft. Die Infotafel ist der erste Ort, an dem
die Kernsynergie in Worten steht; gelernt wird sie aber im Spiel (02).

### Pause
Karte abgedunkelt, Tafel mit Stand (Welle, Leben, Gold). Großer Knopf „Weiter"
rechts im Daumenbereich, links Neu starten, Einstellungen, Aufgeben.
Die App pausiert selbst, sobald sie in den Hintergrund geht, und sichert die Mission
(P2-2). Nach einem Neustart der App steht über dem Stand eine Zeile, warum die Tafel
offen ist; sie verschwindet mit dem ersten „Weiter“.

### Ergebnis
Erscheint als Tafel über der stehenden Karte, ohne Ladezeit.

- **Sieg:** Band „Sieg!", Werte Leben übrig, Dauer, Türme gebaut (zählen hoch,
  enden exakt auf dem echten Wert). Darunter **Kombi-Bilanz** (Phase 2, aus
  Ereignissen gezählt): „23 Blitzsprünge trafen verlangsamte Gegner." Das
  belohnt Säule 1 sichtbar (Marktanalyse E2).
- **Niederlage:** Band „Die Festung ist gefallen", Wellen gehalten, Dauer, besiegte
  Gegner. Darunter **ein** Hinweis, abgeleitet aus dem, was am häufigsten
  durchgebrochen ist (z. B. Flitzer → Sporenturm an der Kurve). So lehrt die
  Niederlage, statt nur zu strafen.
- Primärknopf rechts: „Nochmal spielen" / „Nochmal versuchen". Neustart in unter
  einer Sekunde.
- Sterne kommen erst mit der Kampagne (Phase 3).

### Weltkarte (umgesetzt 0.68.0, W-1)
Große gemalte Welt mit fünf Regionen zwischen Hauptmenü und Regionskarte; seit 0.68.0
führt „Spielen“ hierher, „Weiter“ springt wie bisher direkt in die Mission. Offene Regionen
tragen ein Holzschild mit Name und Sternen, gesperrte liegen entsättigt unter Wolken. Tipp auf
eine offene Region: Wolkenflug von 1,6 s, Match-Cut in die Regionskarte (D-350); deren Knopf
„Welt“ fliegt in 1,1 s hinaus. Tipp auf eine gesperrte Region: kurzes Rütteln und eine Tafel mit
Boss und dem Satz, was sie öffnet, kein Kaufknopf (D-351). Nach dem Bosssieg reißen die Wolken
der nächsten Region einmal auf (4,6 s, überspringbar). „Bewegung reduzieren“ ersetzt Flug und
Fahrt durch Überblendungen (D-359). Konzept: [W-1](../konzepte/w-1-weltkarte.md).
Seit 0.83.0 (V-1) keine Ränder: Das Weltbild bleibt eingepasst, das gemalte Meer geht links und
rechts bis an den Rand weiter (`map_world_sea`, D-470); der Kopf zeigt nur „Menü“ und die Sterne (D-471).

### Kampagnenkarte (umgesetzt 0.7.0, gemalt 0.10.2)
Seit 0.83.0 (V-1, D-472) deckt die Karte den ganzen Schirm, die Missionstafel liegt rechts als
Blatt darüber bis an den Rand. Die Karte öffnet um den gewählten Knoten, gleitet beim Antippen
nur so weit wie nötig und lässt sich ziehen; Knöpfe und Tafel bleiben in der sicheren Fläche.
Gemalte Region 1 nach K4 (D-027): sieben Hauptmissionen mit Gabelung nach
Mission 4 (Sumpfpfad oder Ruinen, beide führen zum Boss), zwei Nebenmissionen
als Rauten, die sich ab 6 und ab 15 Sternen öffnen (gedimmt bis dahin), Bossknoten.
Sternsumme der Region oben neben dem Namen. Im Knoten steht nur die Kennung („1“, „5a“, „N1“),
der Name steht in der Tafel (0.58.1). Sterne unter erledigten Knoten. Rechts die Missionstafel: Art, Name,
Sterne, kurzer Satz, „Neu: Panzerbestie"
(seit 0.63.0 nach dem ersten Sieg darüber die Wahl „Normal“ oder „Veteran“, die Sterne folgen der Wahl, D-263) (eine Neuheit je Mission, wie in 02
und Marktanalyse 2 „Lehren ohne Text"), Starten unten rechts. Namen im Entwurf
sind Platzhalter. Umfang und Regeln stehen in [05](05-campaign-and-progression.md).
Heute spielbar ist nur Mission 1; die übrigen Knoten zeigen „in Vorbereitung“ oder
den Grund der Sperre.

### Avatar-Aufbau (umgesetzt 0.11.0, R-5)
Einmal beim ersten „Spielen“: links die beiden Völker mit Fähigkeit und Zug, rechts
Porträt und Name. Danach ist das Volk gesetzt (D-063). Einzelheiten:
[R-5](../konzepte/r-5-avatar.md).

### Avatar-Menü (umgesetzt 0.12.0, R-6; Ausrüstung 0.19.0, R-7a; Schmiede 0.21.0, R-7b)
Eigener Schirm, erreichbar über das Avatarschild im Hauptmenü und auf der Karte.
Links der Charakter (Porträt, Name, Rang als römische Ziffer, Sternbalken bis zum
nächsten Rang), rechts die Abschnitte als Reiter: „Talente“ mit je zwei Spielarten je Reihe und
„Ausrüstung“ mit drei Plätzen und ihren Stücken (gesperrte nennen ihre Herkunft,
Tippen legt an oder ab). Nach einem neuen Rang trägt das Schild „Neues Talent“, nach
einem neuen Stück „Neue Ausrüstung“; das Menü öffnet dann auf diesem Reiter.
Dritter Reiter „Schmiede“: oben der Erzbestand, darunter jedes erhaltene Stück mit
Stufe, Bonus jetzt und nach der nächsten Stufe. Der Knopf nennt Stufe und Preis
(„Stufe II · 20 Erz“) und ist gesperrt, wenn das Erz nicht reicht; auf Stufe III steht
„Höchste Stufe“. Die Ergebnistafel nennt den Ertrag („+25 Erz“). Prozente stehen mit
einer Nachkommastelle, weil Stufen halbe Prozent auseinanderliegen.
Einzelheiten: [R-6](../konzepte/r-6-avatarrang.md), [R-7](../konzepte/r-7-ausruestung.md).

## 4 Architektur

Grundlage sind die Schichten aus [architecture.md](../technical/architecture.md)
und das, was mit 0.5.0 gebaut ist ([Konzept WP-12 bis WP-14](../konzepte/wp-12-14-spielbare-mission.md)).
Die Oberfläche **erzeugt nur Befehle** und **liest nur Zustand und Ereignisse**
(Architekturregeln 2 und 3). Dieser Entwurf baut auf den vorhandenen Bausteinen
auf und legt keinen zweiten daneben.

**Stand 0.12.0:** Kreismenü (D-031), Kopfleiste mit Symbolen und Countdown-Ring,
gestaltete Pause- und Ergebnistafeln, Haptik, Schriften (UI 01, 0.6.0); Hauptmenü,
Einstellungen und Kampagnenkarte (0.7.0); Fähigkeitsknopf unten rechts (D-033,
0.8.0); Avatar-Aufbau und Avatar-Menü (0.11.0, 0.12.0). Offen bleiben die HUD-Ecken
auf voller Kartenhöhe (D-030, nach dem Spieltest). Wo die Bausteine im Code liegen:
[architecture.md §6](../technical/architecture.md#6-darstellung-und-app).

```
BattleView (SwiftUI, ZStack)
├── SpriteView(BattleScene)        Karte, Türme, Gegner, Effekte, Reichweitenkreis
├── HUD in vier Ecken              ersetzt BattleTopBar, liest BattleController
├── Kreismenü und Infotafel        ersetzt BattleMenu, liest BattleController.selection
├── Hinweise                       abgelehnte Befehle (heute Text an der Stelle)
└── Pause, Ergebnis                ersetzt BattleOverlay
```

| Baustein | Stand | Aufgabe | Test |
|---|---|---|---|
| `BoardLayout` | vorhanden | Karte einpassen, Zelle ↔ Bildschirmpunkt; eine Rechnung für Szene, Menü und Oberflächentest | vorhanden |
| `HudLayout` | vorhanden (0.6.0), reine Funktion neben `BoardLayout` | Bildschirmgröße + sichere Ränder + `BoardLayout` → Rechtecke der vier Ecken, Lage des Kreismenüs zu einer Zelle (Umklappen an Rändern und Ecken) | Für SE, 13 mini, 15, 16 Pro Max: Tippziele ≥ 44 pt, Knöpfe im sicheren Bereich, Kreismenü vollständig sichtbar, keine Überlappung mit Ecken |
| `BattleController` | vorhanden | Auswahl (Zelle, Vorschau, Turm), beobachtete Kopien von Gold, Leben, Welle, Countdown, Ergebnis, Pause, Tempo; setzt nur bei Änderung | vorhanden; neu: zweites Tippen beim Verkaufen |
| `UITheme` | vorhanden (0.6.0) | Farben, Schriften, Radien, Kontur an einer Stelle; Farben laut `art-direction.md`. Löst die UI-Farben in `BattleStyle` ab, Szenenfarben bleiben dort | Farben gleich der Art-Direction |
| `FeedbackPlayer` | vorhanden (0.6.0) | Haptik laut Tabelle 5, hängt an Ereignissen und an Controller-Handlungen | Jede Zeile der Tabelle hat einen Eintrag |
| `AudioDirector` | vorhanden (0.15.0, P2-3) | Ton laut Tabelle 5 und [Konzept](../konzepte/p2-3-ton-und-musik.md), Musik nach Lage, Regler in den Einstellungen | `SoundMapTests`, `AudioDirectorTests`, E2E `SoundE2ETests` |
| Hauptmenü, Kampagnenkarte, Avatar | vorhanden (`AppFlow`, `MainMenuView`, `CampaignMapView`, `Avatar/`) | Navigation; Ergebnis und Pause bleiben Überlagerungen der Schlacht | E2E `NavigationE2ETests`, `CampaignE2ETests`, `AvatarE2ETests` |

Abgelehnte Befehle (zu wenig Gold, Feld belegt) meldet die Simulation als
Ereignis; die Oberfläche zeigt sie nur an und prüft Gold nur lesend zum Dimmen.

Die Mission läuft weiter, während das Kreismenü offen ist (D-019).

## 5 Rückmeldung je Bedienhandlung

| Handlung | Bild | Ton | Haptik |
|---|---|---|---|
| Feld antippen | Umrandung, Bogen springt auf | leises Klicken | Auswahl (`selectionChanged`) |
| Turm vorwählen | Reichweitenkreis, Vorschau | leises Klicken | Auswahl |
| Bauen | Turm wächst aus dem Boden, Staub, Gold zählt runter | Stein setzt auf | Stoß mittel |
| Zu wenig Gold | Knopf wackelt, Gold blinkt orange, Hinweis | dumpfer Ton | Warnung |
| Verkaufen | Turm sinkt ein, Münzen fliegen zum Goldzähler | Münzen | Stoß leicht |
| Welle rufen | Band „Welle 5", Ring leert sich | Bestätigung, dann Gong zum Wellenstart | Stoß schwer |
| Durchbruch | Festung blitzt rot, Leben wackeln | Einschlag | Warnung |
| Sieg / Niederlage | Tafel mit Band | Fanfare / tiefer Akkord | Erfolg / Fehler |

## 6 Zugänglichkeit

- VoiceOver-Beschriftung für jede Zelle („Bauplatz, Zeile 3, Spalte 5"), jeden
  Knopf und den HUD-Status.
- „Bewegung reduzieren" schaltet Hochzählen und Aufspringen ab.
- Menüs folgen der Systemschriftgröße bis zur Grenze der Tafel; das HUD hat feste
  Größen, weil es Teil der Spielgrafik ist.
- Kontrast: Text auf Holz ≥ 4,5 : 1 (Creme `#FFF4DC` auf `#2E1F14`, auf dem hellen Kopf `#4A3122` über 9 : 1).
- Holzflächen haben eine Haut (`WoodSkin` in `UITheme`, R2-4): Licht von oben, Innenkante, Kontur, Dicke. Tafeln, Zeilen, Schilder und Bänder nehmen sie, keine eigene Fassung.

## 7 Schrift

Lilita One für Titel, Zahlen und Knöpfe, Nunito für Fließtext. Beide unter der
SIL Open Font License, frei auch für kommerzielle Apps, liegen als Datei in der
App (kein Nachladen, offline). Dieselbe Paarung trägt Stack & Siege.
**[ENTSCHIEDEN]** D-032 (Steffen, 25.10.2026). Dateien und Herkunft: `App/UI/Fonts/ENTSTEHUNG.md`.

## 8 Phase 2: Aufwerten, Fähigkeit, Bank

Bedienung zu den Konzepten [K1 bis K3](../konzepte/phase-2-3.md) (D-024 bis
D-026). Klickbar im Entwurf, Tafel 8. Preise und Werte im Entwurf sind
Platzhalter; die Zahlen stehen in der Missionsdatei. Alles hier folgt den
Grundsätzen aus Abschnitt 1, besonders „Wählen am Ort" (D-031) und „Zweimal
tippen für Gold".

### Turm antippen, je nach Stufe

Das Kreismenü am Turm wächst mit dem Turm. Oben liegt, was Gold kostet, unten
Verkaufen, an der Seite die Zielwahl. Liegt der Turm in den oberen zwei Zeilen,
klappt das Menü um (Kaufen unten, Verkaufen oben).

| Stufe | Knöpfe am Turm | Infotafel |
|---|---|---|
| 1 | **Aufwerten** (Preis), Verkaufen | Rolle, Zusammenspiel. Nach dem ersten Tippen auf Aufwerten: „Stufe 2: gleiche Rolle, spürbar stärker. Schaltet die Zielwahl frei." |
| 2 | **A** und **B** nebeneinander (je Bild und Preis), Zielwahl, Verkaufen | „Wähle eine Spezialisierung." Nach dem ersten Tippen auf A oder B: Name, ein Satz, wogegen sie hilft, und in Orange **„Endgültig für diesen Turm: B fällt weg."** |
| 3 | Zielwahl, Verkaufen | Name und Satz der gewählten Spezialisierung |

- **Vorschau beim ersten Tippen.** Ändert eine Spezialisierung die Reichweite
  (Falkenhorst, Moorherz), zeigt der gestrichelte Kreis schon die neue. So sieht
  man vor dem Kauf, was er abdeckt.
- **Gabelung im Bild, nicht in einer Liste.** A und B stehen links und rechts
  über dem Turm, gleich groß, mit eigenem Bild und Buchstaben. Kein Fenster mit
  zwei Karten (wie in K1 zuerst skizziert): Ein Fenster würde die Karte
  verdecken, und die Mission läuft weiter (D-019).
- **Endgültig heißt sichtbar endgültig.** Die Warnzeile steht nur bei der
  Spezialisierung, weil nur sie nicht rückgängig zu machen ist (außer durch
  Verkaufen). Aufwerten auf Stufe 2 braucht keine Warnung.
- **Stufe am Turm erkennen**, ohne ihn anzutippen: kleines Schild oben rechts,
  „II" auf Stufe 2, auf Stufe 3 der Anfangsbuchstabe der Spezialisierung in der
  Turmfarbe. Bis die Grafik (sechs neue Turmbilder, K1) da ist, trägt das Schild
  die Information allein.
- **Verkaufen** zeigt die Erstattung aus allem, was im Turm steckt (K1).

**Umgesetzt (P2-6, 0.18.0, Mission 3):** Stufe 1 → Aufwerten (Preis, zweimal tippen,
die Tafel nennt beim ersten Tippen, was Stufe 2 bringt, der Kreis zeigt schon die
neue Reichweite), Verkaufen; Stufe 2 → Zielwahl, Verkaufen. Der Titel der Tafel
heißt dann „Wachturm II“, am Turm steht das Schild „II“ und das Bild der Stufe 2
(`tower_<art>_2`). Spezialisierungen (Stufe 3) kommen mit M5/M6. Knöpfe in der
Reihenfolge Aufwerten, Zielwahl, Verkaufen im selben Bogen wie beim Bauen; die Lage
prüft `HudLayoutTests` für jede Zelle von Mission 3.

**Wahl zwischen zwei (P3-3, 0.27.0, Mission 6, D-079, Karte S15):** Auf Stufe 2 stehen
an der Stelle von „Aufwerten“ zwei Sterne nebeneinander, je mit Anfangsbuchstabe und
Preis (`specialize.<name>`). Erstes Tippen: Tafel mit Name, Satz und in Orange
„<die andere> entfällt endgültig.“, der Kreis zeigt schon die neue Reichweite. Der
andere Stern wechselt nur die Vorschau, das zweite Tippen auf denselben kauft. Ohne
Gold warnt der Stern wie Aufwerten. Bei einer einzigen Spezialisierung (M5a, M5b)
bleibt der eine Sternknopf `specialize`. Bilder statt Buchstaben kommen mit den
Turmbildern der Stufe 3.

**Turmwerte und Vergleich (UI-02, 0.29.0, D-130 bis D-132, Karte S24):** Die Tafel am
Turm zeigt vier Kacheln, vorn die Leitzahl mit Goldschimmer (Wach- und Blitzturm
Schaden/s, Blitz über die volle Kette; Sporenturm „Bremst um“), dann Schaden, Tempo
bzw. Kette, Reichweite. Darunter die Kampfbilanz („312 Schaden · 7 erledigt · seit
1:40“) und was das nächste Tippen tut. Beim ersten Tippen auf Aufwerten oder einen
Stern heißt der Titel „Wachturm → II“ bzw. „Wachturm II → Falkenhorst“, jede Kachel
zeigt alt → neu mit Schild (grün Plus, orange Minus, braun „gleich“) und einen
wachsenden Balken; die Zeile nennt, was neu ist, oder warnt „Endgültig“. Vor dem Bau
dieselben Kacheln ohne Vergleich. Liegt die hohe Tafel nirgends frei (iPhone SE, vier
Knöpfe in der Kartenmitte), kommt sie als flache Leiste. Die Bank bleibt beim Text.
[Konzept](../konzepte/ui-02-turmwerte.md).

**Panzerung (P2-10, 0.20.0, Mission 4):** Gepanzerte Gegner tragen ein graues
Schild links neben der Lebensleiste, von Anfang an, nicht erst bei Schaden (E3).
Schluckt die Panzerung einen Treffer, prallt ein heller Funke ab und der Treffer
klingt eine Quinte tiefer; beides höchstens einmal je Gegner und halbe Sekunde.
Beim ersten gepanzerten Gegner einer Mission steht kurz „Gepanzert: Steine
schlagen durch“ über ihm, einmal je Kampf, auch über einen Neustart hinweg. Keine
Haptik: Treffer kommen in Mengen.

### Zielwahl

Ein Knopf, der bei jedem Tippen weiterschaltet: **Erster → Letzter → Stärkster**.
Das Schild unter dem Knopf nennt die aktuelle Wahl, ein kurzer Hinweis bestätigt
den Wechsel. Kostet kein Gold, also kein zweites Tippen. Erst ab Stufe 2 (E5),
vorher erscheint der Knopf nicht. Die Wahl bleibt beim Spezialisieren erhalten.
Ein Ablaufmenü mit drei Einträgen wäre genauer, braucht aber zwei Tippen für die
häufigste Handlung.

### Zwergenbank

- **Bauen:** vierter Knopf im Kreismenü des freien Felds. Der Bogen bekommt vier
  Plätze (54 pt Knöpfe, Abstand reicht auf dem SE). Erstes Tippen zeigt die
  Infotafel mit Ertrag und Deckel und in Orange: „100 Gold fehlen dir vorerst."
  (bis 0.30 „Die 100 Gold fehlen dir in den nächsten Wellen.", lief über). Das ist die eigentliche Entscheidung (K3), sie soll
  beim Kauf in Worten dastehen.
- **Höchstzahl erreicht:** Knopf gedimmt, Schild „2/2" statt Preis.
- **Auf der Karte:** ein Füllbalken unter der Bank zeigt, wie viel vom Deckel
  ausgezahlt ist. Jede Auszahlung (`bankPaid`) lässt die Summe in Gold aufsteigen
  („+5“), die Bank nickt, der Goldzähler zählt hoch (E1). Keine Münzen: Die
  gehören den Kills, sonst sähe eine Bank alle vier Sekunden wie ein Treffer aus.
  Keine Vibration, aus demselben Grund.
- **Leer:** Bank wird grau und blass, „leer“ steigt einmal auf, der Balken bleibt
  voll und grau. Antippen zeigt nur „Verkaufen" und den Satz „Leer. Verkaufen
  gibt den Platz frei."
- **Infotafel einer stehenden Bank:** „Ausgezahlt 120 von 300 Gold“ und der
  Ertrag in einer Zeile. Umgesetzt in 0.16.0.
- Keine Aufwertung, keine Zielwahl (K3).

### Bonus für frühes Rufen

Der Knopf „Welle rufen" trägt neben der Wellennummer ein kleines Goldschild mit
dem Bonus, den Rufen **jetzt** brächte. Es sinkt mit dem Countdown. Beim Rufen
zählt das Gold hoch und der Hinweis nennt den Betrag. Mehr braucht es nicht: Der
Spieler sieht den Preis des Wartens, ohne dass ein Text ihn erklärt.
Umgesetzt in 0.16.0: Schild „+12“ am Knopf, beim Rufen steigt „+12“ an der
Goldanzeige auf; VoiceOver liest „Nächste Welle · 25 s · +12 Gold“.

### Festungsfähigkeit (Steinregen)

- **Platz: unten rechts**, runder Knopf 54 pt, im Bereich des rechten Daumens.
  Die Fähigkeit wird in jeder Welle gebraucht, das Tempo einmal je Mission.
  Deshalb tauschen sie in Phase 2: **Tempo rückt oben rechts neben die Pause**
  (Zeile 0, Spalten 14–15), unten rechts liegt die Fähigkeit. Die Zahl der
  freizuhaltenden Felder bleibt gleich (siehe D-030). **[ENTSCHIEDEN]** D-033 (Steffen, 25.10.2026).
- **Laden:** Der Rand füllt sich im Uhrzeigersinn golden. Bereit: voller
  Goldrand und zwei kurze Pulse, dann Ruhe (kein Dauerblinken; bei „Bewegung
  reduzieren" gar nicht).
- **Zielen:** Knopf antippen → Karte dunkelt ab, nur der Weg bleibt hell, oben
  steht „Stelle am Weg antippen". Unter dem Finger folgt ein Kreis mit der
  Wirkfläche und rastet am Weg ein. **Loslassen wirft.** Abseits des Wegs
  passiert nichts, der Hinweis sagt „Nur auf dem Weg". Erneutes Tippen auf den
  Knopf bricht ab. Ein zweites Bestätigen gibt es nicht: Die Fähigkeit kostet
  kein Gold, und Zielen muss schnell gehen.
- **Wirkung:** Erst ein Schatten (die sichtbare Verzögerung aus K2a), dann der
  Einschlag mit Staub, Stoß schwer. Gegner im Kreis zeigen das kurze Anhalten.
- Das Spiel läuft beim Zielen weiter, wie beim Kreismenü (D-019). Öffnen der
  Fähigkeit schließt ein offenes Kreismenü und umgekehrt.
- **Völker (Phase 3, K2b):** derselbe Knopf, anderes Bild. Mondmal zielt gleich
  (Kreis). Bollwerk setzt eine Mauer quer zum Weg an der Stelle, an der man
  loslässt; die Vorschau zeigt die Mauer statt des Kreises.

### Rückmeldung, Ergänzung zu Abschnitt 5

| Handlung | Bild | Ton | Haptik |
|---|---|---|---|
| Aufwerten | Turm wächst ein Stück, Schild „II" springt auf | Aufbau, höher | Stoß mittel |
| Spezialisieren | Turm wechselt das Bild mit Lichtblitz in Turmfarbe | eigener Klang je Spezialisierung | Stoß schwer |
| Zielwahl | Schild wechselt, kurzer Hinweis | Klicken | Auswahl |
| Bank zahlt aus | „+10" steigt auf, Münzen zum Zähler | leises Klimpern, gedrosselt | keine |
| Fähigkeit bereit | zwei Pulse am Knopf | heller Ton | keine |
| Steinregen | Schatten, Einschlag, Staub | Grollen, Einschlag | Stoß schwer |
| Boss erscheint (P3-4) | Banner „Der Moorkönig kommt!“, Lebensleiste oben über der Karte statt über dem Kopf, Strich an der Schildschwelle | Wellenklang tiefer | keine |
| Boss hebt den Schild | Kuppel um ihn, Leiste färbt sich, Banner „Schild! Er ruft Verstärkung.“ | Mauer, tiefer | Stoß schwer |
| Boss ruft | grüner Dunst an seiner Stelle, die Gerufenen erscheinen wie jeder Gegner | Wirken, tiefer, gedrosselt | keine |
| Schild fällt | Kuppel weg, Hinweis „Schild fällt“ | Mauer fällt, tiefer | keine |

Haptik nur für eigene Handlungen (K9); eine Bank, die von selbst zahlt, vibriert
nicht.

### Was die App dafür braucht

Kein Simulationscode in diesem Abschnitt; die Regeln baut der Haupt-Thread.
Die Oberfläche braucht dafür:

- Befehle `upgrade(tower)`, `specialize(tower, A|B)`, `setTargeting(tower, mode)`,
  `useAbility(point)` (K1, K2a). Darstellung ändert nie Zustand direkt.
- Lesbar im Zustand: Stufe, Spezialisierung, Zielwahl je Turm; Ertrag und
  Deckel je Bank; Abklingzeit der Fähigkeit; Bonus für frühes Rufen.
- Ereignisse: `towerUpgraded`, `towerSpecialized`, `bankPaid`, `bankEmptied`,
  `abilityReady`, `abilityUsed`, `abilityImpact`.
- `BattleController.selection` bekommt die Zustände `tower(stage)`,
  `armed(action)` und `aiming`. `HudLayout` legt den Bogen mit vier Plätzen und
  die Lage der Knöpfe A, B und Zielwahl fest; die Tests aus Abschnitt 4 gelten
  für die neuen Knöpfe mit.
- Grafik: sechs Spezialisierungsbilder, Stufe-2-Anbau je Turm, Bank mit voll und
  leer, Symbole für Zielwahl, Fähigkeit und die sechs Spezialisierungen
  (Abhängigkeit zum Thread „AAA-Grafik").

Vor dem ersten Code kommt dazu ein Konzept in `docs/konzepte/` mit Testplan.

## 9 Offen

- **D-030** reservierte HUD-Ecken je Mission: wartet auf den Spieltest WP-15 (Fehltipps beobachten).
- Kombi-Bilanz und Niederlagen-Hinweis: Phase 2, nach dem ersten Spieltest.
- Linkshänder-Spiegelung der unteren Ecken: Kandidat für die Einstellungen,
  erst wenn der Spieltest danach fragt.
