# Schneewehe auf Feld 8 bis 9, Zeile 7 (Weg 7,0 bis 8,0) von Mission 2-4 neu setzen (wie mission23-wehe.py, Schritt 3).
# FLUX laesst die Wehe aus dem Render als blauen Fleck stehen; neun Ellipsen, Licht von links oben.
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import math, random, sys
rnd = random.Random(4)
src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGB')
W, H = im.size; cx = W / 24; cy = H / 13
def at(x, y): return ((x + 4) * cx, (y + 2) * cy)
x0, yc = at(8.45, 7.5); x1, _ = at(9.55, 7.5)
mask = Image.new('L', (W, H), 0); dm = ImageDraw.Draw(mask)
k = 9
for i in range(k):
    t = i / (k - 1); x = x0 + (x1 - x0) * t
    ry = cy * (0.40 + 0.08 * math.sin(t * math.pi) + rnd.uniform(-0.06, 0.06)); rx = cx * 0.5
    yy = yc + rnd.uniform(-0.08, 0.08) * cy
    dm.ellipse((x - rx, yy - ry, x + rx, yy + ry), fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(cy * 0.12))
lit = ImageChops.subtract(mask, ImageChops.offset(mask, -4, -5))
top = ImageChops.subtract(mask, ImageChops.offset(mask, 4, 5))
out = Image.composite(Image.new('RGB', (W, H), (236, 241, 250)), im, mask.point(lambda v: int(v * 0.93)))
out = Image.composite(Image.new('RGB', (W, H), (186, 198, 224)), out, lit.filter(ImageFilter.GaussianBlur(3)).point(lambda v: min(255, v * 3)))
out = Image.composite(Image.new('RGB', (W, H), (252, 253, 255)), out, top.filter(ImageFilter.GaussianBlur(2)).point(lambda v: min(255, v * 2)))
cs = ImageChops.subtract(ImageChops.offset(mask, 5, 9).filter(ImageFilter.GaussianBlur(6)), mask).point(lambda v: int(v * 0.5))
out = Image.composite(Image.new('RGB', (W, H), (150, 166, 198)), out, cs)
out.save(dst)
