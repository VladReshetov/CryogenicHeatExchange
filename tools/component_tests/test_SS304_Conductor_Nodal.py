"""Component-level test for CryogenicHeatExchange.SS304_Conductor_Nodal."""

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


def main() -> int:
    # Main nodal model under test
    test_model = "CryogenicHeatExchange.tests.SS304_Conductor_Nodal_Test"

    # Must match defaults in SS304_Conductor_Nodal_Test.mo
    length = 0.10
    area = 1e-4
    T_hot = 300.0
    T_cold = 100.0

    # Reference: equivalent lumped SS304_Conductor evaluated at mean temperature
    T_mean = 0.5 * (T_hot + T_cold)

    def k_ss304(T: float) -> float:
        x = math.log10(T)
        log10_k = -0.0199
        for coefficient in (0.1650, -0.4658, 0.4256, 0.2334, -0.6260, 0.2543, 1.3982, -1.4087):
            log10_k = log10_k * x + coefficient
        return 10**log10_k

    G_ref = k_ss304(T_mean) * area / length
    Q_ref = G_ref * (T_hot - T_cold)

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="SS304_Conductor_Nodal_Test",
    )

    vals = parse_final_values(csv_path, ["Q_sim"]).values

    abs_tol = 1e-6
    rel_tol = 2e-2  # nodal chain uses temperature-dependent k(T_avg) per segment

    comparisons = (
        compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "SS304_Conductor_Nodal_Test.html",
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
        mathjax_blocks=[r"Q \approx \frac{k(T_{mean}) A}{L}(T_{hot}-T_{cold})"],
        extra_html=(
            "<h2>Reference</h2>"
            "<p>The reference uses an equivalent single SS304_Conductor evaluated at the mean temperature. "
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
