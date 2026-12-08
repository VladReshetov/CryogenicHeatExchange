"""Component-level test for CryogenicHeatExchange.Heat_Conductor_Nodal."""

from __future__ import annotations

import os
import sys
from pathlib import Path

_THIS_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(_THIS_DIR))  # allow importing component_test_utils

# Keep the same repo-root discovery convention as the other test_*.py scripts.
_REPO_ROOT = Path(__file__).resolve().parents[2]
_SRC_DIR = _REPO_ROOT / "src"
if _SRC_DIR.is_dir():
    sys.path.insert(0, str(_SRC_DIR))

from component_test_utils import compare, write_html_report  # noqa: E402
from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.cleanup import clean_openmodelica_artifacts  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Heat_Conductor_Nodal_Test"

    # Must match defaults in Heat_Conductor_Nodal_Test.mo
    cross_section_area = 2e-5
    length = 0.01
    k = 10.0
    T_hot = 300.0
    T_cold = 100.0

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Heat_Conductor_Nodal_Test",
    )

    vals = parse_final_values(csv_path, ["Q_sim"]).values

    Q_ref = (k * cross_section_area / length) * (T_hot - T_cold)

    abs_tol = 1e-8
    rel_tol = 1e-6
    comparisons = (
        compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Heat_Conductor_Nodal_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "cross_section_area (m^2)": cross_section_area,
            "length (m)": length,
            "k (W/m/K)": k,
            "T_hot (K)": T_hot,
            "T_cold (K)": T_cold,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[r"Q = \frac{kA}{L}(T_{hot}-T_{cold})"],
    )

    clean_openmodelica_artifacts(config.MODELICA_DIR, recursive=True, dry_run=False)

    all_passed = all(c.passed for c in comparisons)
    print(f"Report written: {report_path}")
    for c in comparisons:
        print(
            f"{c.name}: analytic={c.analytic:.12g} sim={c.simulation:.12g} "
            f"abs_err={c.abs_err:.3g} rel_err={c.rel_err:.3g} -> {'OK' if c.passed else 'FAIL'}"
        )
    return 0 if all_passed else 2


if __name__ == "__main__":
    raise SystemExit(main())
