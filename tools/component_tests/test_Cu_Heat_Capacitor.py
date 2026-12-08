"""Component-level test for CryogenicHeatExchange.Cu_Heat_Capacitor."""

from __future__ import annotations

import math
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

NIST_CP_ANCHORS = {
    4.0: 0.0994409039534,
    15.0: 2.96266423993,
    20.0: 7.50607290451,
    50.0: 96.2689161694,
    100.0: 255.328915153,
    300.0: 389.401511397,
}


def _clamp(x: float, lo: float, hi: float) -> float:
    return lo if x < lo else hi if x > hi else x


def cp_cu(T: float) -> float:
    """NIST OFHC copper Cp(T) in J/kg/K, matching the Modelica fit and clamp."""

    # Must match defaults in Cu_Heat_Capacitor.mo
    T_min_valid = 4.0
    T_max_valid = 300.0
    Te = _clamp(T, T_min_valid, T_max_valid)
    x = math.log10(Te)
    log_cp = 0.0
    for coefficient in (-0.3797, 3.54322, -12.7328, 21.9661, -18.996, 8.61013, -0.15973, -1.91844):
        log_cp = log_cp * x + coefficient
    return 10**log_cp


def _integrate_cp(
    T0: float,
    T1: float,
    *,
    n: int = 50000,
) -> float:
    """Numerically integrate Cp(T) dT from T0 to T1 using trapezoidal rule."""

    if n < 10:
        raise ValueError("n must be >= 10")

    # Handle reverse integration
    sign = 1.0
    a, b = T0, T1
    if b < a:
        sign = -1.0
        a, b = b, a

    h = (b - a) / n
    s = 0.5 * (cp_cu(a) + cp_cu(b))
    for i in range(1, n):
        s += cp_cu(a + i * h)
    return sign * s * h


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
    test_model = "CryogenicHeatExchange.tests.Cu_Heat_Capacitor_Test"

    # Must match defaults in Cu_Heat_Capacitor_Test.mo
    m = 1.0
    T0 = 70.0
    Thot = 300.0
    R = 1.0

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Cu_Heat_Capacitor_Test",
    )

    vals = parse_final_values(
        csv_path,
        [
            "T_final",
            "Cp_final",
            "delta_E_state_final",
            "Q_integrated_final",
            "energy_balance_error",
            "T_external",
            *(f"Cp_samples_sim[{i}]" for i in range(1, 7)),
        ],
    ).values

    T_final_sim = vals["T_final"]

    # Independent numeric reference: compute energy change from the Cp(T) correlation.
    delta_E_ref = m * _integrate_cp(T0, T_final_sim)
    Cp_ref = cp_cu(T_final_sim)

    abs_tol_cp = 1e-7
    rel_tol_cp = 1e-6

    abs_tol_E = 1e-1
    rel_tol_E = 1e-6

    times = [0.0, 100.0, 250.0, 500.0, 1000.0]
    trajectory = read_series(csv_path, ["time", "T_final"])
    expected = charging_trajectory(cp_cu, times, initial_temperature=T0, mass=m, resistance=R)
    comparisons = tuple(
        _compare(f"T({time:g}s) independent RK4 (K)", reference,
                 sample_at(trajectory, time, "T_final"), abs_tol=0.002, rel_tol=0.0)
        for time, reference in zip(times, expected)
    ) + tuple(
        _compare(
            f"NIST Cp at {temperature:g} K (J/kg/K)",
            expected,
            vals[f"Cp_samples_sim[{index}]"],
            abs_tol=1e-7,
            rel_tol=1e-9,
        )
        for index, (temperature, expected) in enumerate(NIST_CP_ANCHORS.items(), start=1)
    ) + (
        _compare("Selectable external initialization (K)", 100.0, vals["T_external"], abs_tol=1e-9, rel_tol=0.0),
        _compare(
            "Cp(T_final) NIST fit (J/kg/K)",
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

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Cu_Heat_Capacitor_Test.html",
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
