"""Component-level test for CryogenicHeatExchange.ZnSe_Heat_Capacitor."""

from __future__ import annotations

import os
import sys
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path
from typing import Dict, Tuple

_REPO_ROOT = Path(__file__).resolve().parents[2]
_SRC_DIR = _REPO_ROOT / "src"
if _SRC_DIR.is_dir():
    sys.path.insert(0, str(_SRC_DIR))

from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.cleanup import clean_openmodelica_artifacts  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402


def _clamp(x: float, lo: float, hi: float) -> float:
    return lo if x < lo else hi if x > hi else x


def cp_znse(T: float) -> float:
    """ZnSe Cp(T) in J/(kg.K), matching the Modelica implementation."""

    # Must match defaults in ZnSe_Heat_Capacitor.mo
    T_min_valid = 20.0
    T_max_valid = 1300.0
    T_transition = 300.0

    polyCoeff5 = -2.777122987929e-10
    polyCoeff4 = 1.910835105319e-7
    polyCoeff3 = -2.420950510990e-5
    polyCoeff2 = -1.093802746559e-2
    polyCoeff1 = 3.826691217385
    polyCoeff0 = -42.35792892522

    linearCoeff1 = 4.009166649910e-2
    linearCoeff0 = 328.4783757115

    Te = _clamp(T, T_min_valid, T_max_valid)
    if Te < T_transition:
        return (
            polyCoeff5 * Te**5
            + polyCoeff4 * Te**4
            + polyCoeff3 * Te**3
            + polyCoeff2 * Te**2
            + polyCoeff1 * Te
            + polyCoeff0
        )
    return linearCoeff1 * Te + linearCoeff0


def _simulate_reference(
    *,
    T0: float,
    T_hot: float,
    R: float,
    m: float,
    t_stop: float,
    dt: float,
) -> Tuple[float, float, float]:
    """Independent Python reference by integrating dT/dt = (T_hot-T)/(R*m*Cp(T))."""

    steps = max(1, int(round(t_stop / dt)))
    dt = t_stop / steps

    T = T0
    Q = 0.0
    dE = 0.0

    def dTdt(temp: float) -> float:
        return (T_hot - temp) / (R * m * cp_znse(temp))

    for _ in range(steps):
        k1 = dTdt(T)
        k2 = dTdt(T + 0.5 * dt * k1)
        k3 = dTdt(T + 0.5 * dt * k2)
        k4 = dTdt(T + dt * k3)

        T_next = T + (dt / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4)

        T_mid = 0.5 * (T + T_next)
        Q += (T_hot - T_mid) / R * dt
        dE += 0.5 * m * (cp_znse(T) + cp_znse(T_next)) * (T_next - T)

        T = T_next

    return T, Q, dE


@dataclass(frozen=True)
class Comparison:
    name: str
    analytic: float
    simulation: float
    abs_err: float
    rel_err: float
    passed: bool


def _compare(
    name: str,
    analytic: float,
    simulation: float,
    *,
    abs_tol: float,
    rel_tol: float,
) -> Comparison:
    abs_err = simulation - analytic
    denom = max(abs(analytic), abs(simulation), 1e-12)
    rel_err = abs_err / denom
    passed = config.values_match(analytic, simulation, abs_tol, rel_tol)
    return Comparison(
        name=name,
        analytic=analytic,
        simulation=simulation,
        abs_err=abs_err,
        rel_err=rel_err,
        passed=passed,
    )


