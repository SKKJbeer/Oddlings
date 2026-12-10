"""Schrittlänge der Laufbilder (G-1, D-551): tools/figuren-3d/gang.py."""
import os, sys, unittest

WURZEL = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(WURZEL, "tools/figuren-3d"))
import gang  # noqa: E402


def abdruck(xs, fuesse):
    """Bildpunkte x je Bild, Fuß 0 oder 1 je Bild (Weltpunkt weit auseinander)."""
    return [{"x": x, "y": 400, "welt": [0.3 * f, 0, 0]} for x, f in zip(xs, fuesse)]


class SchrittTest(unittest.TestCase):
    def test_standfuss_wandert_zurueck(self):
        # Acht Bilder, je vier auf einem Fuß, 5 px zurück je Bild:
        # ein Zyklus 40 px, ein Schritt 20 px.
        xs = [300, 295, 290, 285, 300, 295, 290, 285]
        self.assertAlmostEqual(gang.schritt_px(abdruck(xs, [0] * 4 + [1] * 4)), 20)

    def test_fusswechsel_zaehlt_nicht(self):
        # Der Sprung beim Wechsel (285 -> 300) ist kein Rutschen und darf nicht zählen.
        xs = [300, 295, 290, 285, 300, 295, 290, 285]
        # Zählte er mit (alles derselbe Fuß), höbe er das Zurückwandern auf.
        self.assertAlmostEqual(gang.schritt_px(abdruck(xs, [0] * 4 + [1] * 4)), 20)
        with self.assertRaises(ValueError):
            gang.schritt_px(abdruck(xs, [0] * 8))

    def test_vorwaerts_rutschender_fuss_bricht_ab(self):
        xs = [285, 290, 295, 300, 285, 290, 295, 300]
        with self.assertRaises(ValueError):
            gang.schritt_px(abdruck(xs, [0] * 4 + [1] * 4))

    def test_ohne_standfuss_bricht_ab(self):
        with self.assertRaises(ValueError):
            gang.schritt_px(abdruck([300, 290, 280, 270], [0, 1, 0, 1]))


if __name__ == "__main__":
    unittest.main()
