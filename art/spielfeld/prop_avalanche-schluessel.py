#!/usr/bin/env python3
"""Stellt das Schneebrett frei (R2-D, D-415).

prop_avalanche-schluessel.py <rohbild.png> <frei.png>

Warum ein Farbschlüssel statt freistellen.py: Das Modell (isnet) hielt die hellen
Schneeblöcke vor dem dunklen Grund für Hintergrund und ließ nur einen Stein stehen.
Der Grund ist hier fast einfarbig dunkel-blaugrau, der Schnee hell: Abstand zur
Grundfarbe ergibt die Deckung, weich an der Kante. Kleine Splitter fallen weg.
"""
import sys
import numpy as np
from PIL import Image, ImageFilter

ein, aus = sys.argv[1], sys.argv[2]
bild = np.asarray(Image.open(ein).convert("RGB")).astype(np.float32)
h, w, _ = bild.shape
rand = np.concatenate([bild[:8].reshape(-1, 3), bild[-8:].reshape(-1, 3),
                       bild[:, :8].reshape(-1, 3), bild[:, -8:].reshape(-1, 3)])
grund = np.median(rand, axis=0)
abstand = np.sqrt(((bild - grund) ** 2).sum(axis=2))
# unter 40 ist Grund, über 90 sicher Schnee oder Stein
deckung = np.clip((abstand - 40) / 50, 0, 1)
maske = Image.fromarray((deckung * 255).astype(np.uint8))
# Löcher in Spalten schließen, Kante leicht nach innen
maske = maske.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(7))
maske = maske.filter(ImageFilter.GaussianBlur(1.2))
# Splitter weg: Flächen, die nicht an die größte grenzen, fallen über einen
# kräftigen Öffnen-Schritt (Min dann Max) heraus; die Hauptmasse bleibt.
grob = maske.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.MaxFilter(9))
m = np.minimum(np.asarray(maske), np.asarray(grob)).astype(np.float32)
rgba = np.dstack([bild, m]).astype(np.uint8)
out = Image.fromarray(rgba, "RGBA")
out = out.crop(out.getbbox())
# Eigener Schatten nach rechts unten wie bei Türmen und Bäumen (Licht von links
# oben): ohne ihn verschwindet der weiße Haufen im Schnee neben dem Weg.
bw, bh = out.size
dx, dy = int(bw * 0.06), int(bh * 0.07)
leinwand = Image.new("RGBA", (bw + dx + 12, bh + dy + 12), (0, 0, 0, 0))
schatten = Image.new("RGBA", out.size, (52, 66, 96, 0))
schatten.putalpha(out.getchannel("A").point(lambda v: int(v * 0.5)))
schatten = schatten.filter(ImageFilter.GaussianBlur(5))
leinwand.alpha_composite(schatten, (6 + dx, 6 + dy))
leinwand.alpha_composite(out, (6, 6))
out = leinwand
out.save(aus)
print("✓", aus, out.size)
