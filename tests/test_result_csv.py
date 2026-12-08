from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))

from modelica_reviewer.result_csv import parse_final_values


class ResultCsvTests(unittest.TestCase):
    def _write(self, content: str) -> Path:
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        path = Path(directory.name, "result.csv")
        path.write_text(content, encoding="utf-8")
        return path

    def test_exact_column_wins_over_qualified_suffix(self) -> None:
        path = self._write('"time","model.Q","Q"\n0,1,2\n1,3,4\n')
        parsed = parse_final_values(str(path), ["Q"])
        self.assertEqual(parsed.values["Q"], 4.0)
        self.assertEqual(parsed.final_time, 1.0)

    def test_ambiguous_suffix_is_rejected(self) -> None:
        path = self._write('"time","a.Q","b.Q"\n0,1,2\n')
        with self.assertRaisesRegex(ValueError, "Ambiguous suffix"):
            parse_final_values(str(path), ["Q"])

    def test_truncated_terminal_row_is_rejected(self) -> None:
        path = self._write('"time","Q"\n0,1\n1\n')
        with self.assertRaisesRegex(ValueError, "truncated terminal data"):
            parse_final_values(str(path), ["Q"])


if __name__ == "__main__":
    unittest.main()
