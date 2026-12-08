"""Normalize archived HTML test reports to the canonical house style.

The repo keeps generated reports under:
  CryogenicHeatExchange/tests/reports/*.html

This script enforces:

- consistent Test Description / Reference content from shared metadata
- consistent section names (e.g. Test Parameters instead of Test Scenario)
- consistent section order
- removal of legacy sections such as Model Under Test
- normalized comparison headers
"""

from __future__ import annotations

import sys
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[1]
SRC_DIR = REPO_ROOT / "src"
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from modelica_reviewer.report_normalizer import normalize_reports_dir  # noqa: E402


def main() -> int:
    reports_dir = REPO_ROOT / "CryogenicHeatExchange" / "tests" / "reports"
    if not reports_dir.is_dir():
        raise SystemExit(f"Reports directory not found: {reports_dir}")
    updated_count = normalize_reports_dir(reports_dir)

    total = len(list(reports_dir.glob("*.html")))
    print(f"Updated {updated_count}/{total} reports in: {reports_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())