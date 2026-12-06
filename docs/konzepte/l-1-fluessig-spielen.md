# L-1: Flüssig spielen – Ruckeln finden und beheben (0.67.0)

Stand 06.12.2026 · D-300 bis D-309 · Anlass: Steffen hat Region 1 durchgespielt („soweit
gut“), in einem Durchgang wurde es ruckelig. Mission, Welle und Gerät sind nicht mehr
bekannt. Damit ist auch die seit WP-01 offene Leistungsmessung (Karte S4) dran.

## Ziel

Jede Mission der Region läuft auf jedem iPhone mit iOS 17 in 60 Bildern je Sekunde, auch
in der letzten Welle, auf Veteran und bei 2×. Ruckeln heißt hier: ein einzelnes Bild,
das deutlich länger braucht als die anderen. Der Mittelwert allein sagt das nicht; ein
Spiel mit 58 fps im Mittel und einem 180-ms-Bild je Welle fühlt sich schlechter an als
eines mit 55 fps ohne Ausreißer.

Zielwerte (D-300):

| Größe | Ziel | Grenze in der CI (Simulator) |
|---|---|---|
| Bildrate im Mittel | 60 fps | ≥ 30 fps (wie bisher, der Simulator rechnet anders) |
| Bilder über 25 ms („Stocker“) | höchstens 1 je Minute | gemeldet, nicht hart |
| Bilder über 50 ms („Ruckler“) | 0 im laufenden Spiel | gemeldet, nicht hart |
| Rechenzeit der Szene je Bild (ohne Zeichnen) | unter 4 ms auf dem Gerät | App-Test: Mittel und 99. Perzentil je Mission |

## Was schon gemessen ist

- **Simulation:** alle 9 Missionen, Normal und Veteran, jede Bauweise des Labors, Bot bis
  zum Ende: im Mittel 0,003 bis 0,013 ms je Takt, das längste 3 ms (einmalig, Linux,
  Release). Höchstwerte: 135 Gegner gleichzeitig (M6a Veteran) und 289 Ereignisse in
  einem Takt. **Die Simulation ist nicht die Ursache**; die Ereignismengen sind es
  vielleicht (jedes Ereignis startet Effekt und Ton).
- **CI-Probelauf** (Bau 92, Mission 1, Vorführung bei 3×, Debug-Bau): 52,7 fps im Mittel,
  **längstes Bild 185,9 ms** nach drei Sekunden Anlauf. Ein Bild von fast 0,2 s mitten im
  Spiel ist genau das, was Steffen als Ruckeln beschreibt.

## Verdächtige (vor der Messung)

| | Verdacht | Warum | Wirkung |
|---|---|---|---|
| H1 | **Bilder werden erst beim ersten Zeigen geladen** | `SKTexture(imageNamed:)` lädt die Atlasseite erst, wenn eine Figur sie braucht. Der erste Flitzer, die erste Moorhexe und der Moorkönig (90 Bilder, 23 MB) kommen mitten in der Welle | einzelne Ruckler beim ersten Auftritt jeder Art |
| H2 | **Musikwechsel auf dem Hauptfaden** | `AVAudioPlayer(contentsOf:)` und `prepareToPlay` laufen beim Start der letzten Welle und beim Ende im Bildtakt | ein Ruckler genau zur letzten Welle |
| H3 | **Jede Goldzahl wird neu gezeichnet** | `OutlinedText` zeichnet Schrift, Kontur und Schatten mit Core Graphics in dreifacher Auflösung und lädt eine neue Textur hoch, bei jeder Beute und jedem Zuwachs einer gesammelten Zahl | Stocker, wenn viele Gegner sterben |
| H4 | **Zu viele Zeichenaufrufe je Gegner** | Jeder Gegner hat eine eigene Tiefe; darin wechseln Schatten (Leuchttextur), Figur (Atlas), Lebensleiste (ohne Textur) und Panzerschild (`SKShapeNode`). SpriteKit kann Gegner untereinander so nicht bündeln: bei 100 Gegnern mehrere hundert Aufrufe | niedrige Bildrate in späten Wellen, vor allem auf älteren Geräten |
| H5 | **Ein Ausschnitt (`SKCropNode`) je Turm** | Das Gras vor dem Turmfuß (D-202) ist ein Maskenschnitt. Jeder Schnitt kostet einen eigenen Durchgang mit Schablone | späte Missionen mit 30 bis 44 Türmen |
| H6 | **Effektlisten werden linear durchsucht** | `animate(key:)` sucht bei jedem Treffer die ganze Liste laufender Bewegungen ab; bei 300 Ereignissen in einem Takt und vielen hundert Bewegungen wächst das quadratisch | Stocker bei großen Treffern (Steinregen, Ketten) |
| H7 | **Leere Bilder werden mitgezeichnet** | Aufblitzen und Blickwechsel liegen als unsichtbare Kopie (Deckkraft 0) an jeder Figur | weitere Zeichenaufrufe ohne Bild |

