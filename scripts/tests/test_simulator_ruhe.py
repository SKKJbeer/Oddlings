"""Tests für scripts/simulator-ruhe.py (D-474).

python3 -m unittest discover -s scripts/tests
"""
import importlib.util, unittest
from pathlib import Path

PFAD = Path(__file__).resolve().parent.parent / "simulator-ruhe.py"
spec = importlib.util.spec_from_file_location("simulator_ruhe", PFAD)
sr = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sr)


def folge(*werte):
    it = iter(werte)
    return lambda: next(it)


class Last(unittest.TestCase):
    def test_liest_die_erste_zahl(self):
        # So stand es im Protokoll des roten Laufs.
        self.assertEqual(sr.einminutenlast("{ 697.16 483.70 246.21 }\n"), 697.16)

    def test_unbekannte_zeile(self):
        self.assertIsNone(sr.einminutenlast(""))
        self.assertIsNone(sr.einminutenlast("{ x }"))


class Warten(unittest.TestCase):
    def test_wartet_bis_die_last_faellt(self):
        geschlafen = []
        ruhig, last, gewartet = sr.warte(folge(697.0, 502.0, 289.0), geschlafen.append, 300, 420, 15)
        self.assertEqual((ruhig, last, gewartet), (True, 289.0, 30))
        self.assertEqual(geschlafen, [15, 15])

    def test_schon_ruhig_wartet_nicht(self):
        geschlafen = []
        self.assertEqual(sr.warte(folge(120.0), geschlafen.append, 300, 420, 15), (True, 120.0, 0))
        self.assertEqual(geschlafen, [])

    def test_gibt_nach_der_hoechstzeit_auf(self):
        ruhig, last, gewartet = sr.warte(lambda: 650.0, lambda s: None, 300, 60, 15)
        self.assertFalse(ruhig)
        self.assertEqual((last, gewartet), (650.0, 60))

    def test_unlesbare_last_zaehlt_nicht_als_ruhig(self):
        ruhig, _, _ = sr.warte(lambda: None, lambda s: None, 300, 30, 15)
        self.assertFalse(ruhig)


if __name__ == "__main__":
    unittest.main()
