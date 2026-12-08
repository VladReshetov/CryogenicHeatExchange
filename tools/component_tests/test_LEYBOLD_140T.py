"""Component-level test for CryogenicHeatExchange.Leybold_140T."""

from __future__ import annotations

import os
import sys
from pathlib import Path

_REPO_ROOT = Path(__file__).resolve().parents[2]
_SRC_DIR = _REPO_ROOT / "src"
if _SRC_DIR.is_dir():
    sys.path.insert(0, str(_SRC_DIR))

from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.cleanup import clean_openmodelica_artifacts  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402
from component_test_utils import compare, write_html_report  # noqa: E402


CAPACITY_POINTS = (
    (15.0, 0.0),
    (20.0, 20.0),
    (25.0, 30.0),
    (30.0, 40.0),
    (35.0, 50.0),
    (40.0, 60.0),
    (45.0, 70.0),
    (50.0, 80.0),
    (55.0, 90.0),
    (60.0, 100.0),
    (65.0, 110.0),
    (70.0, 120.0),
    (75.0, 130.0),
    (80.0, 140.0),
    (85.0, 148.0),
    (90.0, 155.0),
    (95.0, 161.0),
    (100.0, 167.0),
    (300.0, 225.0),
)


def q_leybold_140t(T: float) -> float:
    if T <= CAPACITY_POINTS[0][0]:
        return 0.0
    if T >= CAPACITY_POINTS[-1][0]:
        return CAPACITY_POINTS[-1][1]
    for (T0, Q0), (T1, Q1) in zip(CAPACITY_POINTS, CAPACITY_POINTS[1:]):
        if T0 <= T <= T1:
            return Q0 + (T - T0) * (Q1 - Q0) / (T1 - T0)
    raise ValueError(f"Temperature {T} K is outside the capacity table")


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Leybold_140T_Test"
    T_test = 200.0

    for T_point, Q_point in CAPACITY_POINTS:
        if q_leybold_140t(T_point) != Q_point:
            raise AssertionError(f"Capacity anchor mismatch at {T_point} K")

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Leybold_140T_Test",
    )

    vals = parse_final_values(csv_path, ["Q_sim"]).values
    Q_ref = q_leybold_140t(T_test)

    abs_tol = 1e-8
    rel_tol = 1e-8
    comparisons = (
        compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(config.MODELICA_DIR, "tests", "reports", "Leybold_140T_Test.html")
    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "T_test (K)": T_test,
            "Q_ref (W)": Q_ref,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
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
