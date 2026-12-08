"""Component-level test for CryogenicHeatExchange.Al_Conductor_Nodal_6061_Apiezon."""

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


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Al_Conductor_Nodal_6061_Apiezon_Test"

    width = 0.01
    length = 0.10
    thickness = 0.002
    A = width * thickness
    interface_layer_thickness = 7e-6
    k_interface = 0.2
    k_al_const = 167.0
    T_hot = 300.0
    T_cold = 100.0

    R_al = length / (k_al_const * A)
    R_int = interface_layer_thickness / (k_interface * A)
    R_total = R_al + 2 * R_int
    Q_ref = (T_hot - T_cold) / R_total

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Al_Conductor_Nodal_6061_Apiezon_Test",
    )
    vals = parse_final_values(csv_path, ["Q_sim"]).values

    abs_tol = 1e-8
    rel_tol = 1e-6
    comparisons = (
        compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Al_Conductor_Nodal_6061_Apiezon_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "width (m)": width,
            "length (m)": length,
            "thickness (m)": thickness,
            "A (m^2)": A,
            "interface_layer_thickness (m)": interface_layer_thickness,
            "k_interface (W/m/K)": k_interface,
            "k_al_const (W/m/K)": k_al_const,
            "T_hot (K)": T_hot,
            "T_cold (K)": T_cold,
            "R_total (K/W)": R_total,
            "Q_ref (W)": Q_ref,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[r"Q = \frac{T_{hot}-T_{cold}}{R_{Al} + R_{int,A} + R_{int,B}}"],
        extra_html=(
            "<h2>Reference</h2>"
            "<p>The model uses constant-k conduction elements (MSL <code>ThermalConductor</code>). "
            "Therefore the steady-state heat flow is computed from the sum of series resistances.</p>"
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
