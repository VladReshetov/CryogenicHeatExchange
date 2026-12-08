"""Component-level test for CryogenicHeatExchange.Zerodur_Conductor_Nodal."""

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
    test_model = "CryogenicHeatExchange.tests.Zerodur_Conductor_Nodal_Test"

    length = 0.10
    area = 1e-4
    T_hot = 300.0
    T_cold = 100.0
    # For a 1D rod with temperature-dependent conductivity k(T), the continuous steady-state
    # solution satisfies:
    #   Q = (A/L) * \int_{T_cold}^{T_hot} k(T) dT
    #
    # The nodal chain (using k at each segment's T_avg) approximates this integral.
    # Using the integral as a reference avoids the larger error from the simpler mean-temp
    # approximation Q \approx k(T_mean) A/L * dT.

    def k_zerodur(T: float) -> float:
        # Coefficients copied from CryogenicHeatExchange.Zerodur_Conductor
        k1_a5 = 1.900294e-8
        k1_a4 = -1.743635e-6
        k1_a3 = 5.881934e-5
        k1_a2 = -8.634612e-4
        k1_a1 = 1.266769e-2
        k1_a0 = -5.478644e-3

        k2_a4 = 3.003880e-9
        k2_a3 = -1.070602e-6
        k2_a2 = 1.136938e-4
        k2_a1 = 5.428523e-3
        k2_a0 = -3.246505e-3

        k3_a3 = 1.196004e-7
        k3_a2 = -8.156724e-5
        k3_a1 = 2.062530e-2
        k3_a0 = -4.255264e-1

        k4_a2 = -4.615807e-7
        k4_a1 = 1.602784e-3
        k4_a0 = 1.127134

        if T <= 30.0:
            return k1_a5 * T**5 + k1_a4 * T**4 + k1_a3 * T**3 + k1_a2 * T**2 + k1_a1 * T + k1_a0
        if T <= 135.0:
            return k2_a4 * T**4 + k2_a3 * T**3 + k2_a2 * T**2 + k2_a1 * T + k2_a0
        if T <= 250.0:
            return k3_a3 * T**3 + k3_a2 * T**2 + k3_a1 * T + k3_a0
        return k4_a2 * T**2 + k4_a1 * T + k4_a0

    def _trapz_integral_k(T_lo: float, T_hi: float, *, n: int = 50000) -> float:
        h = (T_hi - T_lo) / n
        s = 0.5 * (k_zerodur(T_lo) + k_zerodur(T_hi))
        for i in range(1, n):
            s += k_zerodur(T_lo + i * h)
        return s * h

    integral_k = _trapz_integral_k(T_cold, T_hot)
    Q_ref = (area / length) * integral_k

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Zerodur_Conductor_Nodal_Test",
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
        "Zerodur_Conductor_Nodal_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "length (m)": length,
            "area (m^2)": area,
            "T_hot (K)": T_hot,
            "T_cold (K)": T_cold,
            "integral_k (W/m/K * K)": integral_k,
            "Q_ref (W)": Q_ref,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[r"Q = \frac{A}{L}\int_{T_{cold}}^{T_{hot}} k(T)\, dT"],
        extra_html=(
            "<h2>Reference</h2>"
            "<p>The reference uses the continuous 1D conduction identity for k(T): "
            "<code>Q = (A/L) * \u222B k(T) dT</code>. "
            "The nodal chain approximates this integral by evaluating k at each segment's mean temperature.</p>"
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
