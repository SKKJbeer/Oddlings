"""Retusche des Kampfplatzes 2-6b „Schmiedeherz“ (R2-D Teil 4, D-435).

FLUX malt die Balkenrahmen der Mundlöcher als Leitern ohne Öffnung und macht aus der Torburg dunkle
Felsplatten. Dieses Skript setzt beides weich aus dem 3D-Render wieder ein; Felsrücken, Vorplatz und
Wald bleiben gemalt. Maße in Pixeln des Rohbilds 1024 × 576.

    python3 mission26b-retusche.py <rohbild.png> <render.png> <ausgabe.png>
"""
import sys
from PIL import Image, ImageDraw, ImageFilter

ROH, RENDER, ZIEL = sys.argv[1], sys.argv[2], sys.argv[3]
bild = Image.open(ROH).convert("RGB")
B, H = bild.size
modell = Image.open(RENDER).convert("RGB").resize((B, H), Image.LANCZOS)

# Mundlöcher links und rechts am Felsrücken, die Höhle am Eingang links (FLUX macht einen Felsen
# daraus), dann die beiden Mauerzüge der Torburg.
STUECKE = [((396, 148, 434, 230), 5), ((590, 148, 630, 230), 5), ((74, 316, 172, 394), 6),
           ((842, 120, 940, 300), 7), ((888, 305, 950, 462), 7)]
for kasten, weich in STUECKE:
    maske = Image.new("L", (B, H), 0)
    ImageDraw.Draw(maske).rounded_rectangle(kasten, radius=10, fill=255)
    bild = Image.composite(modell, bild, maske.filter(ImageFilter.GaussianBlur(weich)))
bild.save(ZIEL)
print("✓", ZIEL)
