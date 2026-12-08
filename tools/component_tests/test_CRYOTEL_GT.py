"""Component-level test for CryogenicHeatExchange.Cryotel_GT."""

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


def q_cryotel_gt(T: float) -> float:
    # Must match Cryotel_GT.mo defaults.
    T_shutdown = 320.0
    T_minCurve = 37.5
    Q_coolingHighT = 20.0

    a6 = -3.45405316397915e-12
    a5 = 3.25659006659186e-9
    a4 = -1.22193653902546e-6
    a3 = 2.30264128692295e-4
    a2 = -2.35072748195463e-2
    a1 = 1.57694293491676
    a0 = -36.1308456851331

    # Horner
    q_poly = ((((((a6 * T + a5) * T + a4) * T + a3) * T + a2) * T + a1) * T + a0)
    if T > T_shutdown:
        return Q_coolingHighT
    if T >= T_minCurve:
        return max(0.0, min(Q_coolingHighT, q_poly))
    return 0.0


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Cryotel_GT_Test"
    T_test = 150.0

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Cryotel_GT_Test",
    )

    vals = parse_final_values(csv_path, ["Q_sim"]).values
    Q_ref = q_cryotel_gt(T_test)

    abs_tol = 1e-8
    rel_tol = 1e-8
    comparisons = (
        compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(config.MODELICA_DIR, "tests", "reports", "Cryotel_GT_Test.html")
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
