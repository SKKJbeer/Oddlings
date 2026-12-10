"""Bewegt eine gemalte Figur aus Teilen, für Gegner ohne 3D-Modell (D-553, D-554).

    python schnitt.py <art/figuren-2d/figur.json> [repo-wurzel] [vorschau.png]

Schattenflieger und Schildträger stehen nur als Gemälde im Atlas und glitten bis
0.90 als starres Bild über die Karte: Die Fledermaus schlug nie mit den Flügeln,
der Schildträger setzte nie einen Fuß. Ein Modell über TRELLIS wäre der Weg der
übrigen Gegner; bis es das gibt, schneidet dieses Werkzeug die bewegten Teile
(Flügel, Beine) aus dem Gemälde und rechnet acht Bilder je Zyklus, wie sie
figur.py liefert: `<figur>_walk_00..07`, gleiche Größe und gleicher Anker wie das
Standbild, damit nichts springt, wenn die Folge das Standbild ablöst.

Gerechnet wird rückwärts: Für jeden Punkt im Ergebnis wird gesucht, woher er im
Gemälde kommt (keine Löcher), mit bilinearer Abtastung auf vormultiplizierten
Farben (keine dunklen Säume an der Kontur).
"""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

datei = sys.argv[1]
wurzel = sys.argv[2] if len(sys.argv) > 2 else "."
vorschau = sys.argv[3] if len(sys.argv) > 3 else None
cfg = json.load(open(datei))
figur = os.path.splitext(os.path.basename(datei))[0]
quelle = np.asarray(Image.open(os.path.join(wurzel, cfg["quelle"])).convert("RGBA"), dtype=np.float32) / 255
H, W = quelle.shape[:2]
# Fast durchsichtige Reste des Freistellens würden beim Drehen zu Strichen gezogen.
quelle[quelle[..., 3] < 0.12] = 0
vor = quelle.copy()
vor[..., :3] *= vor[..., 3:4]  # vormultipliziert


def abtasten(bild, sx, sy):
    """Bilinear an den Quellpunkten (sx, sy); außerhalb durchsichtig."""
    x0, y0 = np.floor(sx).astype(int), np.floor(sy).astype(int)
    fx, fy = (sx - x0)[..., None], (sy - y0)[..., None]
    aus = np.zeros(sx.shape + (4,), np.float32)
    for dx, dy, w in ((0, 0, (1 - fx) * (1 - fy)), (1, 0, fx * (1 - fy)), (0, 1, (1 - fx) * fy), (1, 1, fx * fy)):
        xi, yi = x0 + dx, y0 + dy
        ok = (xi >= 0) & (xi < W) & (yi >= 0) & (yi < H)
        werte = np.zeros_like(aus)
        werte[ok] = bild[yi[ok], xi[ok]]
        aus += werte * w
    return aus


def maske_polygon(punkte, weich):
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon([tuple(p) for p in punkte], fill=255)
    return np.asarray(m.filter(ImageFilter.GaussianBlur(weich)), dtype=np.float32) / 255


def ueber(unten, oben):
    """Vormultipliziertes Übereinanderlegen."""
    return oben + unten * (1 - oben[..., 3:4])


gy, gx = np.mgrid[0:H, 0:W].astype(np.float32)


def fluegel_bild(t):
    """Fledermaus (D-553): Jeder Flügel dreht um seine Schulter, außen stärker als
    innen (die Spitze peitscht nach), und wird an den Umkehrpunkten kürzer, weil
    er dann schräg zur Kamera steht. Der Körper hebt sich im Abschlag."""
    winkel = math.radians(cfg["schlag"]) * math.sin(2 * math.pi * t)
    kurz = 1 - cfg["verkuerzung"] * abs(math.sin(2 * math.pi * t))
    hub = cfg["hub"] * math.sin(2 * math.pi * (t - 0.15))
    rumpf_maske = np.ones((H, W), np.float32)
    teile = []
    # Flügel = Umriss, um `wachsen` nach außen vergrößert (sonst bleibt seine
    # Kontur als Strich am Rumpf stehen), ohne die geschützten Teile (Ohren,
    # Rumpf, Laterne), die an den Flügel stoßen.
    schutz = np.zeros((H, W), np.float32)
    for s in cfg.get("schutz", []):
        schutz = np.maximum(schutz, maske_polygon(s, 2))
    for f in cfg["fluegel"]:
        roh = Image.new("L", (W, H), 0)
        ImageDraw.Draw(roh).polygon([tuple(p) for p in f["umriss"]], fill=255)
        roh = roh.filter(ImageFilter.MaxFilter(2 * cfg.get("wachsen", 0) + 1)).filter(ImageFilter.GaussianBlur(2))
        m = np.minimum(np.asarray(roh, dtype=np.float32) / 255, 1 - schutz)
        rumpf_maske = np.minimum(rumpf_maske, 1 - m)
        teile.append((f, m))
    # Rumpf: nur gehoben. Was unter einem Flügel lag, bleibt leer, aber die
    # Flügel kommen darüber.
    rumpf = abtasten(vor * rumpf_maske[..., None], gx, gy + hub)
    erg = rumpf
    for f, m in teile:
        sx0, sy0 = f["schulter"]
        r = f["richtung"]
        # Rückwärts: Zielpunkt relativ zur gehobenen Schulter, dann zurückdrehen.
        dx, dy = gx - sx0, gy - (sy0 - hub)
        d = np.hypot(dx, dy) / kurz
        anteil = np.clip(d / f["spanne"], 0, 1.2)
        # Abschlag: Spitze nach unten. Links (richtung -1) dreht das im
        # Bildsystem (y nach unten) gegen den Uhrzeigersinn, rechts mit ihm.
        a = -r * winkel * (1 - cfg["spitze"] + cfg["spitze"] * anteil)
        ca, sa = np.cos(-a), np.sin(-a)
        qx = (ca * dx - sa * dy) / kurz
        qy = (sa * dx + ca * dy) / kurz
        teil = abtasten(vor * m[..., None], sx0 + qx, sy0 + qy)
        erg = ueber(erg, teil)
    return erg


