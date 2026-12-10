# Figuren in 3D zu Bildfolgen (FX 02)

Konzept: [docs/konzepte/fx-02-figuren-in-3d.md](../../docs/konzepte/fx-02-figuren-in-3d.md).

```
python3 -m venv $HOME/bpy && $HOME/bpy/bin/pip install bpy
$HOME/bpy/bin/python -I figur.py <modell.glb> <rig.json> <ausgabe> 192
```

- `figur.py`: Modell laden, Skelett aus `rig.json` setzen, automatisch binden,
  Folgen `walk`, `hit`, `die` als Schlüsselbilder rendern.
- `test-ork.json`: Probe mit Kenneys Ork aus „Mini Dungeon" (CC0), dessen eigenes
  Skelett absichtlich verworfen wird, um ein TRELLIS-Modell ohne Skelett
  nachzustellen. Ergebnis: [art/fx-02/probe-eigenes-skelett.jpg](../../art/fx-02/probe-eigenes-skelett.jpg).
  Der Ork kommt nicht ins Spiel.

Felder in `rig.json` über den Plünderer hinaus (FX 03, Moorkönig):
`verlauf`/`bogen` nehmen je Knochen auch eine Liste von Drehungen
(`[["y", 45], ["x", -25]]`); `bogen` geht hin und zurück (erstes und letztes Bild
in der Grundhaltung); `basis` legt eine andere Folge voll ausgeführt darunter
(der Ruf beginnt in der Schildhaltung); `splitterBis` entfernt lose Netzinseln bis
zu so vielen Punkten. `NUR=walk,shield` rendert nur diese Folgen.

Felder für A-3 ([Konzept](../../docs/konzepte/a-3-figuren-vollstaendig.md)):
`ansichten` rendert weitere Folgen mit derselben Bewegung, nur anders gedreht
(`{"walkFront": {"folge": "walk", "blick": 20}}`); `verformen` dreht Punkte oberhalb
`zVon` vor dem Binden um einen Angelpunkt (Mütze nach hinten). `drehungZ` dreht das
ganze Modell um die Hochachse, wenn TRELLIS das Gesicht nicht nach -y legt (Pilzbalg:
180; wirkt seit 0.43.0, vorher blieb das Netz unverändert). Kamerahöhe und
Sonne kommen aus `art/asset-vertrag.json` (`kamera`, `sonne`); `kameraHoehe` in
`rig.json` darf nur im Spielraum liegen. `VERTRAG=<pfad>` für Proben außerhalb
des Repos.

`folge.py` stellt den Fuß jeder Blickrichtung auf den Anker und legt danach den
Konturpass (`konturpass.py`, Breite `konturPunkte`) um jedes Bild. Darum
`angleichen.py` mit Kontur 0 aufrufen. Abnahme: `bildpaar.py <figur> <aus.jpg>`.

Blender (`bpy`) steht unter GPL und ist nur Werkzeug; gerenderte Bilder sind
davon nicht berührt. Es wird nicht in die App gebaut.

Für A-5 Teil 3 (Schütze auf dem Wachturm): Folgennamen dürfen Ziffern tragen
(`shoot0` bis `shoot7`, eine Folge je Richtung), und `BEZUG=shoot folge.py …` stellt
den Fuß nach der Folge `shoot` statt `walk`. Ein Teil des Modells, das quer liegt
(die Armbrust), dreht sich über `ruhe` an eigenen, starren Knochen mit gemeinsamem
Drehpunkt in die gewünschte Lage.

## Auf dem Boden gehen (G-1, 0.91.0)

[Konzept](../../docs/konzepte/g-1-gegner-natuerlich-bewegen.md), D-550 bis D-552.

- `"knie": 0.5` teilt jeden `bein*`-Knochen; `beugen` (Grad, in `walk`) beugt den
  Unterschenkel nur im Schwung. Richtung, Seite und Versatz wählt `figur.py`
  selbst (zwölf Proben, der Standfuß darf im Bild nicht vorwärts rutschen); fest
  vorgeben lässt es sich mit `beugenSeite` und `beugenVersatz`.
- `walk` steht in jedem Bild mit dem tiefsten Punkt auf dem Boden (`boden`, für
  andere Folgen `"boden": true`); `hub` braucht es nicht mehr. `NUR_MESSEN=1` gibt
  nur aus, wie weit die Figur je Bild über oder unter dem Boden stünde.
- `figur.py` schreibt `gang_walk.json` (Bodenpunkte je Bild), `folge.py` rechnet
  daraus mit `gang.py` die Schrittlänge in Feldern und trägt sie als `schritt` in
  `App/Battle/gangarten.json` ein; `weg` dort setzt man von Hand (Takt der Figur).
- `kette.py <figur>` fährt figur.py, angleichen.py (Vorbild und Stärke aus
  `kette.json`) und folge.py nacheinander; Arbeitsordner `/tmp/kette/<figur>`.

Figuren ohne Modell (Schattenflieger, Schildträger) bewegt `tools/figuren-2d/schnitt.py`
aus ihrem Gemälde.
