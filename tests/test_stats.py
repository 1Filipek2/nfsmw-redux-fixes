import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "bench"))

import stats


class StatsTest(unittest.TestCase):
    def analyse(self, frametimes, warmup=0.0):
        lines = ["Application,TimeInMs,MsBetweenPresents,MsCPUBusy,MsGPUBusy"]
        now = 0.0
        for ft in frametimes:
            now += ft
            lines.append(f"game.exe,{now},{ft},6.0,NA")
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "run.csv"
            path.write_text("\n".join(lines), encoding="utf-8")
            return stats.analyse(str(path), "GAME.exe", warmup)

    def test_steady_run(self):
        result = self.analyse([10.0] * 1001)
        self.assertAlmostEqual(result["avg_fps"], 100.1)
        self.assertEqual(result["p99_ms"], 10.0)
        self.assertEqual(result["cpu_ms"], 6.0)
        self.assertEqual(result["stutters"], 0)

    def test_stutters_and_one_percent_low(self):
        result = self.analyse([10.0] * 198 + [50.0] * 2)
        self.assertEqual(result["stutters"], 2)
        self.assertAlmostEqual(result["low1_fps"], 20.0)

    def test_warmup_is_cut_by_time(self):
        result = self.analyse([50.0] * 20 + [10.0] * 200, warmup=1.0)
        self.assertEqual(result["stutters"], 0)

    def test_capture_shorter_than_warmup(self):
        with self.assertRaises(SystemExit):
            self.analyse([10.0] * 10, warmup=5.0)


if __name__ == "__main__":
    unittest.main()
