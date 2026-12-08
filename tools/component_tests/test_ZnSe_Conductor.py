"""Component-level test for CryogenicHeatExchange.ZnSe_Conductor."""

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


def k_znse(t: float) -> float:
    t = min(max(t, 365.0), 1090.0)
    return (
        1.004438586192e-10 * t**4
        - 3.062384857854e-07 * t**3
        + 3.717494403331e-04 * t**2
        - 2.146140114429e-01 * t
        + 5.522227954850e01
    )


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.ZnSe_Conductor_Test"
    length = 0.10
    area = 1e-4
    hot = 600.0
    cold = 500.0

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="ZnSe_Conductor_Test",
    )
    vals = parse_final_values(csv_path, [
        "T_mean_sim", "k_sim", "G_sim", "Q_sim", "k_below_sim", "k_above_sim",
        "G_below_sim", "G_above_sim",
    ]).values

    mean_temperature = 0.5 * (hot + cold)
    k_ref = k_znse(mean_temperature)
    conductance_ref = k_ref * area / length
    heat_flow_ref = conductance_ref * (hot - cold)
    abs_tol = 1e-9
    rel_tol = 1e-6
    comparisons = (
        compare("T_mean (K)", mean_temperature, vals["T_mean_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("k (W/m/K)", k_ref, vals["k_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("G (W/K)", conductance_ref, vals["G_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("Q (W)", heat_flow_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("Below-range endpoint conductivity (W/m/K)", k_znse(365.0), vals["k_below_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("Above-range endpoint conductivity (W/m/K)", k_znse(1090.0), vals["k_above_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("Below-range finite conductance (W/K)", k_znse(365.0) * area / length, vals["G_below_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("Above-range finite conductance (W/K)", k_znse(1090.0) * area / length, vals["G_above_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "ZnSe_Conductor_Test.html",
    )
    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "length (m)": length,
            "A (m^2)": area,
            "T_hot (K)": hot,
            "T_cold (K)": cold,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        test_description=(
            "A ZnSe conductor between fixed 600 K and 500 K boundaries checks the Koenig conductivity fit, "
            "geometry scaling, and steady heat flow."
        ),
        reference_description=(
            "The Python reference evaluates the supplied quartic conductivity correlation at the mean temperature, "
            "then computes G = kA/L and Q = G(T_hot - T_cold)."
        ),
        mathjax_blocks=[r"Q = \frac{k(T_{mean}) A}{L} (T_{hot}-T_{cold})"],
    )
    clean_openmodelica_artifacts(config.MODELICA_DIR, recursive=True, dry_run=False)

    all_passed = all(comparison.passed for comparison in comparisons)
    print(f"Report written: {report_path}")
    for comparison in comparisons:
        print(
            f"{comparison.name}: analytic={comparison.analytic:.12g} sim={comparison.simulation:.12g} "
            f"abs_err={comparison.abs_err:.3g} rel_err={comparison.rel_err:.3g} "
            f"-> {'OK' if comparison.passed else 'FAIL'}"
        )
    return 0 if all_passed else 2


if __name__ == "__main__":
    raise SystemExit(main())
