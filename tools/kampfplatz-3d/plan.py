#!/usr/bin/env python3
"""Plan eines Kampfplatz-Dioramas aus der Missionsdatei (A-4, D-140).

plan.py <mission.json> <ort.json> <ausgabeordner> [px_je_zelle=96]

Reines Python mit Pillow, ohne Blender, damit die CI den Plan prüfen kann. Schreibt:

  plan.json    Kamera, Sonne, Rand, Inseln, Weglinie und jedes Ding der Szene
               (Art, Lage in Zellen, Halbmesser, Höhe) für diorama.py
  boden.png    Bodenfarbe von oben (Gras, Waldboden, Weg, Inseln, Festungsplatz),
               Pixel für Pixel so, wie die Kamera den Boden sieht
  maske-weg.png, maske-inseln.png  dieselben Flächen als Masken, für das Nachlegen
               nach dem Übermalen und für die Tests

Die Kamera blickt orthografisch und ohne Gierwinkel mit `kamera.hoehe` Grad auf den
Boden. Die Tiefe der Szene ist um 1/sin(hoehe) gestreckt (Kabinettprojektion), damit eine
Zelle am Boden im Bild genau quadratisch ist wie in der Simulation; was Höhe hat, ragt um
hoehe·cos(winkel) nach oben. Darum gilt für alles mit Höhe: Seine Spitze darf weder den Weg
noch eine Insel verdecken. Das prüft dieser Plan, bevor gerendert wird.
"""
import json, math, os, random, sys
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

WURZEL = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
WEGBREITE = 0.95      # Zellen, wie kampfplatz.py: Weg der gemalten Karten
ECKE = 0.45           # Halbmesser der Wegecken; A-1 lässt die Figuren auf demselben Bogen laufen
WEG_FREI = 0.62       # so weit vom Weg darf nichts Hohes ins Bild ragen (halbe Breite + Luft)
INSEL_FREI = 0.08     # Luft um eine Insel für Dinge mit Höhe
INSEL_ECKE = 0.32     # Halbmesser der gerundeten Inselecken (Grafik 11, D-192)
ANHOEHE = 2.5         # so viel höher als eine Insel steht die Anhöhe (A-7, D-238)
KLIPPE = 3.4          # die Klippe (D-389) ragt noch höher: nackter Fels über dem Weg
HOEHLE_X = -0.95      # Mitte der Höhle am Wegeingang, wie kampfplatz.py
TURM_ABSTAND = 0.825  # Turmmitte der Torburg von ihrem Fuß, quer zum Tor (bauten.py)
MAUER_FREI = 0.55     # so weit von der Mauerlinie bleibt der Wald weg


def lade_vertrag():
    v = json.load(open(os.path.join(WURZEL, "art/asset-vertrag.json")))
    return v["kamera"], v["sonne"]


def festungslage(karte):
    """Tor, Fuß und Mauerzüge der Torburg (Grafik 11, D-191) aus dem Wegende, mit den
    Werten `festung` aus dem Vertrag; die App rechnet dasselbe (`FortressPlacement`).
    Zellen, y nach unten. Das Tor zeigt um `gier` gedreht von (0, 1) weg."""
    f = json.load(open(os.path.join(WURZEL, "art/asset-vertrag.json")))["festung"]
    W, H = karte["width"], karte["height"]
    ex, ey = karte["path"][-1]
    tor = (min(ex, W) + f["tor"], ey)
    g = math.radians(f["gier"])
    blick = (math.sin(g), math.cos(g))
    fuss = (tor[0] - blick[0] * f["torAbstand"], tor[1] - blick[1] * f["torAbstand"])
    # Türme an den Enden der Torseite; die Mauern laufen von dort in den Wald.
    quer = (math.cos(g), -math.sin(g))
    links = (fuss[0] - quer[0] * TURM_ABSTAND, fuss[1] - quer[1] * TURM_ABSTAND)
    rechts = (fuss[0] + quer[0] * TURM_ABSTAND, fuss[1] + quer[1] * TURM_ABSTAND)
    oben = links[1] < rechts[1]
    a, b = (links, rechts) if oben else (rechts, links)
    # Kurze Mauerstücke mit je einem Turm am Ende, halb im Wald: lange Linien durch den
    # Wald lasen sich im ersten Render wie Gleise.
    nord = [a, (a[0] + 0.7, a[1] - 1.0), (a[0] + 1.0, a[1] - 2.4)]
    sued = [b, (b[0] + 0.12, b[1] + 1.2), (b[0] + 0.2, b[1] + 2.3)]
    return {"tor": tor, "fuss": fuss, "blick": blick, "mauern": [nord, sued]}


def wegabstand(pfad, x, y):
    best = 1e9
    for (ax, ay), (bx, by) in zip(pfad, pfad[1:]):
        dx, dy = bx - ax, by - ay
        l2 = dx * dx + dy * dy
        t = 0 if l2 == 0 else max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy) / l2))
        best = min(best, math.hypot(x - ax - t * dx, y - ay - t * dy))
    return best


