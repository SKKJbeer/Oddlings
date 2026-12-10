# G-1: Gegner gehen auf dem Boden, Flieger schlagen mit den Flügeln

Version 0.91.0 · Entscheidungen D-550 bis D-555 · Thread „Gegner natürlicher animieren“

## Anlass

Steffen am 10.12.2026 nach Bau 112: „Fledermäuse bewegen die Flügel nicht, und es sieht noch
aus, dass sie nicht wirklich auf der Straße laufen, sondern eher schwebend.“

## Bestandsaufnahme (alle neun Gegner, Stand 0.90)

| Gegner | Bild | Befund |
|---|---|---|
| Plünderer, Flitzer, Panzerbestie, Moorkönig, Moorhexe, Pilzbalg, Sporling | 3D-Bildfolgen (walk, walkFront, walkBack, hit, die) | schweben, rutschen |
| Schattenflieger | nur Standbild | gleitet als starres Bild, kein Flügelschlag |
| Schildträger | nur Standbild | gleitet als starres Bild, setzt nie einen Fuß |

Gemessen an den alten Bildern (`NUR_MESSEN=1 figur.py`) und in der App:

1. **Beine ohne Knie.** Jedes Bein war ein Knochen, der wie ein Pendel um die Hüfte
   schwang. Stand- und Schwungbein sahen gleich aus, beide Füße schleiften, und am Ende
   jedes Schritts sank die Figur bis 4,5 % ihrer Höhe in den Boden (Pilzbalg), dazu
   hob `hub` das Becken. Es gab keinen Fuß, der fest stand.
2. **Schritt zu weit.** Die App schaltete das Laufbild alle 0,24 Felder weiter. Der Fuß
   kommt im Bild aber nur 0,03 bis 0,09 Felder weit. Den Rest glitt er über den Boden:
   beim Plünderer 62 %, bei der Panzerbestie 87 %. Das ist das Schweben.
3. **Hüpfen über der Straße.** `framedGait` hob die ganze Figur je Schritt an, samt
   Standfuß, und der Schatten schrumpfte dabei um 30 %. Das liest sich als Flug.
4. **Nur weicher Schatten.** Ohne dunkle Stelle unter den Füßen steht eine Figur aus 30°
   Kamerahöhe nicht auf der Straße.
5. **Flieger und Schildträger ohne Bildfolge** (siehe oben).

## Lösung

### Grafikkette (tools/figuren-3d)

- **Knie (D-550).** `rig.json` bekommt `"knie": 0.5`: jeder `bein*`-Knochen wird geteilt,
  der Unterschenkel beugt sich nur im Schwung (`beugen`, Grad). Richtung, Seite und
  Versatz der Beugung wählt `figur.py` selbst: Es probiert zwölf Möglichkeiten und nimmt
  die, bei der der Standfuß im Bild nicht vorwärts rutscht (`gang_guete`). Von Hand lag
  die Richtung zweimal falsch.
- **Boden-Fang (D-550).** Bei `walk` setzt `figur.py` die Figur in jedem Bild mit dem
  tiefsten Punkt auf den Boden (`erden`): Der Standfuß steht, die Figur sinkt nie ein,
  `hub` entfällt. Die Schwünge sind weiter (×1,4, höchstens 45°), damit der Schritt länger
  wird.
- **Gemessener Schritt (D-551).** `figur.py` schreibt die Bodenpunkte jedes Bilds nach
  `gang_walk.json`; `folge.py` rechnet daraus, wie weit der Standfuß je Schritt im fertigen
  Bild zurückwandert, und schreibt `schritt` in Feldern nach `App/Battle/gangarten.json`.
  `kette.py` fährt figur.py → angleichen.py → folge.py für eine Figur in einem Aufruf
  (D-552), Vorbild und Stärke stehen in `kette.json`.

### App

- **Weg je Art (D-551).** `Gangarten` liest `gangarten.json`. `weg` ist die Strecke, nach
  der die App das Laufbild weiterschaltet. Mit `weg = schritt` stünde der Fuß ganz still,
  aber die Beine sind kurz: Der Flitzer müsste 35 Schritte je Sekunde machen. `weg` ist
  deshalb so gewählt, dass der Takt zur Figur passt; was bleibt, ist `gleiten = 1 − schritt/weg`:

