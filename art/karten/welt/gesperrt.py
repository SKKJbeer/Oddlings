"""Gesperrte Regionen und weiche Flugwolken der Weltkarte als fertige Bilder (W-2, D-571).

Aufruf aus der Wurzel: python3 art/karten/welt/gesperrt.py (läuft auch am Ende von weltkarte.py)

Bis 0.87.0 rechnete die App jede gesperrte Region in jedem Bild neu: ganzes Weltbild
entsättigt, abgedunkelt und durch eine weichgezeichnete Maske gestanzt, je Region ein
Bildschirmdurchgang mit Unschärfe. Beim Flug in eine Region ruckelte das. Hier entsteht
dasselbe Bild einmal:

- `map_world_locked_<region>`: Ausschnitt des Weltbilds um das Rechteck der Region aus
  world.json, um RAND der Regionsbreite je Seite größer (dort läuft die Maske aus),
  grau (Sättigung 0) und auf 1 - DUNKEL abgedunkelt; Deckkraft ist ein abgerundetes
  Rechteck (Ecken ECKE der Breite), weichgezeichnet mit UNSCHAERFE der Breite.
  Die App legt das Bild genau auf das vergrößerte Rechteck (`WorldStyle.lockedMargin`).
  Grau liegt immer unter einer Wolkenbank, darum genügt halbe Auflösung.
- `map_cloud_<x>_soft`: die Flugwolken mit fester Unschärfe; die App zeichnet sie ohne
  eigenen Weichzeichner.

Die Werte müssen zu `WorldStyle` passen (lockedShade, lockedMargin); art-check prüft sie.
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

WURZEL = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
KATALOG = os.path.join(WURZEL, "App/Assets.xcassets/Maps")
WELTBILD = os.path.join(KATALOG, "map_world.imageset/map_world@3x.jpg")
WELT = os.path.join(WURZEL, "Packages/OddlingsCore/Sources/OddlingsCore/Resources/Campaign/world.json")
VERTRAG = os.path.join(WURZEL, "art/asset-vertrag.json")

DUNKEL = 0.38      # WorldStyle.lockedShade
RAND = 0.12        # WorldStyle.lockedMargin
ECKE = 0.25
UNSCHAERFE = 0.03  # Sigma; SwiftUI `blur(radius: 0.06 · Breite)` entspricht etwa doppeltem Sigma
AUFLOESUNG = 0.5   # @3x-Bild in halber Auflösung des Weltbilds
FLUGWOLKEN = {"map_cloud_a": 5, "map_cloud_c": 5}  # Unschärfe in Pixeln @3x


def ausschnitt(region, breite, hoehe):
    """Pixelrechteck (links, oben, rechts, unten) des vergrößerten Regionsrechtecks im Weltbild @3x."""
    r = region["rect"]
    rand_x = RAND * r["width"] * breite
    rand_y = RAND * r["width"] * breite  # derselbe Rand in Punkten auf beiden Achsen, wie in der App
    return (r["x"] * breite - rand_x, r["y"] * hoehe - rand_y,
            (r["x"] + r["width"]) * breite + rand_x, (r["y"] + r["height"]) * hoehe + rand_y)


def grau(welt, region):
    breite, hoehe = welt.size
    l, o, r, u = ausschnitt(region, breite, hoehe)
    # Außerhalb des Weltbilds ist Meer: mit Randpixeln auffüllen statt schwarz.
    leinwand = Image.new("RGB", (round(r - l), round(u - o)))
    leinwand.paste(welt.crop((round(l), round(o), round(r), round(u))), (0, 0))
    bild = np.asarray(leinwand.convert("L"), dtype=np.float32) * (1 - DUNKEL)
    rgb = Image.fromarray(np.clip(bild, 0, 255).astype(np.uint8)).convert("RGB")

    rw = region["rect"]["width"] * breite
    rh = region["rect"]["height"] * hoehe
    maske = Image.new("L", leinwand.size, 0)
    rand = RAND * rw
    ImageDraw.Draw(maske).rounded_rectangle((rand, rand, rand + rw, rand + rh), radius=ECKE * rw, fill=255)
    maske = maske.filter(ImageFilter.GaussianBlur(UNSCHAERFE * rw))
    rgb.putalpha(maske)
    ziel = (round(rgb.width * AUFLOESUNG), round(rgb.height * AUFLOESUNG))
    return rgb.resize(ziel, Image.LANCZOS)


def speichern(name, bild3, vertrag):
    ordner = os.path.join(KATALOG, f"{name}.imageset")
    os.makedirs(ordner, exist_ok=True)
    bild2 = bild3.resize((round(bild3.width * 2 / 3), round(bild3.height * 2 / 3)), Image.LANCZOS)
    for f, b in ((2, bild2), (3, bild3)):
        b.save(os.path.join(ordner, f"{name}@{f}x.png"), optimize=True)
    json.dump({"images": [{"idiom": "universal", "scale": "1x"},
                          {"idiom": "universal", "scale": "2x", "filename": f"{name}@2x.png"},
                          {"idiom": "universal", "scale": "3x", "filename": f"{name}@3x.png"}],
               "info": {"author": "xcode", "version": 1}},
              open(os.path.join(ordner, "Contents.json"), "w"), indent=2)
    vertrag["assets"][name] = {"pixel": [bild3.width, bild3.height], "alpha": True,
                               "ordner": "App/Assets.xcassets/Maps", "format": "png"}


def main():
    welt = Image.open(WELTBILD).convert("RGB")
    vertrag = json.load(open(VERTRAG))
    for region in json.load(open(WELT))["regions"]:
        speichern(f"map_world_locked_{region['id']}", grau(welt, region), vertrag)
    for name, radius in FLUGWOLKEN.items():
        wolke = Image.open(os.path.join(KATALOG, f"{name}.imageset/{name}@3x.png")).convert("RGBA")
        # Rand, damit die Unschärfe nicht an der Bildkante abbricht.
        pad = radius * 3
        gross = Image.new("RGBA", (wolke.width + 2 * pad, wolke.height + 2 * pad), (255, 255, 255, 0))
        gross.paste(wolke, (pad, pad))
        speichern(f"{name}_soft", gross.filter(ImageFilter.GaussianBlur(radius)), vertrag)
    with open(VERTRAG, "w") as f:
        json.dump(vertrag, f, indent=2, ensure_ascii=False)
        f.write("\n")


if __name__ == "__main__":
    main()
