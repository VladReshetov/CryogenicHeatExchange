"""Component-level test for CryogenicHeatExchange.Ti6Al4V_Heat_Capacitor."""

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
from modelica_reviewer.thermal_reference import charging_trajectory, read_series, sample_at


def cp_ti6al4v(T: float) -> float:
    """Ti-6Al-4V Cp(T) (J/kg/K), matching the reference correlation.

    Reference (as provided):
    - 21 <= T < 95 K
    - 95 <= T < 303 K
    - 303 <= T <= 1900 K
    - outside range: endpoint clamping
    """

    T = min(1900.0, max(21.0, T))
    if T < 95.0:
        return (-5.764250776000e-004) * T**3 + (1.090673404800e-001) * T**2 + (-2.331676256000e000) * T + (1.563498458400e001)
    if 95.0 <= T < 303.0:
        return (2.956257081600e-005) * T**3 + (-2.352377432800e-002) * T**2 + (6.754298144000e000) * T + (-1.704564323366e002)
    if 303.0 <= T <= 1900.0:
        return (1.635172470400e-007) * T**3 + (-5.352340160000e-004) * T**2 + (6.708818064000e-001) * T + (3.800904263138e002)
    raise ValueError("Nonfinite temperature")


def _integrate_cp(
    T0: float,
    T1: float,
    *,
    n: int = 200000,
) -> float:
    """Numerically integrate Cp(T) dT from T0 to T1 using trapezoidal rule."""

    if n < 10:
        raise ValueError("n must be >= 10")

    sign = 1.0
    a, b = T0, T1
    if b < a:
        sign = -1.0
        a, b = b, a

    h = (b - a) / n
    s = 0.5 * (cp_ti6al4v(a) + cp_ti6al4v(b))
    for i in range(1, n):
        s += cp_ti6al4v(a + i * h)
    return sign * s * h


