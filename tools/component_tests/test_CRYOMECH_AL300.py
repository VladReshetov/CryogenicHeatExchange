"""Component-level test for CryogenicHeatExchange.Cryomech_AL300."""

from __future__ import annotations

import os
import sys
from pathlib import Path

_REPO_ROOT = Path(__file__).resolve().parents[2]
_SRC_DIR = _REPO_ROOT / "src"
if _SRC_DIR.is_dir():
    sys.path.insert(0, str(_SRC_DIR))

from component_test_utils import compare, write_html_report  # noqa: E402
from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.cleanup import clean_openmodelica_artifacts  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402


TEMPERATURES = (15.0, 20.0, 24.0, 30.0, 40.0, 50.0, 60.0, 70.0, 80.0, 100.0, 120.0, 150.0, 200.0, 300.0, 310.0)
TABLE = (
    (20.0, 24.0, 30.0, 40.0, 50.0, 60.0, 70.0, 80.0, 100.0, 120.0, 150.0, 200.0, 300.0),
    (0.0, 0.0, 55.0, 130.0, 195.0, 245.0, 278.0, 300.0, 342.0, 368.0, 388.0, 396.0, 400.0),
)


def _pchip_slopes(x: tuple[float, ...], y: tuple[float, ...]) -> tuple[float, ...]:
    h = tuple(x[i + 1] - x[i] for i in range(len(x) - 1))
    delta = tuple((y[i + 1] - y[i]) / h[i] for i in range(len(h)))
    slopes = [0.0] * len(x)
    for i in range(1, len(x) - 1):
        if delta[i - 1] * delta[i] <= 0:
            slopes[i] = 0.0
        else:
            w1 = 2 * h[i] + h[i - 1]
            w2 = h[i] + 2 * h[i - 1]
            slopes[i] = (w1 + w2) / (w1 / delta[i - 1] + w2 / delta[i])
    first = ((2 * h[0] + h[1]) * delta[0] - h[0] * delta[1]) / (h[0] + h[1])
    if first * delta[0] <= 0:
        first = 0.0
    elif delta[0] * delta[1] < 0 and abs(first) > 3 * abs(delta[0]):
        first = 3 * delta[0]
    slopes[0] = first
    last = ((2 * h[-1] + h[-2]) * delta[-1] - h[-1] * delta[-2]) / (h[-1] + h[-2])
    if last * delta[-1] <= 0:
        last = 0.0
    elif delta[-1] * delta[-2] < 0 and abs(last) > 3 * abs(delta[-1]):
        last = 3 * delta[-1]
    slopes[-1] = last
    return tuple(slopes)


def capacity_al300(temperature: float) -> float:
    if temperature < 20.0:
        return 0.0
    x, y = TABLE
    x_eval = min(temperature, 300.0)
    slopes = _pchip_slopes(x, y)
    interval = next(i for i in range(len(x) - 1) if x[i] <= x_eval <= x[i + 1])
    h = x[interval + 1] - x[interval]
    u = (x_eval - x[interval]) / h
    return max(
        0.0,
        (2 * u**3 - 3 * u**2 + 1) * y[interval]
        + (u**3 - 2 * u**2 + u) * h * slopes[interval]
        + (-2 * u**3 + 3 * u**2) * y[interval + 1]
        + (u**3 - u**2) * h * slopes[interval + 1],
    )


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Cryomech_AL300_Test"
    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Cryomech_AL300_Test",
    )
    names = ["Q_off", *[f"Q_samples[{i}]" for i in range(1, len(TEMPERATURES) + 1)]]
    values = parse_final_values(csv_path, names).values
    abs_tol = 1e-7
    rel_tol = 1e-8
    comparisons = [
        compare("Disabled capacity (W)", 0.0, values["Q_off"], abs_tol=abs_tol, rel_tol=0.0),
        *(
            compare(
                f"Capacity at {temperature:g} K (W)",
                capacity_al300(temperature),
                values[f"Q_samples[{index}]"],
                abs_tol=abs_tol,
                rel_tol=rel_tol,
            )
            for index, temperature in enumerate(TEMPERATURES, 1)
        ),
    ]
    report_path = os.path.join(config.MODELICA_DIR, "tests", "reports", "CRYOMECH_AL300_Test.html")
    write_html_report(
        report_path,
        model_name=test_model,
        params={"Temperatures (K)": TEMPERATURES, "Lower cutoff (K)": 20.0, "Upper limit (K)": 300.0},
        comparisons=comparisons,
        omc_output=omc_output,
        test_description="Checks the legacy Cryomech AL300 cooling-capacity curve over its supported temperature range, including cutoff, endpoint holding, and disabled operation.",
        reference_description="The independent Python reference applies shape-preserving cubic Hermite interpolation to the legacy AL300 capacity table, with zero capacity below 20 K and endpoint holding above 300 K.",
    )
    clean_openmodelica_artifacts(config.MODELICA_DIR, recursive=True, dry_run=False)
    all_passed = all(comparison.passed for comparison in comparisons)
    print(f"Report written: {report_path}")
    for comparison in comparisons:
        print(
            f"{comparison.name}: analytic={comparison.analytic:.12g} sim={comparison.simulation:.12g} "
            f"abs_err={comparison.abs_err:.3g} rel_err={comparison.rel_err:.3g} "
            f"-> {'OK' if comparison.passed else 'FAIL'}"
        )
    return 0 if all_passed else 2


if __name__ == "__main__":
    raise SystemExit(main())
