"""Component-level test for CryogenicHeatExchange.G10_Conductor_Warp."""

from __future__ import annotations

import math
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


def k_g10_warp(T: float) -> float:
    """G-10CR thermal conductivity (warp direction), NIST fit (W/m/K)."""

    # Equation range 12–300 K
    T_eval = 12.0 if T < 12.0 else 300.0 if T > 300.0 else T
    x = math.log10(T_eval)
    a = -2.64827
    b = 8.80228
    c = -24.8998
    d = 41.1625
    e = -39.8754
    f = 23.1778
    g = -7.95635
    h = 1.48806
    i = -0.11701
    return 10 ** (a + b * x + c * x**2 + d * x**3 + e * x**4 + f * x**5 + g * x**6 + h * x**7 + i * x**8)


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.G10_Conductor_Warp_Test"

    # Must match defaults in the Modelica test model
    length = 0.10
    A = 1e-4
    T_hot = 300.0
    T_cold = 100.0

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="G10_Conductor_Warp_Test",
    )

    vals = parse_final_values(csv_path, ["T_mean_sim", "k_sim", "G_sim", "Q_sim"]).values

    T_mean = 0.5 * (T_hot + T_cold)
    k_ref = k_g10_warp(T_mean)
    G_ref = k_ref * A / length
    Q_ref = G_ref * (T_hot - T_cold)

    abs_tol = 1e-9
    rel_tol = 1e-6

    comparisons = (
        compare("T_mean (K)", T_mean, vals["T_mean_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("k (W/m/K)", k_ref, vals["k_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("G (W/K)", G_ref, vals["G_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "G10_Conductor_Warp_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "length (m)": length,
            "A (m^2)": A,
            "T_hot (K)": T_hot,
            "T_cold (K)": T_cold,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[r"Q = \\frac{k(T_{mean}) A}{L} (T_{hot}-T_{cold})"],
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