| Gegner | schritt | weg | Takt (Schritte/s) | gleiten (mit dem alten Weg 0,24) |
|---|---|---|---|---|
| Plünderer | 0,092 | 0,143 | 7,0 | 36 % (62 %) |
| Flitzer | 0,068 | 0,22 | 10 bis 11,8 | 69 % (72 %), mit Flugphase |
| Panzerbestie | 0,031 | 0,12 | 5,0 | 74 % (87 %) |
| Moorkönig | 0,057 | 0,12 | 2,9 | 52 % (76 %) |
| Moorhexe | 0,035 | 0,11 | 5,5 | 68 % (85 %) |
| Pilzbalg | 0,071 | 0,14 | 5,0 | 49 % (70 %) |
| Sporling | 0,042 | 0,175 | 11,4 | 76 % (82 %), mit Flugphase |
| Schattenflieger | – | 0,14 | 3,9 Flügelschläge | – |
| Schildträger | – | 0,20 | 3,5 | – |

  Kein Spielwert: Die Zahlen liegen bei der App, wie `kampfplatzlicht.json`.
- **Kein Hüpfen (D-550).** `framedGait` hebt die Figur nicht mehr; der Fuß steht im Bild.
  Nur Flitzer und Sporling rennen mit einer kurzen Flugphase (0,035 bzw. 0,025 Felder), in
  der der Schatten leicht schrumpft (`shadowPulse` 0,15 statt 0,3). Wiegen und Stauchen auf
  30 %, keine Vorneigung: Die Bilder neigen selbst.
- **Kontaktschatten (D-555).** Unter jedem Läufer ein enger, dunkler Fleck (`contactShadow`,
  Breite 0,42 der Figurenhöhe, Deckkraft 0,5) über dem weichen Schatten; gleiche Tiefe wie
  der weiche, damit SpriteKit alle Schatten in einem Aufruf zeichnet. Flieger haben keinen.

### Schattenflieger und Schildträger (D-553, D-554)

Beide haben kein 3D-Modell. Ein Modell über TRELLIS bräuchte das Hochladen des Gemäldes zu
Hugging Face, das ist Steffens Freigabe. Bis dahin bewegt `tools/figuren-2d/schnitt.py`
Teile des eigenen Gemäldes:

- **Schattenflieger:** Beide Flügel drehen um die Schulter (30°), die Spitze schlägt nach,
  im Hochschlag wird der Flügel verkürzt, der Körper hebt sich im Abschlag. Ohren, Körper und
  Laterne sind geschützt.
- **Schildträger:** Die Beine unter dem Schild heben sich abwechselnd, der Körper wiegt um
  den Standfuß, der Schild bleibt ruhig vorn.

Gerechnet wird rückwärts (jeder Zielpunkt sucht seine Quelle), bilinear auf
vormultiplizierten Farben, Bild 0 liegt wie das Standbild. Acht Bilder `walk`, keine
Blickrichtungen: Die Szene fällt für vorn und hinten auf die Seite zurück.

## Was bleibt

- Gleiten über 50 % bei den kurzbeinigen Figuren. Weniger ginge nur mit längeren Beinen
  (neue Modelle) oder mit schnellerem Takt, der flimmert.
- Echte 3D-Modelle für Flieger und Schildträger: Steffen hat sie auf Karte S59 gewählt (10.12.), sie folgen als 0.91.x über TRELLIS.

## Tests

- `GangartenTests` (App): Einlesen, jede Figur mit Laufbildern hat eine Gangart, 3D-Figuren
  gemessen, `weg ≥ schritt`, Gleiten höchstens 80 % (Plünderer unter 40 %), Takt in jeder
  Mission der Welt zwischen 1,5 und 12 Schritten je Sekunde, kein Heben außer bei Flitzer und
  Sporling, Kontaktschatten nur am Boden.
- `BattleSpritesTests`: Flieger und Schildträger haben acht Laufbilder in Standbildgröße.
- `tools/art-check`: Folgen vollständig, Herkunft, Anker, Kontur, Zielmaßstab;
  `tests/test_gang.py` prüft `schritt_px` und den Rücklauf des Standfußes.
- E2E: der Kontaktabzug jeder Mission (A-1) zeigt die neuen Bilder; `FlyerE2E` bleibt grün.
