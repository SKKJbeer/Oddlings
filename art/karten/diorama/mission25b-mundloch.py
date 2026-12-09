"""Retusche des Kampfplatzes 2-5b „Tiefenhalle“ (R2-D Teil 2, D-424).

FLUX malt die Balkenrahmen der Mundlöcher, aber kein dunkles Loch dahinter, und setzt rechts oben
eine kleine Figur in den Schnee. Dieses Skript legt in jeden Rahmen eine dunkle Öffnung und deckt
die Figur mit Schnee von daneben zu. Maße in Pixeln des Rohbilds 1024 × 576.

    python3 mission25b-mundloch.py <rohbild.png> <ausgabe.png>
"""
import sys
from PIL import Image, ImageDraw, ImageFilter

ROH, ZIEL = sys.argv[1], sys.argv[2]
bild = Image.open(ROH).convert("RGB")
B, H = bild.size

# Öffnungen gleich hinter dem Rahmen, im Fels: links rechts vom Eingangsrahmen, rechts links vom
# Ausgangsrahmen. Oben gerundet wie ein Stollen, unten auf dem Weg.
OEFFNUNGEN = [(258, 117, 276, 160), (597, 117, 615, 160)]
dunkel = Image.new("RGB", (B, H), (22, 19, 20))
maske = Image.new("L", (B, H), 0)
zeichnen = ImageDraw.Draw(maske)
for x0, y0, x1, y1 in OEFFNUNGEN:
    zeichnen.rounded_rectangle((x0, y0, x1, y1), radius=(x1 - x0) // 2, fill=235)
bild = Image.composite(dunkel, bild, maske.filter(ImageFilter.GaussianBlur(1.6)))

# Figur rechts oben: Schnee aus dem Stück links daneben, weich eingesetzt.
FIGUR, VERSATZ = (758, 130, 808, 174), 80
x0, y0, x1, y1 = FIGUR
schnee = bild.crop((x0 - VERSATZ, y0, x1 - VERSATZ, y1))
weich = Image.new("L", schnee.size, 0)
ImageDraw.Draw(weich).ellipse((4, 4, schnee.width - 4, schnee.height - 4), fill=255)
bild.paste(schnee, (x0, y0), weich.filter(ImageFilter.GaussianBlur(4)))
bild.save(ZIEL)
print("✓", ZIEL)