def beine_bild(t):
    """Schildträger (D-554): Ein Bein hebt sich, während der Körper aufs andere
    wiegt; beim Aufsetzen sackt er kurz ein. Der Schild verdeckt die Hüfte,
    darum sitzen die Beine hinter dem Körper."""
    cx, cy, rad = cfg["schild"]
    boden = cfg["boden"]
    s = math.sin(2 * math.pi * t)
    hebe = [cfg["heben"] * max(0.0, s), cfg["heben"] * max(0.0, -s)]
    winkel = math.radians(cfg["wiegen"]) * s
    seit = cfg["verlagern"] * s
    hub = cfg["hub"] * abs(s)
    im_schild = ((gx - cx) ** 2 + (gy - cy) ** 2) < rad ** 2
    beine = []
    rumpf_maske = np.ones((H, W), np.float32)
    for b in cfg["beine"]:
        oben = b["oben"]
        m = ((gx >= b["links"]) & (gx < b["rechts"]) & (gy >= oben) & ~im_schild).astype(np.float32)
        m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5)),
                       dtype=np.float32) / 255
        rumpf_maske = np.minimum(rumpf_maske, 1 - m)
        beine.append((b, m))
    # Körper: um den Fußpunkt zwischen den Beinen gekippt, zur Seite verlagert, gehoben.
    px, py = cx, boden
    dx, dy = gx - px - seit, gy - py + hub
    ca, sa = math.cos(-winkel), math.sin(-winkel)
    rumpf = abtasten(vor * rumpf_maske[..., None], px + ca * dx - sa * dy, py + sa * dx + ca * dy)
    erg = np.zeros_like(rumpf)
    for (b, m), h in zip(beine, hebe):
        oben = b["oben"]
        laenge = boden - oben
        # Oberkante hängt am Körper (gehoben und verlagert), der Fuß hebt sich um h:
        # das Bein wird von oben her gestaucht, als beuge es das Knie nach vorn.
        top = oben - hub
        neu = laenge - h + hub
        k = laenge / max(1.0, neu)
        qy = oben + (gy - top) * k
        qx = gx - seit * 0.5
        beine_teil = abtasten(vor * m[..., None], qx, qy)
        erg = ueber(erg, beine_teil)
    return ueber(erg, rumpf)


bewegung = fluegel_bild if "fluegel" in cfg else beine_bild
n = cfg["bilder"]
bilder = [bewegung(i / n) for i in range(n)]


def zu_bild(a):
    a = np.clip(a, 0, 1)
    rgb = np.where(a[..., 3:4] > 1e-4, a[..., :3] / np.maximum(a[..., 3:4], 1e-4), 0)
    return Image.fromarray((np.concatenate([rgb, a[..., 3:4]], -1) * 255 + 0.5).astype(np.uint8), "RGBA")


# Lage im Atlas wie das Standbild: Kasten des Gemäldes auf Kasten des Standbilds.
def kasten(bild):
    return bild.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()


atlas = os.path.join(wurzel, json.load(open(os.path.join(wurzel, "art/asset-vertrag.json")))["atlas"])
roh_kasten = kasten(zu_bild(vor))
for faktor in (2, 3):
    still = Image.open(os.path.join(atlas, f"{figur}.imageset", f"{figur}@{faktor}x.png"))
    sk = kasten(still)
    k = (sk[2] - sk[0]) / (roh_kasten[2] - roh_kasten[0])
    for i, b in enumerate(bilder):
        gross = zu_bild(b)
        klein = gross.resize((round(W * k), round(H * k)), Image.LANCZOS)
        leinwand = Image.new("RGBA", still.size)
        leinwand.alpha_composite(klein, (0, 0)) if False else None
        x = round(sk[0] - roh_kasten[0] * k)
        y = round(sk[3] - roh_kasten[3] * k)
        gross_leinwand = Image.new("RGBA", (still.width + 2 * klein.width, still.height + 2 * klein.height))
        gross_leinwand.alpha_composite(klein, (x + klein.width, y + klein.height))
        leinwand = gross_leinwand.crop((klein.width, klein.height, klein.width + still.width, klein.height + still.height))
        name = f"{figur}_walk_{i:02d}"
        ordner = os.path.join(atlas, f"{name}.imageset")
        os.makedirs(ordner, exist_ok=True)
        leinwand.save(os.path.join(ordner, f"{name}@{faktor}x.png"), optimize=True)
        json.dump({"images": [{"idiom": "universal", "scale": "2x", "filename": f"{name}@2x.png"},
                              {"idiom": "universal", "scale": "3x", "filename": f"{name}@3x.png"},
                              {"idiom": "universal", "scale": "1x"}],
                   "info": {"author": "xcode", "version": 1}},
                  open(os.path.join(ordner, "Contents.json"), "w"), indent=2)
if vorschau:
    breite = W // 2
    blatt = Image.new("RGB", (breite * 4, (H // 2) * 2), (120, 150, 90))
    for i, b in enumerate(bilder):
        bild = zu_bild(b).resize((breite, H // 2))
        blatt.paste(bild, ((i % 4) * breite, (i // 4) * (H // 2)), bild)
    blatt.save(vorschau)
print(f"✓ {n} Bilder von {figur}")
