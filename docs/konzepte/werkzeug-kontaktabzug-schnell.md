# Werkzeug: Kontaktabzug schneller und robuster (0.90.0)

Stand 10.12.2026 · D-540 bis D-543 · Thread „Wackelnde UI-Tests stabilisieren“

## Ziel

Der Job „Simulator-Probe und Kontaktabzug“ brauchte auf `main` 47 Minuten und
riss auf PR-Läufern das Limit von 60 Minuten (PR #173, #177). Steffen
(10.12.2026): robuster und schneller, ohne Qualitätsverlust.

## Befund (Lauf 48480862408 auf `main`, a428ccb)

| Schritt | Dauer |
|---|---|
| Probelauf im Simulator (vor allem `bootstatus`) | 447 s |
| Lastprobe M6a und M7 | 115 s |
| Kontaktabzug | 1911 s |
| Kontaktabzug weiterreichen (Hochladen) | 211 s (PR #177: 395 s) |

- **Der Clip kam in keiner der 18 Missionen an** („kein Clip aufgenommen“),
  kostete aber je Mission bis zu 30 s Warten auf das Ende der Aufnahme.
  `kill` beendet nur `xcrun`; die Aufnahme lief im Simulator weiter. Das
  Artefakt wog **4 GB**, davon eine einzige halb geschriebene Datei
  `m1/clip.mp4.sb-…` mit über 700 MB. Ein Video-Kodierer lief also den ganzen
  Abzug lang neben dem Spiel im Simulator.
- Vor der ersten Mission vergingen 4,5 Minuten (Pillow installieren, App-Ordner).
- Die Mappe 2-2 enthielt auch die Messung von 2-1, und `kontaktabzug.py` nahm
  die erste nach Namen, also die falsche. Ursache: erst gelöscht, dann die App
  beendet; die App schreibt ihre Messung jede Sekunde.
- Ein Bildschirmfoto braucht unter iOS 27 auf dem Läufer 5 bis 15 s.

## Umsetzung

| | Was | Entscheidung |
|---|---|---|
| 1 | Kein Clip mehr. Die fünf Bilder und die Messung bleiben, ihre Abstände auch | D-540 |
| 2 | Aufnahme als Skript `scripts/kontaktabzug-aufnehmen.py` statt Schleife in `ci.yml`, mit Zeitgrenze je Bild (60 s) und je Befehl, Dauer je Mission in der Zusammenfassung | D-541 |
| 3 | Erst die App beenden, dann alte Messungen löschen; kopiert wird nur die Messung der eigenen Mission (Kennung aus der Missionsdatei). Zwei Messungen in einer Mappe meldet `kontaktabzug.py`, statt eine zu bewerten | D-542 |
| 4 | Pillow neben dem Bauen installieren. Den Simulator dort hochzufahren (wie D-513) wurde gemessen und verworfen: Bauen 89 → 518 s, Probelauf nicht kürzer | D-543 |

Gemessen (Lauf 48510956272, PR #179): Kontaktabzug 24 statt 32 Minuten,
Hochladen 38 statt 211 bis 395 s, keine Warnung, jede Mappe mit ihrer
Messung. Schrittgrenze 35 statt 40 Minuten. Ein Bildschirmfoto braucht auf
dem Läufer weiter 10 bis 20 s; das ist jetzt der größte Posten. Nebenläufige
Fotos würden die Bilder früher in die Mission legen und die Messung kürzen,
das wäre ein Verlust an Aussage, deshalb nicht.

**Kein Qualitätsverlust**: Bilder, Zeitpunkte und Messung sind dieselben; der
Clip war seit 0.69.1 (D-404) nur noch Beiwerk und kam zuletzt nie an. Die
Messung ist jetzt sicher die der richtigen Mission.

## Abstimmung

PR #172 („Ganzen Bildschirm nutzen“) ändert die UI-Shards (Hochfahren neben
dem Bauen, D-474), dieses Paket nur den Job „Simulator-Probe und Kontaktabzug“.
Keine Überschneidung im Text der Datei außer der Zählung der Tests.

## Tests

`scripts/tests/test_kontaktabzug_aufnehmen.py` spielt den Simulator mit einem
falschen `xcrun`: fünf Bilder und eigene Messung je Mission, kein
`recordVideo`, beim Start liegt keine fremde Messung bereit (rot gesehen mit
vertauschter Reihenfolge), ein hängendes Bild kostet ein Bild und nicht den Job,
fehlende Messung wird gemeldet, die Kampagne liefert jede Mission mit Kennung.
`test_kontaktabzug.py`: zwei Messungen in einer Mappe werden gemeldet (rot
gesehen ohne Änderung). Abnahme: ein grüner CI-Lauf mit Schrittdauern.
