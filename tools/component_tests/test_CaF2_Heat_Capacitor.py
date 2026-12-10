from __future__ import annotations

import bisect
import os
import sys
from pathlib import Path

_THIS_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(_THIS_DIR))

_REPO_ROOT = Path(__file__).resolve().parents[2]
_SRC_DIR = _REPO_ROOT / "src"
if _SRC_DIR.is_dir():
    sys.path.insert(0, str(_SRC_DIR))

from component_test_utils import compare, write_html_report
from modelica_reviewer import config, omc
from modelica_reviewer.result_csv import parse_final_values
from modelica_reviewer.thermal_reference import charging_trajectory, read_series, sample_at

CP_TABLE = (
    (30.0, 16.87), (35.0, 26.75), (40.0, 39.78), (45.0, 56.14), (50.0, 75.82),
    (55.0, 98.6), (60.0, 124.06), (65.0, 151.69), (70.0, 180.93), (75.0, 211.23),
    (80.0, 242.06), (85.0, 272.99), (85.32, 274.96), (90.0, 303.64), (95.0, 333.73),
    (100.0, 363.02), (104.51, 388.62), (105.0, 391.35), (110.0, 418.61), (115.0, 444.72),
    (120.0, 469.65), (125.0, 493.39), (130.0, 515.94), (135.0, 537.32), (140.0, 557.58),
    (145.0, 576.76), (150.0, 594.89), (155.0, 612.04), (160.0, 628.25), (165.0, 643.57),
    (170.0, 658.05), (175.0, 671.75), (180.0, 684.71), (185.0, 696.97), (186.0, 699.34),
    (190.0, 708.58), (195.0, 719.58), (200.0, 730.0), (205.0, 739.89), (210.0, 749.27),
    (215.0, 758.18), (216.4, 760.59), (220.0, 766.65), (225.0, 774.7), (230.0, 782.37),
    (235.0, 789.66), (240.0, 796.62), (245.0, 803.26), (250.0, 809.59), (255.0, 815.63),
    (260.0, 821.42), (265.0, 826.94), (270.0, 832.24), (275.0, 837.31), (276.0, 838.29),
    (280.0, 842.16), (285.0, 846.83), (290.0, 851.3), (295.0, 855.59), (296.5, 856.85),
    (300.0, 859.72), (325.0, 878.16), (350.0, 893.58),
)
SAMPLE_TEMPERATURES = tuple(temperature for temperature, _ in CP_TABLE)


def cp_caf2(temperature: float) -> float:
    evaluation = min(350.0, max(30.0, temperature))
    temperatures = tuple(point[0] for point in CP_TABLE)
    upper = bisect.bisect_left(temperatures, evaluation)
    if upper == 0:
        return CP_TABLE[0][1]
    if upper == len(CP_TABLE):
        return CP_TABLE[-1][1]
    lower_temperature, lower_cp = CP_TABLE[upper - 1]
    upper_temperature, upper_cp = CP_TABLE[upper]
    if upper_temperature == evaluation:
        return upper_cp
    fraction = (evaluation - lower_temperature) / (upper_temperature - lower_temperature)
    return lower_cp + fraction * (upper_cp - lower_cp)


