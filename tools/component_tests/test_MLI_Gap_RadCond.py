"""Component-level test for CryogenicHeatExchange.MLI_Gap_RadCond."""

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


def q_gap_radcond(
    *,
    surface_area: float,
    n_layers: int,
    t_hot: float,
    t_cold: float,
    eps_a: float = 0.012,
    eps_b: float = 4.5e-5,
    eps_c: float = 7.0e-8,
    eps_min: float = 1e-6,
    eps_max: float = 0.999999,
    dg_k: float = 1.5164793257680264e-6,
    dg_m: float = 1.3233333333333333,
    sigma: float = 5.670374419184431e-8,
) -> float:
    """Return heat flow through one MLI_Gap_RadCond link."""

    t_mean = 0.5 * (t_hot + t_cold)
    eps_raw = eps_a + eps_b * t_mean + eps_c * t_mean * t_mean
    eps = min(eps_max, max(eps_min, eps_raw))
    gr = surface_area * eps / (2.0 - eps)
    dg_base = dg_k * (max(1e-12, t_mean) ** dg_m)
    g_cond = dg_base * float(n_layers) * surface_area
    return g_cond * (t_hot - t_cold) + gr * sigma * (t_hot**4 - t_cold**4)


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.MLI_Gap_RadCond_Test"

    surface_area = 1.0
    n_layers = 10
    t_hot = 300.0
    t_cold = 77.0
    t_mean = 0.5 * (t_hot + t_cold)

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="MLI_Gap_RadCond_Test",
    )

    vals = parse_final_values(csv_path, ["T_mean_sim", "Q_sim"]).values

    q_ref = q_gap_radcond(
        surface_area=surface_area,
        n_layers=n_layers,
        t_hot=t_hot,
        t_cold=t_cold,
    )

    abs_tol = 1e-9
    rel_tol = 1e-6

    comparisons = (
        compare("T_mean (K)", t_mean, vals["T_mean_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("Q (W)", q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "MLI_Gap_RadCond_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "SurfaceArea (m^2)": surface_area,
            "n_layers": n_layers,
            "T_hot (K)": t_hot,
            "T_cold (K)": t_cold,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[
            r"Q = G_{cond}(T_m)(T_h-T_c) + G_r(T_m)\sigma(T_h^4-T_c^4)",
            r"G_{cond}=n_{layers} d_{g,k} T_m^{d_{g,m}} A,\quad G_r=\frac{A\epsilon(T_m)}{2-\epsilon(T_m)}",
        ],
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