def gerundet(punkte, ecke=ECKE):
    """Polylinie mit Bögen an den Ecken (quadratische Bezierkurve, Ecke als Kontrollpunkt)."""
    aus = [punkte[0]]
    for a, b, c in zip(punkte, punkte[1:], punkte[2:]):
        r = min(ecke, math.dist(a, b) / 2, math.dist(b, c) / 2)
        e1 = ((b[0] - a[0]) / math.dist(a, b), (b[1] - a[1]) / math.dist(a, b))
        e2 = ((c[0] - b[0]) / math.dist(b, c), (c[1] - b[1]) / math.dist(b, c))
        p0 = (b[0] - e1[0] * r, b[1] - e1[1] * r)
        p1 = (b[0] + e2[0] * r, b[1] + e2[1] * r)
        for i in range(13):
            t = i / 12
            aus.append(((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * b[0] + t * t * p1[0],
                        (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * b[1] + t * t * p1[1]))
    aus.append(punkte[-1])
    return aus


def rundrechteck(x, y, b, h, r, schritt):
    """Punkte im Abstand `schritt` auf dem Rand eines Rechtecks mit gerundeten Ecken."""
    r = min(r, b / 2, h / 2)
    teile = []
    for cx, cy, a0 in ((x + b - r, y + r, -90), (x + b - r, y + h - r, 0), (x + r, y + h - r, 90), (x + r, y + r, 180)):
        for k in range(9):
            a = math.radians(a0 + k * 90 / 8)
            teile.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    punkte, rest = [teile[0]], 0.0
    ring = teile + [teile[0]]
    for a, b2 in zip(ring, ring[1:]):
        l = math.dist(a, b2)
        t = schritt - rest
        while t <= l:
            punkte.append((a[0] + (b2[0] - a[0]) * t / l, a[1] + (b2[1] - a[1]) * t / l))
            t += schritt
        rest = l - (t - schritt)
    return punkte[:-1] if math.dist(punkte[0], punkte[-1]) < schritt / 2 else punkte


def inselzellen(karte):
    return [(x, y) for z in karte.get("zones", []) for rx, ry, rb, rh in z["rects"]
            for y in range(ry, ry + rh) for x in range(rx, rx + rb)]


def bildflaeche(ding, kosinus):
    """Rechteck im Bild (Zellen, y nach unten), das ein Ding mit Höhe überdeckt."""
    x, y, r, h = ding["x"], ding["y"], ding["r"], ding["h"]
    return (x - r, y - r * 0.6 - h * kosinus, x + r, y + r * 0.6)


def wegeabstand(wege, x, y):
    """Kleinster Abstand zu irgendeinem der Wege (A-9)."""
    return min(wegabstand(w, x, y) for w in wege)


def zweig(pfad, haupt, W, H, MX, MY):
    """Weiterer Weg (A-9) bis dahin, wo er in den Hauptweg mündet; davor bis über
    den Rand des Bilds verlängert, damit er aus dem Wald kommt wie der Hauptweg.
    Er mündet am ersten Punkt, ab dem er bis zur Festung auf dem Hauptweg bleibt;
    kreuzt er ihn vorher (M6b), läuft die Spur über das Kreuz hinweg."""
    def auf(x, y):
        return wegabstand(haupt, x, y) < 1e-6
    mund = len(pfad) - 1
    while mund > 0 and auf(*pfad[mund - 1]) and auf((pfad[mund - 1][0] + pfad[mund][0]) / 2,
                                                       (pfad[mund - 1][1] + pfad[mund][1]) / 2):
        mund -= 1
    teil = [tuple(p) for p in pfad[:max(mund, 1) + 1]]
    (ax, ay), (bx, by) = teil[0], teil[1]
    lang = math.dist(teil[0], teil[1])
    ex, ey = (ax - bx) / lang, (ay - by) / lang
    t = 0.0
    while -MX <= ax + ex * t <= W + MX and -MY <= ay + ey * t <= H + MY:
        t += 0.05
    teil[0] = (ax + ex * (t + 0.35), ay + ey * (t + 0.35))
    return teil


def eingang(pfad, H):
    """Ort der Höhle, Anfang der Wegspur und Drehung des Mauls (0 = nach rechts)."""
    (x, y) = pfad[0]
    if y >= H and x > 0:
        return (x, H - HOEHLE_X), (x, H - HOEHLE_X + 0.35), round(math.pi / 2, 4)
    if y <= 0 and x > 0:
        return (x, HOEHLE_X), (x, HOEHLE_X - 0.35), round(-math.pi / 2, 4)
    return (HOEHLE_X, y), (HOEHLE_X - 0.35, y), 0.0


def verdeckt(flaeche, wege, inseln, festung):
    """True, wenn die Fläche einen Weg, eine Insel oder den Festungsplatz berührt."""
    x0, y0, x1, y1 = flaeche
    for px in (x0, (x0 + x1) / 2, x1):
        for py in (y0, (y0 + y1) / 2, y1):
            if wegeabstand(wege, px, py) < WEG_FREI:
                return True
    # Kante des Rechtecks gegen jede Weg-Stützstelle (Rechteck größer als die Wegbreite)
    for wx, wy in (p for w in wege for p in w):
        if x0 - WEG_FREI < wx < x1 + WEG_FREI and y0 - WEG_FREI < wy < y1 + WEG_FREI:
            return True
    for cx, cy in inseln:
        if x0 < cx + 1 + INSEL_FREI and x1 > cx - INSEL_FREI and y0 < cy + 1 + INSEL_FREI and y1 > cy - INSEL_FREI:
            return True
    fx, fy, fr = festung
    if math.hypot(min(max(fx, x0), x1) - fx, min(max(fy, y0), y1) - fy) < fr:
        return True
    return False


def strecke(pfad, x, y):
    """Strecke entlang des Wegs bis zum nächsten Punkt auf ihm (für den Stollen, D-420)."""
    best, gesamt, bei = None, 0.0, 0.0
    for (ax, ay), (bx, by) in zip(pfad, pfad[1:]):
        dx, dy = bx - ax, by - ay
        lang = math.hypot(dx, dy)
        t = 0.0 if lang < 1e-9 else max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy) / (lang * lang)))
        d = math.hypot(x - (ax + t * dx), y - (ay + t * dy))
        if best is None or d < best:
            best, bei = d, gesamt + t * lang
        gesamt += lang
    return bei