## Messen, bevor behoben wird (D-301, D-302)

1. **Phasen je Bild.** Die Szene misst jedes Bild in Abschnitten: Simulation, Effekte der
   Ereignisse, Abgleich der Figuren, Effekt-Uhr, Oberfläche. Für Instruments stehen die
   Abschnitte als Signposts im Protokoll (`OSSignposter`, Kategorie `Bild`); das kostet
   ausgeschaltet nichts und gilt auch im Release-Bau. Damit lässt sich ein Ruckler am
   Gerät einer Ursache zuordnen.
2. **Ruckler zählen.** `FrameStats` bekommt das 95. und 99. Perzentil, die Zahl der Bilder
   über 25 ms und über 50 ms. Die Leistungsprobe der CI schreibt sie mit, dazu für jeden
   Ruckler, welche Phase am längsten lief und was in dem Bild geschah (neue Gegnerart,
   Musikwechsel, Zahl der Ereignisse).
3. **Lastprobe.** Die CI spielt die beiden vollsten Missionen (M6a mit den meisten
   Gegnern, M7 mit dem Boss) in der Vorführung auf der Veteran-Stufe im dreifachen
   Zeitraffer, misst 40 s und schreibt Werte und Ruckler mit Ursache in den Bericht. Alle
   neun Missionen laufen weiter im Kontaktabzug. Der Simulator ist kein iPhone; er zeigt
   Ausreißer und Verläufe, nicht die echte Rate. Ein Vorspulen bis zur letzten Welle
   gibt es in der Vorführung nicht; das wäre ein eigener Startweg, den nur die Probe
   bräuchte.
4. **Rechenzeit im App-Test.** Ein App-Test spielt die schwersten Missionen ohne Bildschirm
   (`BattleScene.frame`) und misst die Rechenzeit der Szene je Bild. Er hält die Größe der
   Szene fest: Zahl der Knoten je Gegner, kein `SKCropNode`, keine `SKShapeNode` je Gegner.
5. **Bildrate am Gerät.** In den Einstellungen unter „Leistungsprobe“ ein Schalter
   „Bildrate“ (D-303): klein in der Ecke Bildrate und Zahl der Ruckler, damit
   Steffen beim nächsten Ruckeln sieht, wo es passiert. Werkzeug, kein Spielinhalt; aus
   als Voreinstellung.

## Beheben (D-304 bis D-309)

Reihenfolge nach erwartetem Gewinn; jeder Schritt mit Test.

- **D-304 Bilder vorladen.** Beim Aufbau der Szene lädt `BattleSprites.preload(for:)` alle
  Bildfolgen der Gegner, die in den Wellen der Mission vorkommen (samt Boss, Sporling aus
  dem Pilzbalg), die Türme und Spezialisierungen, die gebaut werden können, und die
  Effekte, mit `SKTexture.preload`, bevor die erste Welle kommt. Ein Test prüft, dass jede
  Art aus den Wellen im Vorrat steht.
- **D-305 Musik vorbereiten.** Die Spieler für Schlusswelle, Sieg und Niederlage entstehen
  beim Start der Schlacht (`AudioDirector.startBattle` → `prepareMusic`), also im Aufbau
  und nicht mitten in der Welle; der Wechsel nimmt nur noch den fertigen Spieler.
- **D-306 Schrift einmal je Text.** `OutlinedText` hält einen Vorrat an Texturen je Text,
  Größe und Farbe (höchstens 128, läuft er über, beginnt er von vorn). „+5“ wird einmal
  gezeichnet.
