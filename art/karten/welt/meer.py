"""Meer um die Weltkarte (D-470): das Weltbild seitlich ins offene Meer verlängert.

Aufruf aus der Wurzel: python3 art/karten/welt/meer.py (läuft auch am Ende von weltkarte.py)

Das Weltbild hat 16:10, ein iPhone quer bis 19,5:9. Statt Balken links und rechts
liegt darunter `map_world_sea`: dieselbe Leinwand auf 2,4:1 verbreitert. Die Mitte ist
das Weltbild selbst (in der App vom scharfen Weltbild verdeckt), die Seiten sind Meer:

1. Je Seite ein schmaler Streifen vom Bildrand (1,2 % der Breite, dort ist nur Meer),
   Wolkenreste darin zeilenweise aus den Nachbarzeilen ersetzt.
2. Der Streifen hin und her gespiegelt bis zur neuen Kante: kein Sprung an der Naht.
3. Mit dem Abstand zur Naht stärker weichgezeichnet, leicht abgedunkelt und zeilenweise
   geglättet: Das Meer verliert sich wie unter Dunst, kein Muster wiederholt sich sichtbar.

Weil die Seiten weich sind, genügt halbe Auflösung (@3x 2049 x 854).
"""
import json
import os

import numpy as np
from PIL import Image, ImageFilter

WURZEL = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
KATALOG = os.path.join(WURZEL, "App/Assets.xcassets/Maps")
WELTBILD = os.path.join(KATALOG, "map_world.imageset/map_world@3x.jpg")
# Seitenverhältnis der Leinwand: deckt jedes iPhone quer (bis 19,5:9 = 2,17) mit Reserve.
LEINWAND = 2.4
STREIFEN = 0.012
ABDUNKELN = 0.28
GLAETTEN = 0.35
UNSCHAERFE = (8, 22, 50, 100)


def entwolken(streifen):
    """Zeilen mit Wolke im Randstreifen durch Meer aus den Nachbarzeilen ersetzen."""
    mn, mx = streifen.min(axis=2), streifen.max(axis=2)
    satt = (mx - mn) / (mx + 1)
    wolke = np.clip((mn - 95) / 60, 0, 1) * np.clip(1 - (satt - 0.2) / 0.25, 0, 1)
    wolke = np.asarray(Image.fromarray((wolke * 255).astype(np.uint8))
                       .filter(ImageFilter.MaxFilter(21)).filter(ImageFilter.GaussianBlur(14))).astype(np.float32) / 255
    betroffen = wolke.max(axis=1) > 0.03
    sauber = streifen.copy()
    gut = np.where(~betroffen)[0]
    if len(gut) == 0:
        return streifen
    for y in np.where(betroffen)[0]:
        oben, unten = gut[gut < y], gut[gut > y]
        if len(oben) and len(unten):
            o, u = oben[-1], unten[0]
            t = (y - o) / (u - o)
            sauber[y] = streifen[o] * (1 - t) + streifen[u] * t
        else:
            sauber[y] = streifen[oben[-1] if len(oben) else unten[0]]
    sauber = np.asarray(Image.fromarray(sauber.astype(np.uint8)).filter(ImageFilter.GaussianBlur(4))).astype(np.float32)
    return streifen * (1 - wolke[..., None]) + sauber * wolke[..., None]


def seite(streifen, breite):
    """Streifen (Spalte 0 an der Naht) auf `breite` Spalten verlängern."""
    hoehe, s = streifen.shape[:2]
    sauber = entwolken(streifen)
    spalten = np.arange(breite) % (2 * s)
    spalten = np.where(spalten < s, spalten, 2 * s - 1 - spalten)
    roh = sauber[:, spalten]
    bild = Image.fromarray(np.clip(roh, 0, 255).astype(np.uint8))
    stufen = [roh] + [np.asarray(bild.filter(ImageFilter.GaussianBlur(r))).astype(np.float32) for r in UNSCHAERFE]
    t = np.linspace(0, 1, breite)[None, :, None]
    lage = np.clip(np.sqrt(t) * 1.2, 0, 1) * (len(stufen) - 1)
    aus = np.zeros_like(roh)
    for i, stufe in enumerate(stufen):
        aus += stufe * np.clip(1 - abs(lage - i), 0, 1)
    aus *= 1 - ABDUNKELN * t ** 1.3
    zeile = aus.mean(axis=1, keepdims=True)
    return aus * (1 - GLAETTEN * t) + zeile * GLAETTEN * t


def leinwand(weltbild):
    a = np.asarray(weltbild.convert("RGB")).astype(np.float32)
    hoehe, breite = a.shape[:2]
    rand = round((hoehe * LEINWAND - breite) / 2)
    s = max(4, round(breite * STREIFEN))
    links = seite(a[:, :s][:, ::-1], rand)[:, ::-1]
    rechts = seite(a[:, breite - s:], rand)
    return Image.fromarray(np.clip(np.concatenate([links, a, rechts], axis=1), 0, 255).astype(np.uint8))


def main():
    voll = leinwand(Image.open(WELTBILD))
    ordner = os.path.join(KATALOG, "map_world_sea.imageset")
    os.makedirs(ordner, exist_ok=True)
    gross = (round(voll.width / 2), round(voll.height / 2))
    voll.resize(gross, Image.LANCZOS).save(os.path.join(ordner, "map_world_sea@3x.jpg"), quality=82, optimize=True)
    klein = (round(gross[0] * 2 / 3), round(gross[1] * 2 / 3))
    voll.resize(klein, Image.LANCZOS).save(os.path.join(ordner, "map_world_sea@2x.jpg"), quality=82, optimize=True)
    bilder = [{"idiom": "universal", "scale": "1x"},
              {"idiom": "universal", "scale": "2x", "filename": "map_world_sea@2x.jpg"},
              {"idiom": "universal", "scale": "3x", "filename": "map_world_sea@3x.jpg"}]
    json.dump({"images": bilder, "info": {"author": "xcode", "version": 1}},
              open(os.path.join(ordner, "Contents.json"), "w"), indent=2)
    print("map_world_sea", gross)


if __name__ == "__main__":
    main()
