from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))

from modelica_reviewer.cleanup import clean_openmodelica_artifacts


class CleanupTests(unittest.TestCase):
    def test_cleanup_preserves_source_extensions(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            fixtures = [root / name for name in ("source.c", "source.h", "run.bat", "trace.log")]
            for fixture in fixtures:
                fixture.write_text("fixture", encoding="utf-8")
            (root / "case_res.csv").write_text("generated", encoding="utf-8")
            clean_openmodelica_artifacts(str(root))
            self.assertTrue(all(path.is_file() for path in fixtures))
            self.assertFalse((root / "case_res.csv").exists())

    def test_dry_run_does_not_modify_files(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            artifact = Path(directory, "case_res.csv")
            artifact.write_text("generated", encoding="utf-8")
            result = clean_openmodelica_artifacts(directory, dry_run=True)
            self.assertTrue(artifact.is_file())
            self.assertEqual(result.deleted_files, [str(artifact)])


if __name__ == "__main__":
    unittest.main()