def punkt_bei(pfad, s):
    for (ax, ay), (bx, by) in zip(pfad, pfad[1:]):
        lang = math.hypot(bx - ax, by - ay)
        if s <= lang:
            t = s / lang if lang else 0.0
            return ax + (bx - ax) * t, ay + (by - ay) * t, (bx - ax) / lang, (by - ay) / lang
        s -= lang
    (ax, ay), (bx, by) = pfad[-2], pfad[-1]
    lang = math.hypot(bx - ax, by - ay)
    return bx, by, (bx - ax) / lang, (by - ay) / lang


def ausser_stollen(linie, pfad, stollen):
    """Die sichtbaren Stücke einer Weglinie: Im Berg liegt kein Weg im Bild (D-424)."""
    dicht = []
    for (ax, ay), (bx, by) in zip(linie, linie[1:]):
        n = max(1, round(math.dist((ax, ay), (bx, by)) / 0.05))
        dicht += [(ax + (bx - ax) * k / n, ay + (by - ay) * k / n) for k in range(n)]
    dicht.append(linie[-1])
    stuecke, jetzt = [], []
    for x, y in dicht:
        if any(a <= strecke(pfad, x, y) < b for a, b in stollen):
            if len(jetzt) > 1:
                stuecke.append(jetzt)
            jetzt = []
        else:
            jetzt.append((x, y))
    if len(jetzt) > 1:
        stuecke.append(jetzt)
    return stuecke


