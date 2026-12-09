# V-1: Den ganzen Bildschirm nutzen

**Stand:** 09.12.2026 · **Version:** 0.83.0 · **Entscheidungen:** D-470 bis D-473

## Anlass

Steffen am 09.12.2026 mit drei Bildschirmfotos vom iPhone 15: „Ich hab überall so Ränder
und kein volles Erlebnis über den ganzen Screen. Nutze die komplette Screengröße sinnvoll
und ansprechend aus.“

## Befund (iPhone 15 quer, 852 × 393 pt, sichere Fläche links und rechts je 59, unten 21)

| Schirm | Was man sieht | Ursache |
|---|---|---|
| Weltkarte | dunkle Balken links und rechts, je gut 110 pt | Weltbild 16:10 eingepasst (D-213), die Ansicht ließ die sichere Fläche links und rechts aus; dahinter nur die Farbe `WorldStyle.sea`, dunkler als das gemalte Meer |
| Hauptmenü | brauner Streifen am unteren Rand | Bild ignorierte nur die sichere Fläche links und rechts, unten (Home-Leiste, 21 pt) lag die Holzfarbe |
| Regionskarte | Karte klein, ringsum unscharfer, dunkler Wald | Karte 16:10 eingepasst in die Fläche links der Tafel (rund 450 × 393), Rest gefüllt mit demselben Bild weich und abgedunkelt (D-213) |
| Kampfplatz | kein Rand | gemalter Überstand (`groundMargin`, D-180) reicht auf jedem iPhone bis an den Rand; jetzt für jede Mission und fünf Formate geprüft |
| Avatar, Einstellungen | kein Rand | `PaintedBackdrop` ignoriert die sichere Fläche schon |

Auf den Schirmen mit Rand galt bisher „eingepasst, nie beschnitten“, damit kein Knoten und
keine Region fehlt. Das bleibt das Ziel; erreicht wird es jetzt ohne Ränder.

## Grundsatz (D-470)

**Bilder reichen bis an jeden Rand, Bedienung bleibt in der sicheren Fläche.** Hintergrund
und Karten ignorieren die sichere Fläche (Dynamic Island, Home-Leiste), Knöpfe, Schilder und
Tafeln rechnen sie als Abstand ein. Kein Schirm zeigt eine leere Farbfläche als Rand.

## Umfang

| Schirm | Änderung |
|---|---|
| Hauptmenü | Bild und Verlauf als Hintergrund über den ganzen Schirm, auch unter die Home-Leiste |
| Weltkarte | **Meer seitlich verlängert** (D-470): neues Bild `map_world_sea`, dieselbe Leinwand auf 2,4:1. Das Weltbild bleibt eingepasst und ganz zu sehen, links und rechts geht das Meer weiter. Kopfleiste: „Menü“ links, Sterne rechts, kein Titel (D-471) |
| Regionskarte | **Karte randlos, Tafel darüber** (D-472): das Kartenbild deckt den ganzen Schirm, die Missionstafel liegt rechts als Blatt mit Schatten darüber und reicht bis an den Rand. Die Karte legt sich beim Öffnen um den gewählten Knoten, gleitet beim Antippen eines Knotens so weit, dass er frei steht, und lässt sich mit dem Finger ziehen |
| Kampfplatz | unverändert; neue Prüfung für alle Missionen auf fünf Formaten |

Nicht im Umfang: neue Malerei der Regionskarten (das Bild bleibt 16:10), iPad.

## Architektur

### Weltkarte

- `art/karten/welt/meer.py` (neu, läuft am Ende von `weltkarte.py`): nimmt das fertige
  Weltbild, je Seite einen Streifen von 1,2 % der Breite vom Bildrand (dort ist nur Meer),
  ersetzt Wolkenreste darin zeilenweise, spiegelt ihn hin und her bis zur neuen Kante und
  zeichnet ihn mit dem Abstand zur Naht weicher, dunkler und zeilenweise glatter. Ergebnis
  `map_world_sea` (@3x 2050 × 854, halbe Auflösung genügt, weil die Seiten weich sind).
- `WorldFlight.canvasRect(around:canvasAspect:)` (rein): Leinwand um das eingepasste Weltbild,
  gleiche Höhe und Mitte. `imageRect` bleibt, damit Regionen, Weg und Match-Cut unverändert
  rechnen. `WorldMapView` zeichnet die Leinwand unter das Weltbild und ignoriert die sichere
  Fläche ganz; Kopfleiste und Infotafel nehmen deren Abstände aus dem `GeometryProxy`.
- Abwägung: Das Weltbild beschneiden (Füllen statt Einpassen) hätte auf dem iPhone 15 gut ein
  Viertel der Höhe gekostet, Schilder oben und unten wären abgeschnitten. Ein neu gemaltes
  breiteres Weltbild hätte den Match-Cut-Abgleich aller Regionskarten neu verlangt. Das
  verlängerte Meer ändert am Weltbild nichts.

### Regionskarte

