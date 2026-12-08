"""Component-level test for CryogenicHeatExchange.G10_Conductor_Nodal_Normal."""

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


def k_g10_normal(T: float) -> float:
    # Equation range 10–300 K
    T_eval = 10.0 if T < 10.0 else 300.0 if T > 300.0 else T
    x = math.log10(T_eval)
    a = -4.1236
    b = 13.788
    c = -26.068
    d = 26.272
    e = -14.663
    f = 4.4954
    g = -0.6905
    h = 0.0397
    i = 0.0
    return 10 ** (a + b * x + c * x**2 + d * x**3 + e * x**4 + f * x**5 + g * x**6 + h * x**7 + i * x**8)


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.G10_Conductor_Nodal_Normal_Test"

    length = 0.10
    area = 1e-4
    T_hot = 300.0
    T_cold = 100.0

    T_mean = 0.5 * (T_hot + T_cold)
    G_ref = k_g10_normal(T_mean) * area / length
    Q_ref = G_ref * (T_hot - T_cold)

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="G10_Conductor_Nodal_Normal_Test",
    )

    vals = parse_final_values(csv_path, ["Q_sim"]).values

    abs_tol = 1e-6
    rel_tol = 5e-2

    comparisons = (
        compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "G10_Conductor_Nodal_Normal_Test.html",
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
            "<p>The reference uses an equivalent single G10_Conductor_Normal evaluated at the mean temperature. "
            "The nodal chain distributes temperature, so a few percent deviation is expected.</p>"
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