def plane(mission, ort, ziel, C=96):
    kamera, sonne = lade_vertrag()
    karte = json.load(open(mission))["map"]
    o = json.load(open(ort))
    W, H = karte["width"], karte["height"]
    MX, MY = o["rand"]
    BB, HH = round((W + 2 * MX) * C), round((H + 2 * MY) * C)
    kos = math.cos(math.radians(kamera["hoehe"]))
    pfad = [tuple(p) for p in karte["path"]]
    lage = festungslage(karte)
    fest = (lage["fuss"][0], lage["fuss"][1], 1.7)  # Festungsplatz
    # Der Weg endet im Tor (D-194), nicht hinter der Burg.
    # Der Eingang liegt am Rand, an dem der Weg beginnt: links (Region 1) oder unten
    # (Serpentine in 2-1, R2-B). Die Höhle steht so weit draußen wie links, ihr Maul
    # zeigt ins Feld.
    hoehle, start, dreh = eingang(pfad, H)
    weglinie = gerundet([start] + pfad[1:-1] + [lage["tor"]])
    # Weitere Eingänge (A-9): jeder Weg aus der Missionsdatei kommt durch eine Öffnung im
    # Wald und mündet in den Hauptweg; alle Wege zusammen halten Wald und Dinge frei.
    alle = [pfad] + [[tuple(p) for p in w] for w in karte.get("paths", [])]
    weglinien = [weglinie] + [gerundet(zweig(w, pfad, W, H, MX, MY)) for w in alle[1:]]
    inseln = inselzellen(karte)
    rnd = random.Random(o.get("seed", 7))
    # Schlucht (2-2, D-377): Tiefe statt Boden, als Rechteck in Feldern; sie reicht über
    # den Rand hinaus in den Wald. Nichts steht darin, der Weg quert sie auf einer Brücke.
    schluchten = o.get("schluchten", [])

    def in_schlucht(x, y, rand=0.0):
        return any(gx - rand < x < gx + gb + rand and gy - rand < y < gy + gh + rand for gx, gy, gb, gh in schluchten)

    # --- Dinge -----------------------------------------------------------------------
    dinge = []

    def frei(d):
        if verdeckt(bildflaeche(d, kos), weglinien, inseln, fest):
            return False
        if in_schlucht(d["x"], d["y"], d["r"] * 0.6):
            return False
        # Nichts steht auf der Mauer oder verdeckt sie mit der Krone.
        x0, y0, x1, y1 = bildflaeche(d, kos)
        for m in lage["mauern"]:
            if wegabstand(m, d["x"], d["y"]) < d["r"] + MAUER_FREI:
                return False
            if any(x0 - 0.2 < mx < x1 + 0.2 and y0 - 0.2 < my < y1 + 0.2 for mx, my in gerundet(m, 0.3)):
                return False
        # Dinge stehen nicht ineinander (Fußkreise), Baumkronen dürfen sich berühren
        return all(math.hypot(d["x"] - e["x"], d["y"] - e["y"]) > (d["r"] + e["r"]) * 0.75 for e in dinge)

    def im_feld(x, y):
        return 0 <= x <= W and 0 <= y <= H

    # Höhle am Eingang: steht vor dem Weg, darf ihn verdecken (Gegner kommen heraus)
    dinge.append({"art": "hoehle", "x": hoehle[0], "y": hoehle[1], "r": 1.0, "h": 1.0,
                  **({"dreh": dreh} if dreh else {})})
    # Stollen (R2-D Teil 2, D-424): Über dem Weg im Berg liegt ein Felsrücken, der zum oberen
    # Rand hin anwächst; an beiden Enden ein Mundloch mit Balkenrahmen. Der Weg selbst
    # verschwindet darunter (`ausser_stollen`), damit man ihn nicht durch Lücken sieht.
    stollen = [(t["from"], t["to"]) for t in karte.get("tunnels", []) if t["path"] == 0]
    for a, b in stollen:
        for s, rueck in ((a, -1), (b, 1)):
            x, y, dx, dy = punkt_bei(pfad, s)
            richtung = math.atan2(-dy * rueck, dx * rueck)  # wie `eingang`: Bildschirm-y zeigt nach unten
            # Mitte der Höhle hinter dem Maul, das Maul zeigt aus dem Berg (dreh 0 = nach rechts).
            links = math.cos(richtung) < -0.5  # Maul nach links: gespiegelt (diorama.py)
            dinge.append({"art": "hoehle", "x": round(x - dx * rueck * 0.45, 3), "y": round(y - dy * rueck * 0.45, 3),
                          "r": 1.0, "h": 1.0, "dreh": round(richtung - math.pi if links else richtung, 4),
                          **({"spiegel": True} if links else {})})
            dinge.append({"art": "mundloch", "x": round(x + dx * rueck * 0.08, 3), "y": round(y + dy * rueck * 0.08, 3),
                          "r": 0.0, "h": 0.85, "dreh": round(richtung, 4)})
        # Der Rücken setzt hinter den Höhlenbuckeln an, sonst deckt er die Mundlöcher zu.
        s = a + 0.95
        while s < b - 0.95:
            x, y, dx, dy = punkt_bei(pfad, s)
            for reihe, (quer, groesse) in enumerate(((0.0, 1.0), (-0.75, 1.25), (-1.5, 1.5), (-2.3, 1.7))):
                h = rnd.uniform(0.85, 1.2) * groesse
                dinge.append({"art": "fels", "x": round(x + rnd.uniform(-0.12, 0.12), 3),
                              "y": round(y + quer + rnd.uniform(-0.15, 0.15), 3),
                              "r": round(h * rnd.uniform(0.62, 0.75), 3), "h": round(h, 3), "farbe": rnd.randrange(3),
                              "berg": True})
            s += rnd.uniform(0.45, 0.6)
    # Ortsteile (Review 2, D-210): was den Ort einer Mission ausmacht (Pilze, Ruinen,
    # Schilf, Tümpel), vor dem Wald gesetzt, damit keine Krone sie verdeckt. "rand" liegt
    # im inneren Waldsaum, "feld" auf der Wiese zwischen Weg und Inseln.
    saum = [(x + 0.5, y + 0.5) for y in range(-MY, H + MY) for x in range(-MX, W + MX)
            if not im_feld(x + 0.5, y + 0.5) and -1.6 < x < W + 0.6 and -1.4 < y < H + 0.6]
    feld = [(x + 0.5, y + 0.5) for y in range(H) for x in range(W)
            if (x, y) not in inseln and wegeabstand(alle, x + 0.5, y + 0.5) >= 0.9 and not in_schlucht(x + 0.5, y + 0.5)]
    for art, anzahl, (hmin, hmax), rf, wo in o.get("ortsteile", []):
        orte = saum if wo == "rand" else feld
        for _ in range(anzahl * 20):
            if sum(1 for d in dinge if d["art"] == art and d.get("wo") == wo) >= anzahl:
                break
            cx, cy = rnd.choice(orte)
            h = rnd.uniform(hmin, hmax)
            d = {"art": art, "x": round(cx + rnd.uniform(-0.3, 0.3), 3), "y": round(cy + rnd.uniform(-0.3, 0.3), 3),
                 "r": round(h * rf, 3), "h": round(h, 3), "farbe": rnd.randrange(3), "wo": wo,
                 "dreh": round(rnd.uniform(0, math.pi), 3)}
            if frei(d) and not (art == "hoehle"):
                dinge.append(d)
    # Wald im Rand: dicht, groß; zuerst die großen, damit kleine die Lücken füllen
    for versuch in range(o["wald"]["versuche"]):
        x = rnd.uniform(-MX + 0.2, W + MX - 0.2)
        y = rnd.uniform(-MY + 0.2, H + MY + 0.4)
        if im_feld(x, y):
            continue
        h = rnd.uniform(*o["wald"]["hoehe"])
        d = {"art": o["wald"].get("art", "baum"), "x": round(x, 3), "y": round(y, 3), "r": round(h * 0.42, 3), "h": round(h, 3),
             "farbe": rnd.randrange(len(o["wald"]["farben"]))}
        if frei(d):
            dinge.append(d)
    # Landschaft zwischen den Inseln (G2): nur auf Zellen, die weder Weg noch Insel sind
    landschaft = [(x, y) for y in range(H) for x in range(W)
                  if (x, y) not in inseln and wegeabstand(alle, x + 0.5, y + 0.5) >= 0.9
                  and not in_schlucht(x + 0.5, y + 0.5, 0.4)]
    for art, anzahl, (hmin, hmax), rf in o["landschaft"]:
        for _ in range(anzahl * 12):
            if sum(1 for d in dinge if d["art"] == art) >= anzahl:
                break
            cx, cy = rnd.choice(landschaft)
            h = rnd.uniform(hmin, hmax)
            d = {"art": art, "x": round(cx + rnd.uniform(0.2, 0.8), 3), "y": round(cy + rnd.uniform(0.25, 0.85), 3),
                 "r": round(h * rf, 3), "h": round(h, 3), "farbe": rnd.randrange(3)}
            if frei(d):
                dinge.append(d)
    # Trockenmauer um jede Insel (Grafik 11, D-192): zwei Lagen Feldsteine auf der
    # gerundeten Kante, damit man den Bauplatz als gebauten Hügel liest. Sie liegen auf
    # dem Rand, ihre Höhe ist klein, deshalb gilt die Prüfung oben nicht für sie.
    # Die Anhöhe (A-7, D-238) trägt dieselbe Mauer auf ihrer höheren Kuppe, geschlossen und
    # aus größeren Steinen: ein altes Fundament, kein Hügel wie die anderen.
    # Die Klippe (D-389) trägt keine Mauer, sondern Felszacken auf ihrer Kante: gewachsener
    # Stein, kein Bauwerk. So liest man sie anders als die Anhöhe.
    for z in karte.get("zones", []):
        if z.get("kind") == "cliff":
            for rx, ry, rb, rh in z["rects"]:
                for sx, sy in rundrechteck(rx + 0.06, ry + 0.06, rb - 0.12, rh - 0.12, INSEL_ECKE, 0.3):
                    h = rnd.uniform(0.1, 0.19)
                    dinge.append({"art": "zacke", "x": round(sx + rnd.uniform(-0.03, 0.03), 3),
                                  "y": round(sy + rnd.uniform(-0.03, 0.03), 3), "r": round(h * rnd.uniform(0.9, 1.3), 3),
                                  "h": round(h, 3), "farbe": rnd.randrange(3), "insel": True,
                                  "hoehe": o.get("klippe", KLIPPE)})
            continue
        hoch = z.get("kind") == "height"
        for rx, ry, rb, rh in z["rects"]:
            kante = rundrechteck(rx + 0.04, ry + 0.04, rb - 0.08, rh - 0.08, INSEL_ECKE, 0.22)
            for schicht, versatz in ((0, 0.0), (1, 0.5)):
                for k in range(len(kante)):
                    a, b = kante[k], kante[(k + 1) % len(kante)]
                    sx, sy = a[0] + (b[0] - a[0]) * versatz, a[1] + (b[1] - a[1]) * versatz
                    if schicht and not hoch and rnd.random() < 0.35:
                        continue  # obere Lage mit Lücken: gesetzt, nicht gemauert
                    g = 1.25 if hoch else 1.0
                    stein = {"art": "kantenstein", "x": round(sx + rnd.uniform(-0.03, 0.03), 3),
                             "y": round(sy + rnd.uniform(-0.03, 0.03), 3), "r": round(rnd.uniform(0.1, 0.14) * g, 3),
                             "h": round(rnd.uniform(0.09, 0.13) * g, 3), "farbe": rnd.randrange(3), "insel": True,
                             "lage": schicht}
                    if hoch:
                        stein["hoehe"] = o.get("anhoehe", ANHOEHE)
                    dinge.append(stein)

    for (ax, ay), (bx, by) in ((a, b) for w in weglinien for a, b in zip(w, w[1:])):
        lang = math.dist((ax, ay), (bx, by))
        if lang < 1e-6:
            continue
        nx, ny = -(by - ay) / lang, (bx - ax) / lang
        for k in range(max(1, round(lang / 0.55))):
            if rnd.random() < 0.45:
                continue
            t = rnd.random()
            seite = rnd.choice((-1, 1))
            dw = WEGBREITE / 2 + rnd.uniform(-0.04, 0.06)
            x, y = ax + (bx - ax) * t + nx * dw * seite, ay + (by - ay) * t + ny * dw * seite
            if any(cx - 0.05 < x < cx + 1.05 and cy - 0.05 < y < cy + 1.05 for cx, cy in inseln):
                continue
            dinge.append({"art": "halme", "x": round(x, 3), "y": round(y, 3), "r": 0.08,
                          "h": round(rnd.uniform(0.08, 0.14), 3), "farbe": rnd.randrange(3)})

    # Schluchtkanten: Felsbrocken säumen beide Kanten bis in den Wald, ausgenommen dort,
    # wo der Weg auf die Brücke geht. Die Brücke liegt über jedem Wegstück, das die
    # Schlucht quer schneidet.
    for gx, gy, gb, gh in schluchten:
        for kante, innen in ((gx, 1), (gx + gb, -1)):
            y = gy
            while y < gy + gh:
                y += rnd.uniform(0.22, 0.4)
                if wegeabstand(alle, kante, y) < WEGBREITE * 0.75:
                    continue
                h = rnd.uniform(0.18, 0.42)
                dinge.append({"art": "fels", "x": round(kante + innen * rnd.uniform(-0.05, 0.12), 3), "y": round(y, 3),
                              "r": round(h * rnd.uniform(0.8, 1.1), 3), "h": round(h, 3), "farbe": rnd.randrange(3)})
        for (ax, ay), (bx, by) in zip(pfad, pfad[1:]):
            if ay == by and gy < ay < gy + gh and min(ax, bx) <= gx and max(ax, bx) >= gx + gb:
                dinge.append({"art": "bruecke", "x": round(gx + gb / 2, 3), "y": ay, "r": 0.0, "h": 0.0,
                              "laenge": round(gb + 0.5, 3)})

    plan = {
        "kamera": kamera, "sonne": sonne, "licht": o["licht"], "himmel": o["himmel"],
        "breite": W, "hoehe": H, "rand": [MX, MY], "px": C, "bild": [BB, HH],
        "inselhoehe": o["inselhoehe"], "anhoehe": o.get("anhoehe", ANHOEHE), "klippe": o.get("klippe", KLIPPE),
        "furten": karte.get("fords", []), "wehen": karte.get("snowdrifts", []), "weglinie": [[round(a, 4), round(b, 4)] for a, b in weglinie],
        "weglinien": [[[round(a, 4), round(b, 4)] for a, b in w]
                      for w in ([t for w in weglinien[:1] for t in ausser_stollen(w, pfad, stollen)] + weglinien[1:]
                                if stollen else weglinien)],
        "inseln": karte.get("zones", []), "festung": list(fest), "dinge": dinge,
        "tor": list(lage["tor"]), "blick": list(lage["blick"]), "inselecke": INSEL_ECKE,
        "mauern": [[[round(a, 3), round(b, 3)] for a, b in gerundet(m, 0.3)] for m in lage["mauern"]], "farben": o["farben"],
        "waldfarben": o["wald"]["farben"], "schluchten": schluchten,
    }
    os.makedirs(ziel, exist_ok=True)
    json.dump(plan, open(os.path.join(ziel, "plan.json"), "w"), indent=1)
    boden(plan, o, ziel, rnd)
    return plan


