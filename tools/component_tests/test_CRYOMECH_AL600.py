"""Component-level test for CryogenicHeatExchange.Cryomech_AL600."""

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


CAPACITY_TABLES = {
    50: (
        (24, 30, 40, 50, 60, 70, 80, 90, 100, 120, 150, 200, 250, 300),
        (0, 82, 213, 329, 430, 512, 580, 624, 662, 710, 749, 768, 773, 778),
    ),
    60: (
        (24, 30, 40, 50, 60, 70, 80, 90, 100, 120, 150, 200, 250, 300),
        (0, 85, 220, 340, 445, 530, 600, 645, 685, 735, 775, 795, 800, 805),
    ),
}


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


def _pchip_value(T: float, x: tuple[float, ...], y: tuple[float, ...]) -> float:
    slopes = _pchip_slopes(x, y)
    interval = next(i for i in range(len(x) - 1) if x[i] <= T <= x[i + 1])
    h = x[interval + 1] - x[interval]
    u = (T - x[interval]) / h
    h00 = 2 * u**3 - 3 * u**2 + 1
    h10 = u**3 - 2 * u**2 + u
    h01 = -2 * u**3 + 3 * u**2
    h11 = u**3 - u**2
    return (
        h00 * y[interval]
        + h10 * h * slopes[interval]
        + h01 * y[interval + 1]
        + h11 * h * slopes[interval + 1]
    )


def q_cryomech_al600(T: float, frequency: int = 60) -> float:
    if frequency not in CAPACITY_TABLES:
        raise ValueError("frequency must be 50 or 60 Hz")
    if T < 24:
        return 0.0

    evaluation_temperature = min(T, 300.0)
    x, y = CAPACITY_TABLES[frequency]
    return max(0.0, _pchip_value(evaluation_temperature, x, y))


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Cryomech_AL600_Test"
    T_test = 200.0
    sample_temperatures = (20.0, 24.0, 27.0, 30.0, 35.0, 40.0, 45.0, 50.0, 55.0, 60.0, 65.0, 70.0, 75.0, 80.0, 85.0, 90.0, 95.0, 100.0, 110.0, 120.0, 135.0, 150.0, 175.0, 200.0, 225.0, 250.0, 275.0, 300.0, 310.0)

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Cryomech_AL600_Test",
    )

    value_names = ["Q_60Hz_sim", "Q_50Hz_sim", "Q_off"]
    value_names += [f"Q_samples_{frequency}Hz[{i}]" for frequency in (60, 50) for i in range(1, len(sample_temperatures) + 1)]
    vals = parse_final_values(csv_path, value_names).values

    abs_tol = 1e-7
    rel_tol = 1e-8
    comparisons = (
        compare("60 Hz capacity at 200 K (W)", q_cryomech_al600(T_test, 60), vals["Q_60Hz_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("50 Hz capacity at 200 K (W)", q_cryomech_al600(T_test, 50), vals["Q_50Hz_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
        compare("Disabled capacity (W)", 0.0, vals["Q_off"], abs_tol=abs_tol, rel_tol=0.0),
    )
    comparisons += tuple(compare(
        f"{frequency} Hz capacity at {temperature:g} K (W)",
        q_cryomech_al600(temperature, frequency),
        vals[f"Q_samples_{frequency}Hz[{i}]"],
        abs_tol=abs_tol,
        rel_tol=rel_tol,
    ) for frequency in (60, 50) for i, temperature in enumerate(sample_temperatures, 1))

    report_path = os.path.join(config.MODELICA_DIR, "tests", "reports", "Cryomech_AL600_Test.html")
    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "T_test (K)": T_test,
            "50 Hz frequency (Hz)": 50.0,
            "60 Hz frequency (Hz)": 60.0,
            "T_min_supported (K)": 24.0,
            "T_max_supported (K)": 300.0,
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
