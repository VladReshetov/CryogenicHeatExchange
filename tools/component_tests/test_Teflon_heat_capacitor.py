"""Component-level test for CryogenicHeatExchange.Teflon_heat_capacitor."""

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


def cp_teflon(T: float) -> float:
    """Teflon specific heat capacity (J/kg/K), archived NIST fit."""

    T_eval = 4.0 if T < 4.0 else 300.0 if T > 300.0 else T
    x = math.log10(T_eval)
    a = 31.88256
    b = -166.51949
    c = 352.01879
    d = -393.44232
    e = 259.98072
    f = -104.61429
    g = 24.99276
    h = -3.20792
    i = 0.16503
    return 10 ** (a + b * x + c * x**2 + d * x**3 + e * x**4 + f * x**5 + g * x**6 + h * x**7 + i * x**8)


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Teflon_heat_capacitor_Test"

    T0 = 70.0
    T_hot = 300.0
    R = 1.0
    m = 1.0
    t_stop = 1000.0

    def dTdt(temp: float) -> float:
        return (T_hot - temp) / (R * m * cp_teflon(temp))

    dt = 0.1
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
      dE += 0.5 * m * (cp_teflon(T) + cp_teflon(T_next)) * (T_next - T)
      T = T_next

    T_ref = T
    Cp_ref = cp_teflon(T_ref)
    Q_ref = Q
    dE_ref = dE

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Teflon_heat_capacitor_Test",
    )

    vals = parse_final_values(
        csv_path,
        ["T_final", "Cp_final", "delta_E_state_final", "Q_integrated_final", "energy_balance_error"],
    ).values

    comparisons = (
        compare("T_final (K)", T_ref, vals["T_final"], abs_tol=5e-2, rel_tol=2e-2),
        compare("Cp(T_final) (J/kg/K)", Cp_ref, vals["Cp_final"], abs_tol=5e-2, rel_tol=2e-2),
        compare("Q_integrated (J)", Q_ref, vals["Q_integrated_final"], abs_tol=5.0, rel_tol=2e-2),
        compare("delta_E_state (J)", dE_ref, vals["delta_E_state_final"], abs_tol=5.0, rel_tol=2e-2),
        compare("Energy balance error (J)", 0.0, vals["energy_balance_error"], abs_tol=1e-3, rel_tol=0.0),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Teflon_heat_capacitor_Test.html",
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
            "abs_tol_temperature": 5e-2,
            "rel_tol_temperature": 2e-2,
            "abs_tol_energy": 5.0,
            "rel_tol_energy": 2e-2,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        test_description=(
            "A 1 kg Teflon thermal mass starts at 70 K and warms through a 1 K/W thermal resistor "
            "connected to a 300 K boundary, so the test checks Cp(T), transient heating, and energy conservation."
        ),
        reference_description=(
            "The Python reference integrates m*Cp(T)*dT/dt = (T_hot - T)/R with an RK4 time-marching scheme, "
            "then compares final temperature, Cp(T_final), accumulated heat input, and the capacitor energy change."
        ),
        mathjax_blocks=[r"m C_p(T) \dot{T} = \frac{T_{hot}-T}{R}"],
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