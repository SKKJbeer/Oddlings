# Figuren aus dem gemalten Standbild (2D-Schnitt, G-1, 0.91.0)

Zwei Gegner haben noch kein 3D-Modell. Damit sie trotzdem nicht als starres Bild
über die Karte gleiten (Befund G-1, D-553, D-554), bewegt `tools/figuren-2d/schnitt.py`
Teile ihres gemalten Standbilds (`art/spielfeld/<figur>-frei.png`, Herkunft dort).
Kein neues Bild, kein fremdes Modell, keine KI: nur Verformung der eigenen Malerei.

- Schattenflieger `enemy_shadowFlyer_walk` (8 Bilder): Flügelschlag. Beide Flügel
  drehen um die Schulter, die Spitzen schlagen nach, im Hochschlag verkürzt; der Körper
  hebt sich im Abschlag. Einstellung `enemy_shadowFlyer.json`.
- Schildträger `enemy_shieldBearer_walk` (8 Bilder): Marsch. Die Beine unter dem Schild
  heben sich abwechselnd, der Körper wiegt um den Standfuß. Einstellung
  `enemy_shieldBearer.json`.

Neu erzeugen: `python3 tools/figuren-2d/schnitt.py art/figuren-2d/<figur>.json`.
Bild 0 liegt wie das Standbild (gleiche Größe und gleicher Fuß), deshalb tauscht die App
ohne Sprung zwischen Standbild und Folge.