def _write_html_report(
    report_path: str,
    *,
    model_name: str,
    params: Dict[str, float],
    comparisons: Tuple[Comparison, ...],
    omc_output: str,
) -> None:
    os.makedirs(os.path.dirname(report_path), exist_ok=True)

    all_passed = all(c.passed for c in comparisons)
    status = "PASS" if all_passed else "FAIL"

    rows = "\n".join(
        f"<tr><td>{c.name}</td>"
        f"<td style='text-align:right'>{c.analytic:.12g}</td>"
        f"<td style='text-align:right'>{c.simulation:.12g}</td>"
        f"<td style='text-align:right'>{c.abs_err:.12g}</td>"
        f"<td style='text-align:right'>{c.rel_err:.12g}</td>"
        f"<td style='text-align:center'>{'OK' if c.passed else 'OUT OF TOL'}</td></tr>"
        for c in comparisons
    )

    param_rows = "\n".join(
        f"<tr><td>{k}</td><td style='text-align:right'>{v:.12g}</td></tr>"
        for k, v in params.items()
    )

    omc_tail = (omc_output or "").strip()
    if len(omc_tail) > 4000:
        omc_tail = "... [TRUNCATED]\n\n" + omc_tail[-4000:]

    html = f"""<!doctype html>
<html lang='en'>
<head>
  <meta charset='utf-8' />
  <title>{model_name} report</title>
  <style>
    body {{ font-family: Segoe UI, Arial, sans-serif; margin: 24px; }}
    code, pre {{ background: #f6f8fa; padding: 2px 4px; }}
    pre {{ padding: 12px; overflow-x: auto; }}
    table {{ border-collapse: collapse; width: 100%; margin: 12px 0; }}
    th, td {{ border: 1px solid #ddd; padding: 8px; }}
    th {{ background: #f0f0f0; }}
    .status-pass {{ color: #0a6; font-weight: bold; }}
    .status-fail {{ color: #c00; font-weight: bold; }}
  </style>
  <script>
    window.MathJax = {{ tex: {{ inlineMath: [['$','$'], ['\\\\(','\\\\)']] }} }};
  </script>
  <script defer src='https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-chtml.js'></script>
</head>
<body>
  <h1>{model_name} — Test Report</h1>
  <p>Generated: {datetime.now().isoformat(timespec='seconds')}</p>
  <p>Status: <span class='{'status-pass' if all_passed else 'status-fail'}'>{status}</span></p>

  <h2>Mathematical Model</h2>
  <p>\\[ m\\, C_p(T)\\, \\dot{{T}} = \\frac{{T_{{hot}} - T}}{{R}} \\]</p>

  <h2>Test Scenario</h2>
  <table>
    <thead><tr><th>Parameter</th><th>Value</th></tr></thead>
    <tbody>
      {param_rows}
    </tbody>
  </table>

  <h2>Comparison (Python reference vs OpenModelica)</h2>
  <table>
    <thead>
      <tr>
        <th>Quantity</th>
        <th>Python</th>
        <th>OpenModelica</th>
        <th>Abs error</th>
        <th>Rel error</th>
        <th>Result</th>
      </tr>
    </thead>
    <tbody>
      {rows}
    </tbody>
  </table>

  <h2>OpenModelica Output (tail)</h2>
  <pre>{omc_tail}</pre>

</body>
</html>
"""

    with open(report_path, "w", encoding="utf-8") as f:
        f.write(html)


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.ZnSe_Heat_Capacitor_Test"

    # Must match defaults in ZnSe_Heat_Capacitor_Test.mo
    m = 1.0
    T0 = 70.0
    T_hot = 330.0
    R = 1.0
    t_stop = 1000.0

    dt = 0.1

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="ZnSe_Heat_Capacitor_Test",
    )

    vals = parse_final_values(
        csv_path,
        [
            "T_final",
            "Cp_final",
            "delta_E_state_final",
            "Q_integrated_final",
            "energy_balance_error",
            "Cp_20",
            "Cp_below_transition",
            "Cp_at_transition",
            "Cp_1300",
        ],
    ).values

    T_ref, Q_ref, dE_ref = _simulate_reference(
        T0=T0,
        T_hot=T_hot,
        R=R,
        m=m,
        t_stop=t_stop,
        dt=dt,
    )

    Cp_ref_at_simT = cp_znse(vals["T_final"])

    abs_tol_T = 0.2
    rel_tol_T = 1e-6
    abs_tol_cp = 1e-6
    rel_tol_cp = 1e-6
    abs_tol_E = 2.0
    rel_tol_E = 1e-6

    comparisons = (
        _compare("T_final (K)", T_ref, vals["T_final"], abs_tol=abs_tol_T, rel_tol=rel_tol_T),
        _compare(
            "Cp(T_final) (J/kg/K)",
            Cp_ref_at_simT,
            vals["Cp_final"],
            abs_tol=abs_tol_cp,
            rel_tol=rel_tol_cp,
        ),
        _compare(
            "Q_integrated_final (J)",
            Q_ref,
            vals["Q_integrated_final"],
            abs_tol=abs_tol_E,
            rel_tol=rel_tol_E,
        ),
        _compare(
            "delta_E_state_final (J)",
            dE_ref,
            vals["delta_E_state_final"],
            abs_tol=abs_tol_E,
            rel_tol=rel_tol_E,
        ),
        _compare(
            "energy_balance_error (J)",
            0.0,
            vals["energy_balance_error"],
            abs_tol=1e-4,
            rel_tol=0.0,
        ),
        _compare("Cp(20 K) (J/kg/K)", cp_znse(20.0), vals["Cp_20"], abs_tol=1e-8, rel_tol=1e-8),
        _compare(
            "Cp(299.999 K) (J/kg/K)",
            cp_znse(299.999),
            vals["Cp_below_transition"],
            abs_tol=1e-8,
            rel_tol=1e-8,
        ),
        _compare("Cp(300 K) (J/kg/K)", cp_znse(300.0), vals["Cp_at_transition"], abs_tol=1e-8, rel_tol=1e-8),
        _compare("Cp(1300 K) (J/kg/K)", cp_znse(1300.0), vals["Cp_1300"], abs_tol=1e-8, rel_tol=1e-8),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "ZnSe_Heat_Capacitor_Test.html",
    )

    _write_html_report(
        report_path,
        model_name=test_model,
        params={
            "mass (kg)": m,
            "T0 (K)": T0,
            "T_hot (K)": T_hot,
            "R (K/W)": R,
            "t_stop (s)": t_stop,
            "dt (s)": dt,
            "abs_tol_T": abs_tol_T,
            "abs_tol_cp": abs_tol_cp,
            "abs_tol_E": abs_tol_E,
        },
        comparisons=comparisons,
        omc_output=omc_output,
    )

    clean_openmodelica_artifacts(config.MODELICA_DIR, recursive=True, dry_run=False)

    all_passed = all(c.passed for c in comparisons)
    print(f"Report written: {report_path}")
    for c in comparisons:
        print(
            f"{c.name}: python={c.analytic:.12g} sim={c.simulation:.12g} "
            f"abs_err={c.abs_err:.3g} rel_err={c.rel_err:.3g} -> {'OK' if c.passed else 'FAIL'}"
        )
    return 0 if all_passed else 2


if __name__ == "__main__":
    raise SystemExit(main())
