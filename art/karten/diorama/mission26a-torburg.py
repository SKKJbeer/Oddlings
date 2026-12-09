"""Retusche des Kampfplatzes 2-6a „Eisbruch“ (R2-D Teil 3, D-430).

FLUX macht aus der Torburg rechts dunkle Felsplatten und nimmt den Rundtürmen die blauen Dächer.
Dieses Skript setzt die Torburg aus dem 3D-Render weich wieder ein: Mauern und Türme kommen aus dem
Modell, der gemalte Vorplatz und der Wald bleiben. Maße in Pixeln des Rohbilds 1024 × 576.

    python3 mission26a-torburg.py <rohbild.png> <render.png> <ausgabe.png>
"""
import sys
from PIL import Image, ImageDraw, ImageFilter

ROH, RENDER, ZIEL = sys.argv[1], sys.argv[2], sys.argv[3]
bild = Image.open(ROH).convert("RGB")
B, H = bild.size
modell = Image.open(RENDER).convert("RGB").resize((B, H), Image.LANCZOS)

# Zwei Mauerzüge mit Türmen: oben vom Vorplatz zum Wald, unten ebenso. Der Vorplatz dazwischen
# (Pflaster) bleibt gemalt.
TORBURG = [(842, 70, 945, 272), (880, 300, 948, 405)]
maske = Image.new("L", (B, H), 0)
zeichnen = ImageDraw.Draw(maske)
for kasten in TORBURG:
    zeichnen.rounded_rectangle(kasten, radius=18, fill=255)
bild = Image.composite(modell, bild, maske.filter(ImageFilter.GaussianBlur(7)))
bild.save(ZIEL)
print("✓", ZIEL)
