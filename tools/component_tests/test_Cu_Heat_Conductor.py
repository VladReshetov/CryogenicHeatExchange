"""Component-level test for CryogenicHeatExchange.Cu_Heat_Conductor (RRR150)."""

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


def _clamp(x: float, lo: float, hi: float) -> float:
    return lo if x < lo else hi if x > hi else x


RRR_COEFFICIENTS = {
    50: (
        1.8743, -0.41538, -0.6018, 0.13294, 0.26426, -0.0219,
        -0.051276, 0.0014871, 0.003723,
    ),
    100: (
        2.2154, -0.47461, -0.88068, 0.13871, 0.29505, -0.02043,
        -0.04831, 0.001281, 0.003207,
    ),
    150: (
        2.3797, -0.4918, -0.98615, 0.13942, 0.30475, -0.019713,
        -0.046897, 0.0011969, 0.0029988,
    ),
    300: (
        1.357, 0.3981, 2.669, -0.1346, -0.6683, 0.01342,
        0.05773, 0.0002147, 0.0,
    ),
    500: (
        2.8075, -0.54074, -1.2777, 0.15362, 0.36444, -0.02105,
        -0.051727, 0.0012226, 0.0030964,
    ),
}


def k_cu(T: float, RRR: int) -> float:
    """NIST OFHC copper correlation from the archived 02/03/2010 material-properties page (W/m/K)."""

    sqrtT = math.sqrt(T)
    T32 = T * sqrtT
    T2 = T * T
    a, b, c, d, e, f, g, h, i = RRR_COEFFICIENTS[RRR]
    num = a + c * sqrtT + e * T + g * T32 + i * T2
    den = 1 + b * sqrtT + d * T + f * T32 + h * T2
    return 10 ** (num / den)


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
  <p>\\[ Q = \\frac{{k(T_{{mean}}) A}}{{L}} (T_{{hot}} - T_{{cold}}) \\]</p>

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
    test_model = "CryogenicHeatExchange.tests.Cu_Heat_Conductor_Test"

    # Must match defaults in Cu_Heat_Conductor_Test.mo
    length = 0.10
    A = 1e-4
    T_hot = 300.0
    T_cold = 100.0

    T_min_valid = 4.0
    T_max_valid = 300.0

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Cu_Heat_Conductor_Test",
    )

    vals = parse_final_values(
        csv_path,
        [
            "T_mean_sim", "k_sim", "G_sim", "Q_sim", "RRR_default_sim",
            "cond50.thermalConductance", "cond100.thermalConductance",
            "cond300.thermalConductance", "cond500.thermalConductance",
        ],
    ).values

    T_mean = 0.5 * (T_hot + T_cold)
    T_eval = _clamp(T_mean, T_min_valid, T_max_valid)
    k_ref = k_cu(T_eval, 150)
    G_ref = k_ref * A / length
    Q_ref = G_ref * (T_hot - T_cold)

    abs_tol = 1e-9
    rel_tol = 1e-6

    comparisons = (
        _compare("T_mean (K)", T_mean, vals["T_mean_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        _compare("k (W/m/K)", k_ref, vals["k_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        _compare("G (W/K)", G_ref, vals["G_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        _compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        _compare("Default RRR", 150, vals["RRR_default_sim"], abs_tol=0, rel_tol=0),
        *(
            _compare(
                f"NIST G(T_mean), RRR={rrr}",
                k_cu(T_eval, rrr) * A / length,
                vals["G_sim"] if rrr == 150 else vals[f"cond{rrr}.thermalConductance"],
                abs_tol=abs_tol,
                rel_tol=rel_tol,
            )
            for rrr in RRR_COEFFICIENTS
        ),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Cu_Heat_Conductor_Test.html",
    )

    _write_html_report(
        report_path,
        model_name=test_model,
        params={
            "length (m)": length,
            "A (m^2)": A,
            "T_hot (K)": T_hot,
            "T_cold (K)": T_cold,
            "RRR default": 150,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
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
