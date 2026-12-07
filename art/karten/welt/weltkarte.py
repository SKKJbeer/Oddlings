"""Weltkarte W-1 (D-345, D-357): Weltbild und Wolken aus der Basis und den Regionskarten.

Aufruf aus der Wurzel: python3 art/karten/welt/weltkarte.py

1. welt-basis.jpg: Stimmungsbild welt-7 (art/konzept/region-2), mit Real-ESRGAN auf
   2732 x 1708 hochgerechnet (hochskalieren.sh aus dem Skill spielgrafik).
2. Jede gebaute Region setzt ihre Regionskarte genau in ihr Rechteck aus world.json,
   mit weichem Rand und an die Helligkeit der Insel angeglichen. So liegt die
   Regionskarte im Ausschnitt der Weltkarte, und der Match-Cut beim Hineinfliegen
   stimmt (art-check: test_regionskarte_liegt_im_weltbild).
3. Drei Wolken aus der Basis freigestellt (hell und ungesaettigt gegen das Meer,
   nur die zusammenhaengende Wolke, weicher Rand) fuer Wolkenbaenke und Flug.
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

WURZEL = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
HIER = os.path.dirname(os.path.abspath(__file__))
KATALOG = os.path.join(WURZEL, "App/Assets.xcassets/Maps")
WELT = os.path.join(WURZEL, "Packages/OddlingsCore/Sources/OddlingsCore/Resources/Campaign/world.json")
REGIONSKARTEN = {"region-01": os.path.join(KATALOG, "map_region01.imageset/map_region01@3x.jpg")}
# Wolken als Ausschnitte der Basis, in Punkten des 1024 breiten Stimmungsbilds.
WOLKEN = {"a": (880, 105, 1024, 236), "b": (636, 20, 742, 128), "c": (48, 150, 200, 268)}


def einsetzen(basis, karte, rect):
    B, H = basis.size
    box = (round(rect["x"] * B), round(rect["y"] * H),
           round((rect["x"] + rect["width"]) * B), round((rect["y"] + rect["height"]) * H))
    bw, bh = box[2] - box[0], box[3] - box[1]
    reg = Image.open(karte).convert("RGB").resize((bw, bh), Image.LANCZOS)
    a = np.asarray(reg).astype(np.float32)
    unter = np.asarray(basis.crop(box)).astype(np.float32)
    # Nur die Helligkeit angleichen, sanft: Farbe bleibt die der Regionskarte.
    g = float(((unter.mean(axis=(0, 1)) + 1) / (a.mean(axis=(0, 1)) + 1)).mean())
    a = np.clip(a * (1 + (g - 1) * 0.3), 0, 255).astype(np.uint8)
    f = max(4, int(min(bw, bh) * 0.07))
    maske = Image.new("L", (bw, bh), 0)
    ImageDraw.Draw(maske).rounded_rectangle((f, f, bw - f, bh - f), radius=f * 2, fill=255)
    basis.paste(Image.fromarray(a), box[:2], maske.filter(ImageFilter.GaussianBlur(f * 0.8)))


def wolke(basis, box):
    k = basis.size[0] / 1024
    bild = basis.crop(tuple(round(v * k) for v in box))
    a = np.asarray(bild).astype(np.float32)
    mn, mx = a.min(axis=2), a.max(axis=2)
    satt = (mx - mn) / (mx + 1)
    alpha = np.clip((mn - 105) / 80, 0, 1) * np.clip(1 - (satt - 0.25) / 0.25, 0, 1)
    h, w = alpha.shape
    # Nur die Wolke in der Mitte: von ihrem hellsten Punkt aus wachsen lassen.
    maske = alpha > 0.1
    mitte = alpha[h // 4:3 * h // 4, w // 4:3 * w // 4]
    y, x = np.unravel_index(int(np.argmax(mitte)), mitte.shape)
    gebiet = np.zeros_like(maske)
    gebiet[y + h // 4, x + w // 4] = True
    while True:
        neu = np.asarray(Image.fromarray(gebiet.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(9))) > 0
        neu &= maske
        if neu.sum() == gebiet.sum():
            break
        gebiet = neu
    gebiet = np.asarray(Image.fromarray(gebiet.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(7))) > 0
    yy, xx = np.mgrid[0:h, 0:w]
    rand = np.clip((1 - ((xx - w / 2) / (w / 2)) ** 2 - ((yy - h / 2) / (h / 2)) ** 2) * 2.5, 0, 1)
    alpha = alpha * gebiet * rand
    rgb = np.where(alpha[..., None] > 0.05, a, 230).astype(np.uint8)
    aus = Image.fromarray(rgb).convert("RGBA")
    aus.putalpha(Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)))
    return aus.crop(aus.getbbox())


def imageset(name, dateien):
    ordner = os.path.join(KATALOG, f"{name}.imageset")
    os.makedirs(ordner, exist_ok=True)
    bilder = [{"idiom": "universal", "scale": s, **({"filename": d} if d else {})} for s, d in dateien]
    json.dump({"images": bilder, "info": {"author": "xcode", "version": 1}},
              open(os.path.join(ordner, "Contents.json"), "w"), indent=2)
    return ordner


def main():
    welt = json.load(open(WELT))
    basis = Image.open(os.path.join(HIER, "welt-basis.jpg")).convert("RGB")
    wolkenquelle = basis.copy()
    for region in welt["regions"]:
        if region.get("campaign") in REGIONSKARTEN:
            einsetzen(basis, REGIONSKARTEN[region["campaign"]], region["rect"])
    ordner = imageset("map_world", [("1x", None), ("2x", "map_world@2x.jpg"), ("3x", "map_world@3x.jpg")])
    basis.save(os.path.join(ordner, "map_world@3x.jpg"), quality=84, optimize=True)
    basis.resize((1821, 1139), Image.LANCZOS).save(os.path.join(ordner, "map_world@2x.jpg"), quality=86, optimize=True)
    for name, box in WOLKEN.items():
        # Aus dem Weltbild in voller Größe geschnitten = @3x; @2x verkleinert, damit
        # der Asset-Vertrag (Pixel für @3x) beide Größen prüfen kann.
        ordner = imageset(f"map_cloud_{name}", [("1x", None), ("2x", f"map_cloud_{name}@2x.png"), ("3x", f"map_cloud_{name}@3x.png")])
        gross = wolke(wolkenquelle, box)
        gross.save(os.path.join(ordner, f"map_cloud_{name}@3x.png"), optimize=True)
        klein = (round(gross.width * 2 / 3), round(gross.height * 2 / 3))
        gross.resize(klein, Image.LANCZOS).save(os.path.join(ordner, f"map_cloud_{name}@2x.png"), optimize=True)
        print(f"map_cloud_{name}", gross.size)
    print("Weltbild und Wolken geschrieben")


if __name__ == "__main__":
    main()
