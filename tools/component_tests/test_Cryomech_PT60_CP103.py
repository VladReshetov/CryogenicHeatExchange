"""Component-level verification for CryogenicHeatExchange.Cryomech_PT60_CP103."""

from __future__ import annotations

import os
import sys
from pathlib import Path

_REPO_ROOT = Path(__file__).resolve().parents[2]
_SRC_DIR = _REPO_ROOT / "src"
if _SRC_DIR.is_dir():
    sys.path.insert(0, str(_SRC_DIR))

from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.cleanup import clean_openmodelica_artifacts  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402
from component_test_utils import compare, write_html_report  # noqa: E402


def q_pt90(temperature: float) -> float:
    x = (32.0001, 50.0, 60.0, 70.0, 80.0, 150.0, 200.0, 250.0, 293.15, 320.0)
    y = (0.0, 48.0, 65.0, 77.0, 90.0, 104.0, 106.0, 107.0, 109.0, 110.0)
    if temperature <= x[0]:
        return y[0]
    if temperature >= x[-1]:
        return y[-1]
    h = tuple(x[i + 1] - x[i] for i in range(len(x) - 1))
    delta = tuple((y[i + 1] - y[i]) / h[i] for i in range(len(h)))
    slopes = [0.0] * len(x)
    slopes[0] = ((2.0 * h[0] + h[1]) * delta[0] - h[0] * delta[1]) / (h[0] + h[1])
    slopes[-1] = ((2.0 * h[-1] + h[-2]) * delta[-1] - h[-1] * delta[-2]) / (h[-1] + h[-2])
    for i in range(1, len(x) - 1):
        if delta[i - 1] * delta[i] > 0.0:
            w1 = 2.0 * h[i] + h[i - 1]
            w2 = h[i] + 2.0 * h[i - 1]
            slopes[i] = (w1 + w2) / (w1 / delta[i - 1] + w2 / delta[i])
    interval = next(i for i in range(len(h)) if temperature <= x[i + 1])
    s = (temperature - x[interval]) / h[interval]
    return (
        (2.0 * s**3 - 3.0 * s**2 + 1.0) * y[interval]
        + (s**3 - 2.0 * s**2 + s) * h[interval] * slopes[interval]
        + (-2.0 * s**3 + 3.0 * s**2) * y[interval + 1]
        + (s**3 - s**2) * h[interval] * slopes[interval + 1]
    )


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Cryomech_PT60_CP103_Test"
    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Cryomech_PT60_CP103_Test",
    )
    names = [
        "Q60_40",
        "Q60_50",
        "Q60_75",
        "Q60_80",
        "Q60_100",
        "Q50_40",
        "Q50_50",
        "Q50_75",
        "Q50_80",
        "Q50_100",
        "Q_off",
    ]
    values = parse_final_values(csv_path, names).values
    q_pt90_80 = q_pt90(80.0)
    references = {
        "Q60_40": 14.0,
        "Q60_50": 34.0,
        "Q60_75": 56.57,
        "Q60_80": 60.0,
        "Q60_100": 60.0 * q_pt90(100.0) / q_pt90_80,
        "Q50_40": 10.0,
        "Q50_50": 24.0,
        "Q50_75": 46.02,
        "Q50_80": 50.0,
        "Q50_100": 50.0 * q_pt90(100.0) / q_pt90_80,
        "Q_off": 0.0,
    }
    comparisons = tuple(
        compare(f"{name} (W)", references[name], values[name], abs_tol=1e-7, rel_tol=1e-8)
        for name in names
    )
    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Cryomech_PT60_CP103_Test.html",
    )
    write_html_report(
        report_path,
        model_name=test_model,
        params={"manufacturer_curve_max_temperature (K)": 80.0},
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[
            r"Q_{PT60}(T>80\,K)=Q_{PT60}(80\,K)\frac{Q_{PT90}(T)}{Q_{PT90}(80\,K)}",
        ],
    )
    clean_openmodelica_artifacts(config.MODELICA_DIR, recursive=True, dry_run=False)
    for comparison in comparisons:
        print(
            f"{comparison.name}: analytic={comparison.analytic:.12g} "
            f"sim={comparison.simulation:.12g} abs_err={comparison.abs_err:.3g} "
            f"rel_err={comparison.rel_err:.3g} -> {'OK' if comparison.passed else 'FAIL'}"
        )
    print(f"Report written: {report_path}")
    return 0 if all(comparison.passed for comparison in comparisons) else 2


if __name__ == "__main__":
    raise SystemExit(main())
