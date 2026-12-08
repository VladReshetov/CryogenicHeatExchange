"""Component-level test for CryogenicHeatExchange.G10_Heat_Capacitor."""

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


def cp_g10(T: float) -> float:
    """G-10CR Cp(T) in J/(kg.K), NIST fit."""

    # Equation range 4–300 K
    T_eval = 4.0 if T < 4.0 else 300.0 if T > 300.0 else T
    x = math.log10(T_eval)
    a = -2.4083
    b = 7.6006
    c = -8.2982
    d = 7.3301
    e = -4.2386
    f = 1.4294
    g = -0.24396
    h = 0.015236
    i = 0.0
    return 10 ** (a + b * x + c * x**2 + d * x**3 + e * x**4 + f * x**5 + g * x**6 + h * x**7 + i * x**8)


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.G10_Heat_Capacitor_Test"

    # Mirror Modelica test setup
    T0 = 70.0
    T_hot = 300.0
    R = 1.0
    m = 1.0
    t_stop = 1000.0

    def dTdt(temp: float) -> float:
        return (T_hot - temp) / (R * m * cp_g10(temp))

    # Simple RK4 integration reference
    dt = 0.2
    steps = max(1, int(round(t_stop / dt)))
    dt = t_stop / steps

    T = T0
    Q = 0.0
    dE = 0.0
    for _ in range(steps):
        k1 = dTdt(T)
        k2 = dTdt(T + 0.5 * dt * k1)
        k3 = dTdt(T + 0.5 * dt * k2)
        k4 = dTdt(T + dt * k3)
        T_next = T + (dt / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4)
        T_mid = 0.5 * (T + T_next)
        Q += (T_hot - T_mid) / R * dt
        dE += 0.5 * m * (cp_g10(T) + cp_g10(T_next)) * (T_next - T)
        T = T_next

    T_ref = T
    Q_ref = Q
    dE_ref = dE

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="G10_Heat_Capacitor_Test",
    )

    vals = parse_final_values(
        csv_path,
        ["T_final", "Cp_final", "delta_E_state_final", "Q_integrated_final", "energy_balance_error"],
    ).values

    abs_tol = 5e-2
    rel_tol = 2e-2

    comparisons = (
        compare("T_final (K)", T_ref, vals["T_final"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("Q_integrated (J)", Q_ref, vals["Q_integrated_final"], abs_tol=5.0, rel_tol=2e-2),
        compare("delta_E_state (J)", dE_ref, vals["delta_E_state_final"], abs_tol=5.0, rel_tol=2e-2),
        compare("Energy balance error (J)", 0.0, vals["energy_balance_error"], abs_tol=1e-3, rel_tol=0.0),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "G10_Heat_Capacitor_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "T0 (K)": T0,
            "T_hot (K)": T_hot,
            "R (K/W)": R,
            "m (kg)": m,
            "t_stop (s)": t_stop,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[r"m C_p(T) \\dot{T} = \\frac{T_{hot}-T}{R}"],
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
