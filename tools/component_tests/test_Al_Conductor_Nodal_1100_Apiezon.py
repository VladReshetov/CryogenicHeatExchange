"""Component-level test for CryogenicHeatExchange.Al_Conductor_Nodal_1100_Apiezon."""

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

from component_test_utils import ConstGSegment, KSegment, compare, solve_series_heat_flow, write_html_report  # noqa: E402
from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.cleanup import clean_openmodelica_artifacts  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402
from test_Al_Conductor_1100 import conductivity_integral, k_al_1100


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Al_Conductor_Nodal_1100_Apiezon_Test"

    width = 0.01
    length = 0.10
    thickness = 0.002
    n = 10
    A = width * thickness
    contact_area = A
    interface_layer_thickness = 7e-6
    k_apiezonN = 0.2
    T_hot = 300.0
    T_cold = 100.0

    G_grease = k_apiezonN * contact_area / interface_layer_thickness
    dx = length / n

    lo, hi = 0.0, G_grease*(T_hot - T_cold)/2
    for _ in range(100):
        Q_ref = (lo + hi)/2
        residual = A/length*conductivity_integral(T_hot - Q_ref/G_grease,
                                                  T_cold + Q_ref/G_grease) - Q_ref
        if abs(residual) < 1e-10:
            break
        if residual > 0:
            lo = Q_ref
        else:
            hi = Q_ref
    else:
        raise RuntimeError("Integrated aluminum/grease reference did not converge")

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Al_Conductor_Nodal_1100_Apiezon_Test",
    )
    vals = parse_final_values(csv_path, ["Q_sim"]).values

    abs_tol = 1e-6
    rel_tol = 2e-3
    comparisons = (
        compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Al_Conductor_Nodal_1100_Apiezon_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "width (m)": width,
            "length (m)": length,
            "thickness (m)": thickness,
            "A (m^2)": A,
            "n": n,
            "contact_area (m^2)": contact_area,
            "interface_layer_thickness (m)": interface_layer_thickness,
            "k_apiezonN (W/m/K)": k_apiezonN,
            "G_grease (W/K)": G_grease,
            "T_hot (K)": T_hot,
            "T_cold (K)": T_cold,
            "Q_ref (W)": Q_ref,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[r"Q = \frac{A}{L}\int_{T_c+Q/G_g}^{T_h-Q/G_g} k(T)\,dT"],
        extra_html=(
            "<h2>Reference</h2>"
            "<p>The reference is computed by solving a 1D series network: constant-G grease layers plus "
            "Al1100 segments with temperature-dependent k(T).</p>"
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
