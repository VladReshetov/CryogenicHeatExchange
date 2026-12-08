"""Component-level test for CryogenicHeatExchange.Ti6Al4V_Conductor_Nodal."""

from __future__ import annotations

import os
import sys
from pathlib import Path

_THIS_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(_THIS_DIR))

_REPO_ROOT = Path(__file__).resolve().parents[2]
_SRC_DIR = _REPO_ROOT / "src"
if _SRC_DIR.is_dir():
    sys.path.insert(0, str(_SRC_DIR))

from component_test_utils import compare, write_html_report  # noqa: E402
from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.cleanup import clean_openmodelica_artifacts  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402


def k_ti6al4v(T: float) -> float:
    """Ti-6Al-4V conductivity correlation (W/m/K).

    Matches the reference piecewise function used by CryogenicHeatExchange.Ti6Al4V_Conductor:
    - 4 <= T < 9 K: 2nd-order
    - 9 <= T < 311 K: 3rd-order
    - 311 <= T <= 811 K: 3rd-order
    - outside the interval: finite endpoint clamping, not a valid material-data extension
    """

    T = min(811.0, max(4.0, T))
    if T < 9.0:
        return (-1.785714e-004) * T**2 + (1.026071e-001) * T + (-8.721429e-002)
    if T < 311.0:
        return (3.681380e-007) * T**3 + (-2.883179e-004) * T**2 + (7.648919e-002) * T + (1.560505e-001)
    return (-2.273481e-008) * T**3 + (4.468662e-005) * T**2 + (-1.485211e-002) * T + (8.114005e000)


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Ti6Al4V_Conductor_Nodal_Test"

    # Must match defaults in Ti6Al4V_Conductor_Nodal_Test.mo
    length = 0.10
    area = 1e-4
    T_hot = 300.0
    T_cold = 100.0

    # Reference: equivalent single Ti6Al4V_Conductor evaluated at mean temperature
    T_mean = 0.5 * (T_hot + T_cold)
    G_ref = k_ti6al4v(T_mean) * area / length
    Q_ref = G_ref * (T_hot - T_cold)

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Ti6Al4V_Conductor_Nodal_Test",
    )

    vals = parse_final_values(csv_path, ["Q_sim"]).values

    abs_tol = 1e-6
    rel_tol = 5e-2  # nodal chain distributes T, so several percent deviation is expected

    comparisons = (
        compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Ti6Al4V_Conductor_Nodal_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "length (m)": length,
            "area (m^2)": area,
            "T_hot (K)": T_hot,
            "T_cold (K)": T_cold,
            "T_mean (K)": T_mean,
            "Q_ref (W)": Q_ref,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[r"Q \\approx \\frac{k(T_{mean}) A}{L}(T_{hot}-T_{cold})"],
        extra_html=(
            "<h2>Reference</h2>"
            "<p>The reference uses an equivalent single Ti6Al4V_Conductor evaluated at the mean temperature. "
            "The nodal chain distributes temperature along the strap, so a few percent deviation is expected.</p>"
        ),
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
