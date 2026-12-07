"""Tests für scripts/simulator-waehlen.py (D-403).

python3 -m unittest discover -s scripts/tests
"""
import importlib.util, unittest
from pathlib import Path

PFAD = Path(__file__).resolve().parent.parent / "simulator-waehlen.py"
spec = importlib.util.spec_from_file_location("simulator_waehlen", PFAD)
sw = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sw)

R = "com.apple.CoreSimulator.SimRuntime.iOS-"


def geraete(**laufzeiten):
    return {"devices": {R + k: [{"name": n, "udid": n} for n in v] for k, v in laufzeiten.items()}}


class SimulatorWahl(unittest.TestCase):
    def test_duo_wird_nicht_genommen(self):
        # So stand es im ersten Lauf auf xcode-27: das Duo zuerst in der Liste.
        d = geraete(**{"27-2": ["iPhone Duo", "iPhone 18", "iPhone 18 Pro", "iPhone 18 Pro Max"]})
        self.assertEqual(sw.waehle(d)[3], "iPhone 18 Pro")

    def test_neueste_laufzeit_und_neuestes_modell(self):
        d = geraete(**{"26-2": ["iPhone 17 Pro"], "27-2": ["iPhone 17", "iPhone 18"]})
        self.assertEqual(sw.waehle(d)[3], "iPhone 18")

    def test_laufzeit_als_zahl(self):
        d = geraete(**{"27-9": ["iPhone 18"], "27-10": ["iPhone 18 Pro"]})
        self.assertEqual(sw.waehle(d)[3], "iPhone 18 Pro")

    def test_sonderformen_nur_als_rueckfall(self):
        d = geraete(**{"27-2": ["iPhone Air", "iPhone 18e", "iPhone 18 Plus"]})
        self.assertEqual(sw.waehle(d)[3], "iPhone 18 Plus")

    def test_ohne_gewoehnliches_iphone_keine_wahl(self):
        d = geraete(**{"27-2": ["iPhone Duo", "iPad Pro 13-inch (M5)"]})
        self.assertIsNone(sw.waehle(d))


if __name__ == "__main__":
    unittest.main()
