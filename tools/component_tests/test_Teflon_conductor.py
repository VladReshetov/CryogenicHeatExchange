"""Component-level test for CryogenicHeatExchange.Teflon_conductor."""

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


def k_teflon(T: float) -> float:
    """Teflon thermal conductivity (W/m/K), archived NIST fit."""

    T_eval = 4.0 if T < 4.0 else 300.0 if T > 300.0 else T
    x = math.log10(T_eval)
    a = 2.7380
    b = -30.677
    c = 89.430
    d = -136.99
    e = 124.69
    f = -69.556
    g = 23.320
    h = -4.3135
    i = 0.33829
    return 10 ** (a + b * x + c * x**2 + d * x**3 + e * x**4 + f * x**5 + g * x**6 + h * x**7 + i * x**8)


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Teflon_conductor_Test"

    length = 0.10
    A = 1e-4
    T_hot = 300.0
    T_cold = 100.0

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Teflon_conductor_Test",
    )

    vals = parse_final_values(csv_path, ["T_mean_sim", "k_sim", "G_sim", "Q_sim"]).values

    T_mean = 0.5 * (T_hot + T_cold)
    k_ref = k_teflon(T_mean)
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
        "Teflon_conductor_Test.html",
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
        test_description=(
            "A Teflon conductor is placed between fixed 300 K and 100 K thermal boundaries, "
            "so the test checks the archived NIST conductivity fit, geometry scaling, and steady heat flow."
        ),
        reference_description=(
            "The Python reference evaluates the same archived NIST log-polynomial conductivity correlation at "
            "the mean temperature, then computes G = kA/L and Q = G(T_hot - T_cold)."
        ),
        mathjax_blocks=[r"Q = \frac{k(T_{mean}) A}{L} (T_{hot}-T_{cold})"],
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