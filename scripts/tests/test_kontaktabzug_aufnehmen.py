"""Tests für scripts/kontaktabzug-aufnehmen.py (D-540 bis D-543).

Ein falsches `xcrun` im Suchpfad spielt den Simulator: es schreibt Bilder und
die Messung der App und protokolliert jeden Aufruf.

python3 -m unittest discover -s scripts/tests
"""
import importlib.util, io, json, os, stat, sys, tempfile, unittest
from contextlib import redirect_stdout
from pathlib import Path

HIER = Path(__file__).resolve().parent
WURZEL = HIER.parent.parent
spec = importlib.util.spec_from_file_location("aufnehmen", HIER.parent / "kontaktabzug-aufnehmen.py")
aufnehmen = importlib.util.module_from_spec(spec)
spec.loader.exec_module(aufnehmen)

FALSCHES_XCRUN = r"""#!/bin/sh
echo "$*" >> "$PROTOKOLL"
shift  # simctl
case "$1" in
  get_app_container) echo "$DATEN" ;;
  terminate)
    # Die beendete App hat gerade noch ihre Messung geschrieben (Lauf 48480862408).
    [ -n "$LETZTE" ] && echo '{"maxEnemies": 99}' > "$DATEN/Documents/kontaktabzug-$LETZTE.json"
    : ;;
  launch)
    echo "vorhanden beim Start: $(ls "$DATEN/Documents")" >> "$PROTOKOLL"
    knoten=$6
    echo "{\"maxEnemies\": 7, \"knoten\": \"$knoten\"}" > "$DATEN/Documents/kontaktabzug-mission-$knoten.json" ;;
  io)
    case "$4" in
      *"$HAENGT"*) sleep 5 ;;
      *) echo png > "$4" ;;
    esac ;;
esac
"""


class Aufnehmen(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        bin_ = self.tmp / "bin"
        bin_.mkdir()
        xcrun = bin_ / "xcrun"
        xcrun.write_text(FALSCHES_XCRUN)
        xcrun.chmod(xcrun.stat().st_mode | stat.S_IEXEC)
        (self.tmp / "daten" / "Documents").mkdir(parents=True)
        self.protokoll = self.tmp / "protokoll.txt"
        self.alt = dict(os.environ)
        os.environ.update(PATH=f"{bin_}:{os.environ['PATH']}", PROTOKOLL=str(self.protokoll),
                          DATEN=str(self.tmp / "daten"), HAENGT="nie", LETZTE="")

    def tearDown(self):
        os.environ.clear()
        os.environ.update(self.alt)

    def lauf(self, paare):
        ausgabe = io.StringIO()
        with redirect_stdout(ausgabe):
            warnungen = aufnehmen.aufnehmen("UDID", self.tmp / "abzug", paare, schlafen=lambda s: None)
        return warnungen, ausgabe.getvalue()

    def test_every_mission_gets_five_pictures_and_its_own_measurement(self):
        warnungen, _ = self.lauf([("m1", "mission-m1"), ("2-1", "mission-2-1")])
        self.assertEqual(warnungen, [])
        for knoten in ("m1", "2-1"):
            mappe = self.tmp / "abzug" / knoten
            self.assertEqual(sorted(p.name for p in mappe.glob("bild-*.png")), [f"bild-{i}.png" for i in range(1, 6)])
            self.assertEqual([p.name for p in mappe.glob("*.json")], [f"kontaktabzug-mission-{knoten}.json"])
        self.assertIn("| m1 | 5 | ja |", (self.tmp / "abzug" / "zeiten.md").read_text())

    def test_no_video_is_recorded(self):
        # D-540: die Aufnahme lief im Simulator weiter und füllte das Artefakt.
        self.lauf([("m1", "mission-m1")])
        self.assertNotIn("recordVideo", self.protokoll.read_text())

    def test_the_app_is_terminated_before_old_measurements_are_removed(self):
        # Die vorige Mission schreibt beim Beenden noch einmal; ihre Datei darf
        # nicht in der Mappe der nächsten landen (D-542).
        os.environ["LETZTE"] = "mission-vorher"
        self.lauf([("m2", "mission-m2")])
        mappe = self.tmp / "abzug" / "m2"
        self.assertEqual([p.name for p in mappe.glob("*.json")], ["kontaktabzug-mission-m2.json"])
        self.assertEqual(json.loads((mappe / "kontaktabzug-mission-m2.json").read_text())["maxEnemies"], 7)
        # Beim Start der Mission liegt keine fremde Messung mehr bereit.
        start = next(z for z in self.protokoll.read_text().splitlines() if z.startswith("vorhanden beim Start"))
        self.assertNotIn("mission-vorher", start)

    def test_a_hanging_screenshot_costs_one_picture_not_the_job(self):
        alt = aufnehmen.FOTO_HOECHSTENS
        aufnehmen.FOTO_HOECHSTENS = 1
        os.environ["HAENGT"] = "bild-3"
        try:
            warnungen, ausgabe = self.lauf([("m3", "mission-m3")])
        finally:
            aufnehmen.FOTO_HOECHSTENS = alt
        self.assertEqual(warnungen, ["m3: Bild 3 fehlt"])
        self.assertIn("::warning::Kontaktabzug m3: Bild 3 fehlt", ausgabe)
        self.assertEqual(len(list((self.tmp / "abzug" / "m3").glob("bild-*.png"))), 4)

    def test_a_missing_measurement_is_reported(self):
        warnungen, _ = self.lauf([("m4", "mission-anders")])
        self.assertEqual(warnungen, ["m4: keine Messung"])

    def test_the_campaign_lists_every_node_with_a_mission_in_region_order(self):
        paare = aufnehmen.knoten_mit_mission(WURZEL)
        self.assertEqual(paare[0], ("m1", "mission-01"))
        self.assertIn(("2-1", "mission-2-1"), paare)
        self.assertTrue(all(mission for _, mission in paare))
        self.assertGreater([k for k, _ in paare].index("2-1"), [k for k, _ in paare].index("m7"))


if __name__ == "__main__":
    unittest.main()