- `RegionCamera` (neu, rein, `App/Campaign/RegionCamera.swift`): Bildgröße deckt den Schirm
  (`max(Breite, Höhe × 1,6)`), freie Fläche zwischen sicherer Fläche links und Tafel rechts,
  Grenzen der Bildecke: oben und unten deckt das Bild immer; rechts darf es unter die Tafel
  zurückweichen, nie davor; links höchstens um die sichere Fläche herein, damit der erste
  Knoten nicht unter der Dynamic Island liegt. Den Streifen davor füllt die Karte gespiegelt
  und zum Rand hin abgedunkelt, ohne Naht.
- `centered(on:)`: Lage beim Öffnen, gewählter Knoten mittig in der freien Fläche.
  `revealing(_:from:margin:)`: kleinste Verschiebung, die einen Knoten frei stellt; liegt er
  schon frei, bleibt die Karte stehen (ein Tippen zieht den Knoten nicht unter dem Finger weg).
- `CampaignMapView`: ein `GeometryReader` über den ganzen Schirm, Bildecke als `@State`
  (`nil` = Lage beim Öffnen), Ziehen per `DragGesture` ab 8 pt, Tafel `MissionPanel` mit
  Breite `panelWidth + sichere Fläche rechts`, Kennung `map.panel`.
- **Match-Cut (D-345) bleibt:** `AppFlow.arrivalNode(in:)` nennt den Knoten, der beim Betreten
  gewählt ist (eine Stelle für `enterRegion` und die Fahrt). `WorldFlight.target(in:leading:trailing:focus:)`
  rechnet mit derselben `RegionCamera` wie die Regionskarte; die Fahrt landet genau auf dem
  Bild, mit dem die Karte aufgeht.
- Wer darf was: `RegionCamera` rechnet nur; die Ansicht hält die Lage; der `AppFlow` hält nur
  die Wahl des Knotens wie bisher. Die Lage der Karte ist Darstellung und wird nicht gespeichert.

## Bedienentscheidungen

- **D-472, entschieden von Steffen** (Karte S54, 09.12.2026, „Karte randlos, Tafel darüber“). Zur Wahl standen: randlos mit Tafel darüber (Empfehlung),
  Tafel erst beim Antippen, oder alle Knoten immer sichtbar mit weichem Waldrand. Gebaut ist die
  Empfehlung; „Spielen“ bleibt eine Berührung entfernt wie bisher. Wählt Steffen anders, wird
  die Regionskarte umgebaut, Weltkarte und Menü bleiben.
- Knoten unter der Tafel erreicht man durch Ziehen. Beim Öffnen liegt immer der gewählte
  Knoten frei, und die Kampagne läuft von links nach rechts: Der nächste offene Knoten wird beim
  Betreten gewählt und steht damit frei.
- „Bewegung reduzieren“: Das Gleiten zum Knoten ist eine kurze Federbewegung wie die übrigen
  Tafeln; es gibt keine neue Daueranimation.

## Sicherheit

Keine neuen Eingaben von außen, kein Netz, keine neue Bibliothek. Das neue Bild entsteht aus
dem vorhandenen Weltbild im Repository.

## Testplan

| Ebene | Test | Was er hält |
|---|---|---|
| App-Tests | `FullScreenTests` | fünf iPhone-Formate (SE, 15, 15 Pro Max, 16 Pro, 17 Pro Max): Meer deckt den Schirm, Weltbild ganz sichtbar; Regionskarte deckt den Schirm in jeder gezogenen Lage, nie verzerrt; jeder Knoten jeder Region öffnet frei neben Tafel und Dynamic Island; Gleiten nur so weit wie nötig; Kampfplatz jeder Mission bis an jeden Rand |
| App-Tests | `WorldMapTests.testCameraLandsRegionOnTheRegionMap` | Match-Cut mit der neuen Kamera |
| E2E | `FullScreenE2ETests` | Bildschirmfoto von Hauptmenü, Weltkarte und Regionskarte: an keiner der vier Kanten eine einfarbige Fläche (D-473); Kopfleiste der Weltkarte ohne Überlappung; Tafel bis an den rechten Rand; Ziehen holt den Moorkönig hervor |
| E2E | `E2EApp.tapNode` | alle Tests tippen Knoten wie ein Spieler und ziehen die Karte, wenn der Knoten unter der Tafel liegt |
| Bild | `art-check` `test_meer_verlaengert_das_weltbild_ohne_naht` | Seitenverhältnis 2,4:1, Naht ohne Sprung, außen nur Meer ohne Wolke |

Rot gesehen: Die Kantenprüfung gegen einen einfarbigen Rand ergibt 0 (Balken der alten
Weltkarte, Streifen des alten Hauptmenüs); die Nahtprüfung gegen die alte Farbe
`WorldStyle.sea` liegt bei über 30 Stufen.

## Offen

- Am Gerät ansehen: Wirkt der gespiegelte Waldstreifen links auf iPhones mit Dynamic Island
  natürlich? Gemessen ist nur, dass er da ist.