def _int_cp_analytic(a: float, b: float) -> float:
    """Analytically integrate Cp(T) dT from a to b.

    Cp(T) is piecewise cubic polynomial in T with breakpoints at 21, 95, 303, 1900 K.
    This avoids numerical integration error in the verification test.
    """

    if a == b:
        return 0.0

    sign = 1.0
    lo, hi = a, b
    if hi < lo:
        sign = -1.0
        lo, hi = hi, lo

    endpoint_energy = max(0.0, min(hi, 21.0) - lo) * cp_ti6al4v(21.0)
    endpoint_energy += max(0.0, hi - max(lo, 1900.0)) * cp_ti6al4v(1900.0)

    def poly_int(t: float, c3: float, c2: float, c1: float, c0: float) -> float:
        # ∫ (c3 t^3 + c2 t^2 + c1 t + c0) dt
        return (c3 / 4.0) * t**4 + (c2 / 3.0) * t**3 + (c1 / 2.0) * t**2 + c0 * t

    # (start, end, c3, c2, c1, c0)
    pieces = (
        (21.0, 95.0, -5.764250776000e-004, 1.090673404800e-001, -2.331676256000e000, 1.563498458400e001),
        (95.0, 303.0, 2.956257081600e-005, -2.352377432800e-002, 6.754298144000e000, -1.704564323366e002),
        (303.0, 1900.0, 1.635172470400e-007, -5.352340160000e-004, 6.708818064000e-001, 3.800904263138e002),
    )

    total = endpoint_energy
    for s, e, c3, c2, c1, c0 in pieces:
        seg_lo = max(lo, s)
        seg_hi = min(hi, e)
        if seg_hi <= seg_lo:
            continue
        total += poly_int(seg_hi, c3, c2, c1, c0) - poly_int(seg_lo, c3, c2, c1, c0)

    return sign * total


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
        f"<tr><td>{k}</td><td style='text-align:right'>{v:.12g}</td></tr>" for k, v in params.items()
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
  <p>Energy balance: \\( m \\int_{{T_0}}^{{T_1}} C_p(T)\\, dT = Q_\\text{{in}} \\)</p>

  <h2>Test Scenario</h2>
  <table>
    <thead><tr><th>Parameter</th><th>Value</th></tr></thead>
    <tbody>
      {param_rows}
    </tbody>
  </table>

  <h2>Comparison (Python analytic vs OpenModelica)</h2>
  <table>
    <thead>
      <tr>
        <th>Quantity</th>
        <th>Analytic</th>
        <th>Simulation</th>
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
    test_model = "CryogenicHeatExchange.tests.Ti6Al4V_Heat_Capacitor_Test"

    # Must match defaults in Ti6Al4V_Heat_Capacitor_Test.mo
    m = 1.0
    T0 = 70.0
    Thot = 300.0
    R = 1.0

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Ti6Al4V_Heat_Capacitor_Test",
    )

    vals = parse_final_values(
        csv_path,
        [
            "T_final",
            "Cp_final",
            "delta_E_state_final",
            "Q_integrated_final",
            "energy_balance_error",
            *[f"Cp_samples[{i}]" for i in range(1, 7)],
            *[f"T_samples[{i}]" for i in range(1, 7)],
        ],
    ).values

    T_final_sim = vals["T_final"]

    # Independent reference: exact integral of the piecewise Cp(T) polynomials.
    delta_E_ref = m * _int_cp_analytic(T0, T_final_sim)
    Cp_ref = cp_ti6al4v(T_final_sim)

    abs_tol_cp = 1e-7
    rel_tol_cp = 1e-6

    # Energy values are obtained by time integration in OpenModelica; allow some numeric error.
    abs_tol_E = 0.5
    rel_tol_E = 1e-6

    times = [0.0, 100.0, 250.0, 500.0, 1000.0]
    trajectory = read_series(csv_path, ["time", "T_final"])
    expected = charging_trajectory(cp_ti6al4v, times, initial_temperature=T0, mass=m, resistance=R)
    comparisons = tuple(
        _compare(f"T({time:g}s) independent RK4 (K)", reference,
                 sample_at(trajectory, time, "T_final"), abs_tol=0.003, rel_tol=0.0)
        for time, reference in zip(times, expected)
    ) + (
        _compare(
            "Cp(T_final) (J/kg/K)",
            Cp_ref,
            vals["Cp_final"],
            abs_tol=abs_tol_cp,
            rel_tol=rel_tol_cp,
        ),
        _compare(
            "ΔE_ref = m·∫Cp dT (J)",
            delta_E_ref,
            vals["delta_E_state_final"],
            abs_tol=abs_tol_E,
            rel_tol=rel_tol_E,
        ),
        _compare(
            "Q_integrated (J)",
            delta_E_ref,
            vals["Q_integrated_final"],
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
    )

    for i, temperature in enumerate((1.0, 21.0, 95.0, 303.0, 1900.0, 2000.0), 1):
        comparisons += (
            _compare(f"Endpoint/branch Cp at {temperature} K", cp_ti6al4v(temperature),
                     vals[f"Cp_samples[{i}]"], abs_tol=1e-7, rel_tol=1e-9),
            _compare(f"External initialization at {temperature} K", temperature,
                     vals[f"T_samples[{i}]"], abs_tol=1e-9, rel_tol=0.0),
        )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Ti6Al4V_Heat_Capacitor_Test.html",
    )

    _write_html_report(
        report_path,
        model_name=test_model,
        params={
            "mass (kg)": m,
            "T0 (K)": T0,
            "T_hot (K)": Thot,
            "R (K/W)": R,
            "abs_tol_cp": abs_tol_cp,
            "rel_tol_cp": rel_tol_cp,
            "abs_tol_E": abs_tol_E,
            "rel_tol_E": rel_tol_E,
        },
        comparisons=comparisons,
        omc_output=omc_output,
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
