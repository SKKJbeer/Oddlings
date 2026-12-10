"""Schrittlänge aus dem Fußabdruck je Bild (G-1, D-551), ohne Blender und ohne Bilder.

figur.py schreibt für jedes Laufbild den Bodenpunkt (`abdruck`: Bildpunkt x, y und
Weltpunkt `welt`); folge.py rechnet daraus mit `schritt_px`, wie weit der stehende
Fuß je Schritt im Bild zurückwandert. Eigenes Modul, damit die Rechnung ohne die
ganze Kette prüfbar ist (tools/art-check/tests/test_gang.py).
"""

# Zwei Bodenpunkte gehören zum selben stehenden Fuß, wenn sie in der Welt
# näher als das beieinander liegen (Modelleinheiten, Figur etwa 1 hoch).
GLEICHER_FUSS = 0.06


def schritt_px(abdruck):
    """Schritt in Bildpunkten: halber Zyklus, aus den Bildpaaren mit demselben Standfuß.

    Solange derselbe Fuß steht, wandert sein Abdruck um so viel zurück, wie der
    Körper vorankommt. Ihr Mittel mal Bildzahl ist ein Zyklus, also zwei Schritte.
    Läuft der Standfuß vorwärts (Blick nach links, also x wächst), ist das Skelett
    falsch gebeugt: dann ValueError statt einer Rutschfigur.
    """
    n = len(abdruck)
    wege = []
    for i in range(n):
        a, b = abdruck[i], abdruck[(i + 1) % n]
        if sum((p - q) ** 2 for p, q in zip(a["welt"], b["welt"])) ** 0.5 < GLEICHER_FUSS:
            wege.append(b["x"] - a["x"])
    if not wege:
        raise ValueError("kein Bildpaar mit demselben Standfuß")
    mittel = sum(wege) / len(wege)
    if mittel >= 0:
        raise ValueError(f"Standfuß läuft vorwärts ({mittel:+.2f} px je Bild), Knie falsch gebeugt")
    return -mittel * n / 2
