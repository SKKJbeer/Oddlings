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
# Regionskarte und ob ihr Rechteck über die Küste ragt (dann endet der Rand am Meer).
REGIONSKARTEN = {"region-01": (os.path.join(KATALOG, "map_region01.imageset/map_region01@3x.jpg"), False),
                 "region-02": (os.path.join(KATALOG, "map_region02.imageset/map_region02@3x.jpg"), True)}
# Wolken als Ausschnitte der Basis, in Punkten des 1024 breiten Stimmungsbilds.
WOLKEN = {"a": (880, 105, 1024, 236), "b": (636, 20, 742, 128), "c": (48, 150, 200, 268)}
# Gemalte Wolken, die nach dem Einsetzen wieder über die Regionskarten kommen (sonst
# schneidet das Rechteck des Eisengipfels sie ab). Farbe allein trennt sie nicht vom
# Schnee des Bergs darunter, deshalb feste Ausschnitte wie bei WOLKEN.
DECKWOLKEN = [WOLKEN["c"], (172, 30, 362, 108)]


def einsetzen(basis, karte, rect, kueste=False):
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
    gewicht = np.asarray(maske.filter(ImageFilter.GaussianBlur(f * 0.8))).astype(np.float32) / 255
    if kueste:
        # Nur im Randstreifen: wo die Basis dort Meer zeigt, bleibt Meer, damit kein
        # Kasten über dem Wasser steht. Innen bleibt die Karte ganz (Match-Cut).
        meer = np.clip((unter[..., 2] - unter[..., 0] - 30) / 30, 0, 1)
        innen = Image.new("L", (bw, bh), 0)
        i = int(min(bw, bh) * 0.22)
        ImageDraw.Draw(innen).rounded_rectangle((i, i, bw - i, bh - i), radius=i, fill=255)
        band = 1 - weich(np.asarray(innen) / 255, f)
        gewicht *= 1 - weich(meer, f * 0.4) * band
    basis.paste(Image.fromarray(a), box[:2], Image.fromarray((255 * gewicht).astype(np.uint8)))


def weich(feld, radius):
    bild = Image.fromarray((255 * np.clip(feld, 0, 1)).astype(np.uint8))
    return np.asarray(bild.filter(ImageFilter.GaussianBlur(radius))).astype(np.float32) / 255


def wolke(basis, box):
    return wolke_ebene(basis, box)[0]


def wolke_ebene(basis, box):
    """Die freigestellte Wolke und ihre linke obere Ecke im Weltbild."""
    k = basis.size[0] / 1024
    ecke = tuple(round(v * k) for v in box)
    bild = basis.crop(ecke)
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
    rahmen = aus.getbbox()
    return aus.crop(rahmen), (ecke[0] + rahmen[0], ecke[1] + rahmen[1])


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
            karte, kueste = REGIONSKARTEN[region["campaign"]]
            einsetzen(basis, karte, region["rect"], kueste)
    # Im inneren Ausschnitt einer Region bleibt die Karte frei, damit der Match-Cut
    # stimmt (art-check prüft die inneren 80 %); die Wolke deckt nur den Randstreifen.
    frei = Image.new("L", basis.size, 0)
    for region in welt["regions"]:
        if region.get("campaign") in REGIONSKARTEN:
            r = region["rect"]
            B, H = basis.size
            ImageDraw.Draw(frei).rectangle((round((r["x"] + r["width"] * 0.1) * B), round((r["y"] + r["height"] * 0.1) * H),
                                            round((r["x"] + r["width"] * 0.9) * B), round((r["y"] + r["height"] * 0.9) * H)), fill=255)
    frei = frei.filter(ImageFilter.GaussianBlur(24))
    for box in DECKWOLKEN:
        ebene, ort = wolke_ebene(wolkenquelle, box)
        alpha = np.asarray(ebene.getchannel("A")).astype(np.float32)
        frei_hier = np.asarray(frei.crop((*ort, ort[0] + ebene.width, ort[1] + ebene.height))).astype(np.float32) / 255
        ebene.putalpha(Image.fromarray((alpha * (1 - frei_hier)).astype(np.uint8)))
        basis.paste(ebene.convert("RGB"), ort, ebene)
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
    # Meer seitlich verlängert (D-470): aus dem fertigen Weltbild, deshalb zuletzt.
    import meer
    meer.main()
    # Gesperrte Regionen und weiche Flugwolken (D-571): aus Weltbild und Wolken.
    import gesperrt
    gesperrt.main()


if __name__ == "__main__":
    main()
