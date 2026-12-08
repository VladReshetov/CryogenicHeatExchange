"""Component-level test for CryogenicHeatExchange.Al_Conductor_Nodal_6061."""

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

from component_test_utils import KSegment, compare, solve_series_heat_flow, write_html_report  # noqa: E402
from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.cleanup import clean_openmodelica_artifacts  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402


def _clamp(x: float, lo: float, hi: float) -> float:
    return lo if x < lo else hi if x > hi else x


def k_al_6061(T: float) -> float:
    """Must match Al_Conductor_6061.mo."""

    # NIST log-polynomial fit (must match Al_Conductor_6061.mo)
    T_min_valid = 1.0
    T_max_valid = 300.0

    a = 0.07918
    b = 1.0957
    c = -0.07277
    d = 0.08084
    e = 0.02803
    f = -0.09464
    g = 0.04179
    h = -0.00571
    i = 0.0

    Te = _clamp(T, T_min_valid, T_max_valid)
    x = math.log10(Te)
    log10y = a + b * x + c * x**2 + d * x**3 + e * x**4 + f * x**5 + g * x**6 + h * x**7 + i * x**8
    return 10**log10y


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Al_Conductor_Nodal_6061_Test"

    width = 0.01
    length = 0.10
    thickness = 0.002
    n = 10
    A = width * thickness
    T_hot = 300.0
    T_cold = 100.0

    dx = length / n
    segments = [
        KSegment(L=dx / 2, A=A, k_fun=k_al_6061, name="left"),
        *[KSegment(L=dx, A=A, k_fun=k_al_6061, name=f"mid_{i}") for i in range(n - 1)],
        KSegment(L=dx / 2, A=A, k_fun=k_al_6061, name="right"),
    ]
    Q_ref = solve_series_heat_flow(segments, T_hot=T_hot, T_cold=T_cold)

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Al_Conductor_Nodal_6061_Test",
    )
    vals = parse_final_values(csv_path, ["Q_sim"]).values

    abs_tol = 1e-8
    rel_tol = 2e-3
    comparisons = (
        compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Al_Conductor_Nodal_6061_Test.html",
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
            "T_hot (K)": T_hot,
            "T_cold (K)": T_cold,
            "Q_ref (W)": Q_ref,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[r"Q = \frac{k(T_{avg})A}{L}(T_{in}-T_{out})\ \text{(per segment)}"],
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