def boden(plan, o, ziel, rnd):
    """Bodenfarbe aus den gemalten Texturen der Kampagnenkarte (eine Welt mit ihr)."""
    W, H = plan["breite"], plan["hoehe"]
    MX, MY = plan["rand"]
    C = plan["px"]
    BB, HH = plan["bild"]
    at = lambda x, y: ((x + MX) * C, (y + MY) * C)

    def flaeche(quelle, weich, zellen):
        q = Image.open(os.path.join(WURZEL, quelle)).convert("RGB")
        f = zellen * C / (min(q.size) * 0.6)
        q = q.resize((round(q.width * f), round(q.height * f)), Image.LANCZOS)
        stueck = int(min(q.size) * 0.6)
        bild = Image.new("RGB", (BB, HH))
        maske = Image.new("L", (stueck, stueck), 0)
        ImageDraw.Draw(maske).ellipse((weich, weich, stueck - weich, stueck - weich), fill=255)
        maske = maske.filter(ImageFilter.GaussianBlur(weich / 2))
        for y in range(-stueck // 2, HH + stueck // 2, stueck // 3):
            for x in range(-stueck // 2, BB + stueck // 2, stueck // 3):
                ox, oy = rnd.randint(0, q.width - stueck), rnd.randint(0, q.height - stueck)
                teil = q.crop((ox, oy, ox + stueck, oy + stueck))
                if rnd.random() < 0.5:
                    teil = teil.transpose(Image.FLIP_LEFT_RIGHT)
                bild.paste(teil, (x, y), maske)
        return bild

    gras = flaeche(o["texturen"]["gras"], C // 8, 1.3)
    gras = Image.blend(gras, gras.filter(ImageFilter.MedianFilter(max(3, 2 * (C // 26) + 1))), 0.55)
    tonung = Image.effect_noise((max(2, BB // (C * 3)), max(2, HH // (C * 3))), 60).resize((BB, HH), Image.BICUBIC)
    gras = Image.composite(ImageEnhance.Brightness(gras).enhance(0.86), gras,
                           tonung.point(lambda v: max(0, min(255, (v - 128) * 4))))
    # Warmes Licht (später Nachmittag) macht Gras gelb wie ein Stoppelfeld; `grastoene`
    # gleicht das am Gras selbst aus, damit Licht und Sonne des Orts bleiben (Review 2).
    if "grastoene" in o:
        kanaele = [k.point(lambda v, f=f: min(255, round(v * f))) for k, f in zip(gras.split(), o["grastoene"])]
        gras = Image.merge("RGB", kanaele)
    erde = flaeche(o["texturen"]["weg"], C // 8, 1.1)
    erde = ImageEnhance.Color(erde.filter(ImageFilter.MedianFilter(max(3, 2 * (C // 10) + 1)))).enhance(0.75)
    erde = Image.blend(erde, erde.filter(ImageFilter.GaussianBlur(C * 0.08)), 0.5)
    # Waldboden dunkel und kühl, Lichtung hell: Der Blick bleibt auf dem Feld.
    bild = ImageEnhance.Brightness(ImageEnhance.Color(gras).enhance(0.75)).enhance(0.45)
    offen = Image.new("L", (BB, HH), 0)
    ImageDraw.Draw(offen).rounded_rectangle((*at(-0.25, -0.25), *at(W + 0.25, H + 0.25)), radius=C * 0.9, fill=255)
    fx, fy, fr = plan["festung"]
    ImageDraw.Draw(offen).ellipse((*at(fx - fr, fy - fr), *at(fx + fr, fy + fr)), fill=255)
    bild.paste(gras, (0, 0), offen.filter(ImageFilter.GaussianBlur(C * 0.3)))

    rauschen = Image.effect_noise((BB // 12, HH // 12), 70).resize((BB, HH), Image.BICUBIC)
    wege = plan.get("weglinien", [plan["weglinie"]])
    linien = [[at(*p) for p in w] for w in wege]

    def wegmaske(breite):
        m = Image.new("L", (BB, HH), 0)
        r = breite / 2
        for linie in linien:
            ImageDraw.Draw(m).line(linie, fill=255, width=round(breite), joint="curve")
            for x, y in (linie[0], linie[-1]):
                ImageDraw.Draw(m).ellipse((x - r, y - r, x + r, y + r), fill=255)
        return m

    furche = wegmaske(C * (WEGBREITE + 0.25)).filter(ImageFilter.GaussianBlur(C * 0.06))
    bild.paste(Image.new("RGB", (BB, HH), (40, 32, 16)), (0, 0), furche.point(lambda v: int(v * 0.5)))
    wm = ImageChops.subtract(wegmaske(C * WEGBREITE).filter(ImageFilter.GaussianBlur(C * 0.03)),
                             rauschen.point(lambda v: max(0, v - 165)))
    bild.paste(erde, (0, 0), wm)
    spur = wegmaske(C * 0.35).filter(ImageFilter.GaussianBlur(C * 0.12))
    bild.paste(ImageChops.multiply(bild, Image.new("RGB", (BB, HH), (205, 185, 165))), (0, 0), spur.point(lambda v: int(v * 0.6)))
    # Vorplatz vor dem Tor (D-191): gepflastert, Steine nach Plan, damit das Übermalen
    # sie als Pflaster liest und nicht als hellen Fleck (W6, Lichthof).
    tx, ty = plan["tor"]
    bx, by = plan["blick"]
    mx, my = tx + bx * 0.55, ty + by * 0.55
    platz = Image.new("L", (BB, HH), 0)
    ImageDraw.Draw(platz).ellipse((*at(mx - 0.95, my - 0.75), *at(mx + 0.95, my + 0.75)), fill=255)
    platz = platz.filter(ImageFilter.GaussianBlur(C * 0.12))
    pflaster = Image.new("RGB", (BB, HH), (78, 72, 64))
    zeichnen = ImageDraw.Draw(pflaster)
    for gy in range(int((my - 1) * 8), int((my + 1) * 8) + 1):
        for gx in range(int((mx - 1.2) * 8), int((mx + 1.2) * 8) + 1):
            px, py = gx / 8 + (0.0625 if gy % 2 else 0) + rnd.uniform(-0.01, 0.01), gy / 8 + rnd.uniform(-0.01, 0.01)
            g = rnd.randint(120, 168)
            x0, y0 = at(px - 0.055, py - 0.05)
            x1, y1 = at(px + 0.055, py + 0.05)
            zeichnen.rounded_rectangle((x0, y0, x1, y1), radius=C * 0.02, fill=(g, g - 6, g - 14))
    bild.paste(pflaster, (0, 0), platz)
    # Furt (A-7, D-238): Wasser über dem Weg, so weit die Furt reicht, mit Trittsteinen in
    # der Spur. Klar vom Tümpel des Sumpfs zu unterscheiden: heller, mit Uferkante quer zum Weg.
    if plan["furten"]:
        wasser = Image.new("L", (BB, HH), 0)
        for rx, ry, rb, rh in plan["furten"]:
            ImageDraw.Draw(wasser).rounded_rectangle((*at(rx - 0.1, ry - 0.1), *at(rx + rb + 0.1, ry + rh + 0.1)),
                                                      radius=C * 0.35, fill=255)
        wasser = ImageChops.multiply(wasser, wegmaske(C * (WEGBREITE + 0.5))).filter(ImageFilter.GaussianBlur(C * 0.08))
        ufer = wasser.filter(ImageFilter.MaxFilter(max(3, 2 * (C // 12) + 1)))
        bild.paste(Image.new("RGB", (BB, HH), (58, 50, 34)), (0, 0), ufer.point(lambda v: int(v * 0.6)))
        flut = Image.new("RGB", (BB, HH), tuple(o["farben"].get("furt", (78, 120, 118))))
        flut = Image.composite(ImageEnhance.Brightness(flut).enhance(1.25), flut, rauschen.point(lambda v: 255 if v > 150 else 0)
                               .filter(ImageFilter.GaussianBlur(C * 0.05)))
        bild.paste(flut, (0, 0), wasser.point(lambda v: int(v * 0.85)))
        steine = ImageDraw.Draw(bild)
        for rx, ry, rb, rh in plan["furten"]:
            for k in range(int(max(rb, rh) * 4)):
                t = (k + 0.5) / (max(rb, rh) * 4)
                px, py = (rx + rb * t, ry + rh / 2) if rb >= rh else (rx + rb / 2, ry + rh * t)
                px += rnd.uniform(-0.18, 0.18); py += rnd.uniform(-0.18, 0.18)
                if wegeabstand(wege, px, py) > WEGBREITE / 2:
                    continue
                g = rnd.randint(132, 170)
                steine.ellipse((*at(px - 0.09, py - 0.06), *at(px + 0.09, py + 0.06)), fill=(g, g - 4, g - 12))
        wasser.save(os.path.join(ziel, "maske-furt.png"))
    # Schneewehe (D-389): frischer, weicher Schnee über dem Weg, so weit die Wehe reicht,
    # mit hellen Kuppen und blauem Schatten in den Mulden. Die Spur ist zugeweht, der Weg
    # bleibt an seinen Rändern zu ahnen.
    if plan.get("wehen"):
        wehe = Image.new("L", (BB, HH), 0)
        for rx, ry, rb, rh in plan["wehen"]:
            ImageDraw.Draw(wehe).rounded_rectangle((*at(rx - 0.15, ry - 0.2), *at(rx + rb + 0.15, ry + rh + 0.2)),
                                                    radius=C * 0.5, fill=255)
        wehe = ImageChops.multiply(wehe, wegmaske(C * (WEGBREITE + 0.7))).filter(ImageFilter.GaussianBlur(C * 0.14))
        schatten = Image.new("RGB", (BB, HH), tuple(o["farben"].get("wehenschatten", (176, 192, 220))))
        bild.paste(schatten, (0, 0), wehe.point(lambda v: int(v * 0.9)))
        kuppen = Image.new("RGB", (BB, HH), tuple(o["farben"].get("wehe", (244, 247, 252))))
        bild.paste(kuppen, (0, 0), ImageChops.multiply(wehe, rauschen.point(lambda v: min(255, max(0, (v - 70) * 3))))
                   .filter(ImageFilter.GaussianBlur(C * 0.05)))
        wehe.save(os.path.join(ziel, "maske-wehe.png"))
    wegmaske(C * WEGBREITE).save(os.path.join(ziel, "maske-weg.png"))
    # Schlucht (D-377): von den Kanten zur Mitte dunkler Fels, tief unten kalter Dunst.
    # Gemalt statt gebaut; das Übermalen macht daraus Felswände, die Kantenbrocken und die
    # Brücke stehen in 3D darüber.
    for gx, gy, gb, gh in plan.get("schluchten", []):
        x0, y0 = at(gx, gy)
        x1, y1 = at(gx + gb, gy + gh)
        x0, x1, y0, y1 = round(x0), round(x1), max(0, round(y0)), min(HH, round(y1))
        breite = x1 - x0
        verlauf = Image.new("RGB", (breite, 1))
        fels, tief, dunst = (136, 140, 150), (14, 18, 28), (62, 76, 98)
        for k in range(breite):
            t = min(k, breite - 1 - k) / (breite / 2)  # 0 an der Kante, 1 in der Mitte
            wand = min(1.0, t / 0.55) ** 0.8
            farbe = [round(f + (q - f) * wand) for f, q in zip(fels, tief)]
            nebel = max(0.0, (t - 0.7) / 0.3) * 0.3
            verlauf.putpixel((k, 0), tuple(round(c + (n - c) * nebel) for c, n in zip(farbe, dunst)))
        tiefe = verlauf.resize((breite, y1 - y0))
        # Felsrippen: senkrecht gezogenes Rauschen, damit die Wände nach Stein und nicht
        # nach Wasser aussehen.
        rippen = Image.effect_noise((max(2, breite // (C // 6)), max(2, (y1 - y0) // C)), 90).resize((breite, y1 - y0), Image.BICUBIC)
        tiefe = Image.composite(ImageEnhance.Brightness(tiefe).enhance(1.5), ImageEnhance.Brightness(tiefe).enhance(0.7),
                                rippen.point(lambda v: max(0, min(255, (v - 128) * 3 + 128))))
        maske = Image.new("L", (breite, y1 - y0), 0)
        ImageDraw.Draw(maske).rectangle((C * 0.04, 0, breite - C * 0.04, y1 - y0), fill=255)
        bild.paste(tiefe, (x0, y0), maske.filter(ImageFilter.GaussianBlur(C * 0.05)))
        # Schneelippe an beiden Kanten: hell, damit die Kante sich vom Abgrund abhebt.
        lippe = ImageDraw.Draw(bild)
        for kx in (x0, x1):
            for y in range(y0, y1, max(1, C // 12)):
                w = rnd.uniform(0.04, 0.1) * C
                lippe.ellipse((kx - w, y, kx + w, y + C // 8), fill=(214, 222, 234))

    # Inseln: festgetretene Erde, etwas heller und wärmer als der Weg, damit man sie als
    # Bauplatz liest und nicht als Wegstück. Die Oberseite deckt genau die Zellen.
    # Inseln: festgetretene, etwas dunklere Erde mit Moos am Rand, damit sie sich vom
    # sandigen Weg abheben und als Bauplatz, nicht als Wegstück gelesen werden.
    # Seit Grafik 11 (D-192): Grashügel statt Erdfläche. Etwas heller und wärmer als die
    # Wiese, damit die Kuppe Licht fängt, mit ausgetretenen Flecken; Erde nur noch an der
    # Stirnseite (diorama.py dunkelt sie ab).
    insel = ImageEnhance.Color(ImageEnhance.Brightness(gras).enhance(1.12)).enhance(1.05)
    insel = Image.composite(ImageEnhance.Brightness(ImageEnhance.Color(erde).enhance(0.8)).enhance(0.95), insel,
                            rauschen.point(lambda v: 255 if v > 196 else 0).filter(ImageFilter.GaussianBlur(C * 0.08))
                            .point(lambda v: int(v * 0.7)))
    im = Image.new("L", (BB, HH), 0)
    for z in plan["inseln"]:
        for rx, ry, rb, rh in z["rects"]:
            ImageDraw.Draw(im).rounded_rectangle((*at(rx + 0.03, ry + 0.03), *at(rx + rb - 0.03, ry + rh - 0.03)),
                                                 radius=C * INSEL_ECKE, fill=255)
    im.save(os.path.join(ziel, "maske-inseln.png"))
    bild.save(os.path.join(ziel, "boden.png"))
    insel.save(os.path.join(ziel, "insel.png"))


if __name__ == "__main__":
    plane(sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 96)
