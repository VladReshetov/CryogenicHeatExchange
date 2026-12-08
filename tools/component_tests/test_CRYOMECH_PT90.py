"""Component-level test for CryogenicHeatExchange.Cryomech_PT90.

This test uses the Modelica test model ``CryogenicHeatExchange.tests.Cryomech_PT90_Test``
which cools a lumped thermal mass through a finite contact resistance.

Acceptance criterion (requested): the simulation must run long enough that the load
temperature rate satisfies ``|dT/dt| < 0.001 K/min``.
"""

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
from modelica_reviewer.thermal_reference import pt90_settled, read_series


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


def q_pt90_50hz(temperature: float) -> float:
    if temperature <= 33.0:
        return 0.0
    if temperature > 80.0:
        return 80.0 * q_pt90(temperature) / 90.0
    points = (
        (30.0, 0.0),
        (33.0, 0.0),
        (35.0, 5.0),
        (40.0, 19.0),
        (45.0, 32.5),
        (50.0, 45.0),
        (55.0, 52.5),
        (60.0, 58.0),
        (65.0, 65.0),
        (70.0, 72.0),
        (75.0, 76.0),
        (80.0, 80.0),
    )
    for (left_t, left_q), (right_t, right_q) in zip(points, points[1:]):
        if left_t <= temperature <= right_t:
            return left_q + (temperature - left_t) * (right_q - left_q) / (right_t - left_t)
    return points[-1][1]


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Cryomech_PT90_Test"

    # Must match defaults in Cryomech_PT90_Test.mo
    T_init = 293.15
    C_load = 500.0
    R_contact = 0.01
    stop_time_s = 20000.0
    dT_tol_K_per_min = 0.001

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Cryomech_PT90_Test",
    )

    vals = parse_final_values(
        csv_path,
        [
            "time",
            "T_load",
            "T_coldHead",
            "Q_cooler",
            "abs_dTdt_load_K_per_min",
            "Q_32_0001",
            "Q_50",
            "Q_60",
            "Q_70",
            "Q_80",
            "Q_100",
            "Q_150",
            "Q_200",
            "Q_250",
            "Q_293_15",
            "Q_320",
            "Q_330",
            "Q_off",
            "Q_50Hz_30",
            "Q_50Hz_33",
            "Q_50Hz_35",
            "Q_50Hz_40",
            "Q_50Hz_45",
            "Q_50Hz_50",
            "Q_50Hz_55",
            "Q_50Hz_60",
            "Q_50Hz_65",
            "Q_50Hz_70",
            "Q_50Hz_75",
            "Q_50Hz_80",
            "Q_50Hz_100",
        ],
    ).values

    # Inequality implemented as a zero-reference comparison with abs_tol as the limit.
    abs_tol = dT_tol_K_per_min
    rel_tol = 0.0
    curve_references = {
        "Q_32_0001": q_pt90(32.0001),
        "Q_50": q_pt90(50.0),
        "Q_60": q_pt90(60.0),
        "Q_70": q_pt90(70.0),
        "Q_80": q_pt90(80.0),
        "Q_100": q_pt90(100.0),
        "Q_150": q_pt90(150.0),
        "Q_200": q_pt90(200.0),
        "Q_250": q_pt90(250.0),
        "Q_293_15": q_pt90(293.15),
        "Q_320": q_pt90(320.0),
        "Q_330": q_pt90(330.0),
        "Q_off": 0.0,
        "Q_50Hz_30": q_pt90_50hz(30.0),
        "Q_50Hz_33": q_pt90_50hz(33.0),
        "Q_50Hz_35": q_pt90_50hz(35.0),
        "Q_50Hz_40": q_pt90_50hz(40.0),
        "Q_50Hz_45": q_pt90_50hz(45.0),
        "Q_50Hz_50": q_pt90_50hz(50.0),
        "Q_50Hz_55": q_pt90_50hz(55.0),
        "Q_50Hz_60": q_pt90_50hz(60.0),
        "Q_50Hz_65": q_pt90_50hz(65.0),
        "Q_50Hz_70": q_pt90_50hz(70.0),
        "Q_50Hz_75": q_pt90_50hz(75.0),
        "Q_50Hz_80": q_pt90_50hz(80.0),
        "Q_50Hz_100": q_pt90_50hz(100.0),
    }
    trajectory = read_series(csv_path, ["time", "T_load", "T_coldHead", "Q_cooler", "abs_dTdt_load_K_per_min"])
    comparisons = (
        compare("Cooldown and sustained terminal equilibrium", 1.0, float(pt90_settled(trajectory)), abs_tol=0.0, rel_tol=0.0),
        compare("Equilibrium cold head (K)", 80.0, vals["T_coldHead"], abs_tol=0.01, rel_tol=0.0),
        compare("Equilibrium load (K)", 80.9, vals["T_load"], abs_tol=0.01, rel_tol=0.0),
        compare("Equilibrium capacity (W)", 90.0, vals["Q_cooler"], abs_tol=0.02, rel_tol=0.0),
        compare("t_final (s)", stop_time_s, vals["time"], abs_tol=1e-6, rel_tol=0.0),
        compare(
            "|dT_load/dt| (K/min)",
            0.0,
            vals["abs_dTdt_load_K_per_min"],
            abs_tol=abs_tol,
            rel_tol=rel_tol,
        ),
    ) + tuple(
        compare(f"{name} (W)", reference, vals[name], abs_tol=1e-7, rel_tol=1e-9)
        for name, reference in curve_references.items()
    )

    report_path = os.path.join(config.MODELICA_DIR, "tests", "reports", "Cryomech_PT90_Test.html")
    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "T_init (K)": T_init,
            "C_load (J/K)": C_load,
            "R_contact (K/W)": R_contact,
            "stop_time (s)": stop_time_s,
            "dT_tol (K/min)": dT_tol_K_per_min,
            "t_final (s)": vals["time"],
            "T_load_final (K)": vals["T_load"],
            "T_coldHead_final (K)": vals["T_coldHead"],
            "Q_cooler_final (W)": vals["Q_cooler"],
            "|dT_load/dt|_final (K/min)": vals["abs_dTdt_load_K_per_min"],
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[
            r"Q(T)=\operatorname{PCHIP}\left(T;\{(T_i,Q_i)\}_{i=1}^{10}\right)",
            r"C_{load}\,\frac{dT_{load}}{dt} = Q_{load}",
            r"\left|\frac{dT_{load}}{dt}\right| < 10^{-3}\ \mathrm{K/min}",
        ],
        extra_html=(
            "<h2>Notes</h2>"
            "<p>This test intentionally avoids a fixed-temperature bath at the cold head. "
            "Instead it models a simple cool-down transient of a lumped thermal mass connected "
            "to the cryocooler through a finite contact resistance.</p>"
            "<p>The fixed-temperature checks cover all ten source points used by the "
            "monotone cubic Hermite interpolation table.</p>"
            "<p>The dynamic gate checks actual cooldown and sustained equilibrium over 18000–20000 seconds, not just a final derivative. "
            "In the comparison table, the analytic value is shown as 0 and the absolute tolerance "
            "represents the maximum allowed |dT/dt|.</p>"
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