- **D-307 Gleiches zu Gleichem.** Die Teile eines Gegners bekommen eine Tiefe, die weiter
  reicht als die Tiefe zwischen zwei Gegnern (die liegt zwischen 0 und 1): Schatten und
  Sporenschimmer −3 und −2, Lebensleiste und Panzerschild +2, Mal und Sterne +3 und +4.
  SpriteKit sortiert mit `ignoresSiblingOrder` nach Gesamttiefe; so liegen alle Schatten
  hintereinander und werden gebündelt, ebenso alle Leisten. Das Panzerschild wird ein Bild
  (einmal je Größe gezeichnet) statt einer Vektorform. Eigene Ebenen wären dasselbe mit
  mehr Umbau: Die Teile müssten der Figur in jedem Bild nachgeführt werden.
  *Verworfen:* Unsichtbares verbergen (H7). Aufblitzen und Blickwechsel werden im selben
  Bild sichtbar, in dem ihre Bewegung beginnt; ein vergessenes Aufdecken ließe den Treffer
  still verschwinden, und eine Textur mit Deckkraft 0 kostet kaum. *Zurückgestellt:* ein
  Laufzeitatlas der Effektbilder; erst wenn die Lastprobe die Effekte als Engpass zeigt.
- **D-308 Gras als fertiges Bild.** Das Gras vor dem Fuß wird beim Bau einmal aus
  Bodenausschnitt, Schatten und Maske zu einem Bild zusammengesetzt (Core Graphics), statt
  in jedem Bild durch eine Maske geschnitten. Gleiches Aussehen, ein Sprite.
- **D-309 Effektliste mit Schlüssel.** Je Knoten und Schlüssel zählt ein Verzeichnis die
  Fassung hoch; eine ersetzte Bewegung erkennt der nächste Schritt an der alten Nummer und
  lässt sie fallen (ohne Ende, ohne Rückgabe in den Vorrat, wie vorher beim Entfernen).
  Ersetzen kostet ein Nachschlagen statt einer Suche durch alle laufenden Bewegungen.

Was die Messung als unwichtig zeigt, fällt weg; was sie zusätzlich findet, kommt dazu und
wird hier nachgetragen.

## Sicherheit und Architektur

Keine neuen Abhängigkeiten. Die Simulation bleibt unberührt (Architekturregel 1);
gemessen wird nur in der Darstellung. Die Signposts schreiben keine Spieldaten, nur
Abschnittsnamen. Die Leistungsanzeige liest die Bildzeiten, sie ändert nichts am Spiel.

## Testplan

- Kern: unverändert grün (keine Regeländerung).
- App-Tests: Vorrat enthält jede Art jeder Mission (D-304); gleicher Text gibt dieselbe
  Textur (D-306); Gegnerschatten liegen in der Schattenebene und folgen der Figur, kein
  `SKShapeNode` am Gegner (D-307); kein `SKCropNode` am Turm, Gras als ein Sprite
  (D-308); Ersetzen mit Schlüssel lässt genau eine Bewegung stehen (D-309); `FrameStats`
  zählt Stocker und Ruckler und rechnet Perzentile richtig; Rechenzeit je Bild der Szene
  in M6a und M7 (Veteran, 2×, bis 200 s Bild) im Mittel unter 8 ms, p99 unter 50 ms
  (`PerformanceTests`).
- E2E: Bildrate ein (`--e2e-bildrate`), Welle rufen, die Anzeige zeigt eine gemessene
  Bildrate; ohne Schalter ist sie nicht da (`HUDE2ETests`). Lastprobe M6a und M7 auf der
  Veteran-Stufe im Simulator (CI-Schritt „Lastprobe“), Werte und Ruckler mit Ursache im
  Bericht des Laufs. Die Probe aller neun Missionen läuft weiter im Kontaktabzug.
- Gegenprobe: jeder neue Test einmal rot gesehen.

## Offene Punkte

- Ob das Ruckeln bei Steffen eine der Ursachen oben war, zeigt erst das Gerät. Mit der
  Anzeige aus D-303 sieht er beim nächsten Mal Mission und Welle.
- Qualitätsstufen (weniger Effekte auf alten Geräten) nur, wenn die Messung nach diesen
  Schritten noch Bedarf zeigt; das wäre eine Entscheidung für Steffen.
