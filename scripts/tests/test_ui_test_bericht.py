"""Tests für scripts/ui-test-bericht.py (D-514).

python3 -m unittest discover -s scripts/tests
"""
import importlib.util, unittest
from pathlib import Path

PFAD = Path(__file__).resolve().parent.parent / "ui-test-bericht.py"
spec = importlib.util.spec_from_file_location("ui_test_bericht", PFAD)
ub = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ub)

# Zeilen wie in den CI-Protokollen vom 09.12.2026.
PROTOKOLL = """\
Test Case '-[OddlingsUITests.HUDE2ETests testA]' passed (114.376 seconds).
/x/E2EApp.swift:167: error: -[OddlingsUITests.BuildAndSellE2ETests testBuildChargesGoldAndSellRefunds] : Failed to tap "build.watch" Button: Timed out while evaluating UI query.
Test Case '-[OddlingsUITests.BuildAndSellE2ETests testBuildChargesGoldAndSellRefunds]' failed (281.882 seconds).
/x/GuideE2ETests.swift:17: error: -[OddlingsUITests.GuideE2ETests testHand] : XCTAssertEqual failed: ("build") is not equal to ("none")
Test Case '-[OddlingsUITests.GuideE2ETests testHand]' failed (16.932 seconds).
	OddlingsUITests-Runner (7429) encountered an error (The test runner crashed while preparing to run tests: x)
""".splitlines()


class Bericht(unittest.TestCase):
    def test_reads_cases_and_failures(self):
        faelle, fehler, laeufer = ub.lies(PROTOKOLL)
        self.assertEqual([f[1] for f in faelle], ["testA", "testBuildChargesGoldAndSellRefunds", "testHand"])
        self.assertEqual(faelle[1][2:], ("failed", 281.882))
        self.assertEqual(len(fehler), 2)
        self.assertEqual(len(laeufer), 1)

    def test_classifies_infrastructure_and_assertions(self):
        self.assertEqual(ub.art('Failed to tap "x": Timed out while evaluating UI query.'), "Infrastruktur")
        self.assertEqual(ub.art("Failed to terminate de.skkjbeer.oddlings:1"), "Infrastruktur")
        self.assertEqual(ub.art("Application 'x' has not loaded accessibility"), "Infrastruktur")
        self.assertEqual(ub.art("Test exceeded execution time allowance of 4 minutes"), "Hänger")
        self.assertEqual(ub.art('XCTAssertEqual failed: ("build") is not equal to ("none")'), "Prüfung")

    def test_report_lists_slowest_first_and_each_failure(self):
        text = ub.bericht(*ub.lies(PROTOKOLL))
        self.assertIn("3 Fälle", text)
        zeilen = text.splitlines()
        erste = zeilen[zeilen.index("| Langsamste Fälle | s |") + 2]
        self.assertIn("testBuildChargesGoldAndSellRefunds", erste)
        self.assertIn("| GuideE2ETests.testHand | Prüfung |", text)
        self.assertIn("| Testläufer | Infrastruktur |", text)

    def test_load_probe_is_averaged_and_bad_lines_skipped(self):
        last = ub.lastprobe(["10 2.0 50", "kaputt", "20 4.0 150"])
        self.assertEqual(last, (2, 3.0, 100.0, 150.0, 10.0))
        self.assertIsNone(ub.lastprobe([]))
        text = ub.bericht([], [], [], last)
        self.assertIn("App-CPU Ø 100 %", text)
        self.assertNotIn("stand still", text)

    def test_a_long_gap_in_the_probe_is_reported_as_a_stalled_runner(self):
        # Lauf 48494972406: 333 s ohne Probe, genau während des roten Falls.
        last = ub.lastprobe(["0 400 80", "10 410 90", "343 420 100", "353 400 90"])
        self.assertEqual(last[4], 333.0)
        self.assertIn("Läufer stand still:** 333 s", ub.bericht([], [], [], last))


if __name__ == "__main__":
    unittest.main()
