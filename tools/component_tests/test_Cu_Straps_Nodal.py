"""Component-level test for CryogenicHeatExchange.Cu_Straps_Nodal."""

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

from component_test_utils import KSegment, compare, solve_series_heat_flow, write_html_report  # noqa: E402
from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.cleanup import clean_openmodelica_artifacts  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402
from test_Cu_Heat_Conductor import k_cu  # noqa: E402


def _clamp(x: float, lo: float, hi: float) -> float:
    return lo if x < lo else hi if x > hi else x


def k_apiezon_linear(T: float) -> float:
    """Datasheet-based conductivity interpolation used by ApiezonN_Heat_Conductor.mo."""

    Te = _clamp(T, 4.0, 293.16)
    return 3.425606e-4 * Te + 9.362976e-2


def k_cu_rrr100(T: float) -> float:
    return k_cu(_clamp(T, 4.0, 300.0), 100)


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Cu_Straps_Nodal_Test"

    width = 0.01
    length = 0.10
    thickness = 0.002
    n = 10
    contact_area = width * thickness
    interface_layer_thickness = 7e-6
    T_hot = 300.0
    T_cold = 100.0

    # Discretization in Cu_Straps_Nodal: dx = length/(n-1) and there are (n-1) strap segments.
    dx = length / (n - 1)

    segments = [
        KSegment(L=interface_layer_thickness, A=contact_area, k_fun=k_apiezon_linear, name="grease_B"),
        *[
            KSegment(L=dx, A=contact_area, k_fun=k_cu_rrr100, name=f"strap_{i}")
            for i in range(n - 1)
        ],
        KSegment(L=interface_layer_thickness, A=contact_area, k_fun=k_apiezon_linear, name="grease_A"),
    ]
    Q_ref = solve_series_heat_flow(segments, T_hot=T_hot, T_cold=T_cold)

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Cu_Straps_Nodal_Test",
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
        "Cu_Straps_Nodal_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "width (m)": width,
            "length (m)": length,
            "thickness (m)": thickness,
            "n": n,
            "RRR": 100,
            "contact_area (m^2)": contact_area,
            "interface_layer_thickness (m)": interface_layer_thickness,
            "T_hot (K)": T_hot,
            "T_cold (K)": T_cold,
            "Q_ref (W)": Q_ref,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[r"Q = \frac{k(T_{avg})A}{L}(T_{in}-T_{out})\ \text{(per segment)}"],
        extra_html=(
            "<h2>Reference</h2>"
            "<p>The reference is computed by solving a 1D series network (Apiezon N layers + copper segments) "
            "using the same per-segment law as the Modelica components.</p>"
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