def integrate_cp(lower: float, upper: float) -> float:
    sign = 1.0
    if upper < lower:
        lower, upper = upper, lower
        sign = -1.0
    lower = min(350.0, max(30.0, lower))
    upper = min(350.0, max(30.0, upper))
    knots = [lower]
    knots.extend(temperature for temperature, _ in CP_TABLE if lower < temperature < upper)
    knots.append(upper)
    return sign * sum(
        0.5 * (cp_caf2(start) + cp_caf2(end)) * (end - start)
        for start, end in zip(knots, knots[1:])
    )


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.CaF2_Heat_Capacitor_Test"
    mass = 1.0
    initial_temperature = 70.0
    reservoir_temperature = 125.0
    resistance = 1.0
    stop_time = 300.0
    sample_times = [0.0, 100.0, 200.0, stop_time]
    with omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="CaF2_Heat_Capacitor_Test",
    ) as execution:
        sample_names = [f"Cp_samples_sim[{index}]" for index in range(1, len(SAMPLE_TEMPERATURES) + 1)]
        values = parse_final_values(
            execution.csv_path,
            [
                "T_final",
                "Cp_final",
                "delta_E_state_final",
                "Q_integrated_final",
                "energy_balance_error",
                "T_external",
                *sample_names,
            ],
        ).values
        trajectory = read_series(execution.csv_path, ["time", "T_final"])
        reference_temperatures = charging_trajectory(
            cp_caf2,
            sample_times,
            initial_temperature=initial_temperature,
            reservoir_temperature=reservoir_temperature,
            mass=mass,
            resistance=resistance,
            max_step=0.02,
        )
        state_energy_reference = mass * integrate_cp(initial_temperature, values["T_final"])
        comparisons = tuple(
            compare(
                f"T({time:g} s) RK4 reference (K)",
                expected,
                sample_at(trajectory, time, "T_final"),
                abs_tol=0.01,
                rel_tol=0.0,
            )
            for time, expected in zip(sample_times, reference_temperatures)
        ) + tuple(
            compare(
                f"Calibrated Cp at {temperature:g} K (J/kg/K)",
                cp_caf2(temperature),
                values[f"Cp_samples_sim[{index}]"],
                abs_tol=1e-6,
                rel_tol=1e-10,
            )
            for index, temperature in enumerate(SAMPLE_TEMPERATURES, start=1)
        ) + (
            compare("Cp(T_final) (J/kg/K)", cp_caf2(values["T_final"]), values["Cp_final"], abs_tol=1e-6, rel_tol=1e-10),
            compare("State-based energy change (J)", state_energy_reference, values["delta_E_state_final"], abs_tol=0.01, rel_tol=1e-8),
            compare("Integrated port heat (J)", state_energy_reference, values["Q_integrated_final"], abs_tol=0.01, rel_tol=1e-8),
            compare("Energy balance error (J)", 0.0, values["energy_balance_error"], abs_tol=1e-4, rel_tol=0.0),
            compare("Externally initialized temperature (K)", 90.0, values["T_external"], abs_tol=1e-9, rel_tol=0.0),
        )
        report_path = os.path.join(config.MODELICA_DIR, "tests", "reports", "CaF2_Heat_Capacitor_Test.html")
        write_html_report(
            report_path,
            model_name=test_model,
            params={
                "mass (kg)": mass,
                "initial temperature (K)": initial_temperature,
                "reservoir temperature (K)": reservoir_temperature,
                "thermal resistance (K/W)": resistance,
                "stop time (s)": stop_time,
                "maximum operating temperature (K)": 350.0,
                "RK4 maximum step (s)": 0.02,
                "temperature abs tolerance (K)": 0.01,
            },
            comparisons=comparisons,
            omc_output=execution.omc_output,
            execution=execution,
            test_description="A 1 kg calcium fluoride thermal mass heats from 70 K through a 1 K/W resistor toward a 125 K reservoir, while fixed-temperature probes check calibrated table values through 350 K and an external boundary checks initialization.",
            reference_description="A piecewise-linear interpolation of the source Cp table provides an independent Python reference. The charging trajectory is integrated with RK4, and the enthalpy change is integrated exactly over each linear table segment.",
            mathjax_blocks=[r"m C_p(T) \dot{T} = \frac{T_{hot}-T}{R}"],
        )
    passed = all(comparison.passed for comparison in comparisons)
    print(f"Report written: {report_path}")
    for comparison in comparisons:
        print(
            f"{comparison.name}: reference={comparison.analytic:.12g} simulation={comparison.simulation:.12g} "
            f"abs_err={comparison.abs_err:.3g} rel_err={comparison.rel_err:.3g} "
            f"-> {'OK' if comparison.passed else 'FAIL'}"
        )
    return 0 if passed else 2


if __name__ == "__main__":
    raise SystemExit(main())
