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
    (30.0, 16.8693358), (35.0, 26.7540722), (40.0, 39.7770752), (45.0, 56.1383559),
    (50.0, 75.8253179), (55.0, 98.6085455), (60.0, 124.0829592), (65.0, 151.7320865),
    (70.0, 180.9936403), (75.0, 211.3131471), (80.0, 242.1809149), (85.0, 273.1531420),
    (85.32, 275.1298544), (90.0, 303.8604769), (95.0, 334.0078666), (100.0, 363.3690715),
    (104.51, 389.0399294), (105.0, 391.7784176), (110.0, 419.1215521), (115.0, 445.3263142),
    (120.0, 470.3543417), (125.0, 494.1937078), (130.0, 516.8526727), (135.0, 538.3545139),
    (140.0, 558.7333336), (145.0, 578.0307171), (150.0, 596.2931096), (155.0, 613.5697883),
    (160.0, 629.9113167), (165.0, 645.3683887), (170.0, 659.9909783), (175.0, 673.8277329),
    (180.0, 686.9255526), (185.0, 699.3293152), (186.0, 701.7305773), (190.0, 711.0817108),
    (195.0, 722.2231590), (200.0, 732.7917882), (205.0, 742.8234594), (210.0, 752.3518222),
    (215.0, 761.4083927), (216.4, 763.8637500), (220.0, 770.0226465), (225.0, 778.2221198),
    (230.0, 786.0325158), (235.0, 793.4778121), (240.0, 800.5803669), (245.0, 807.3610240),
    (250.0, 813.8392120), (255.0, 820.0330413), (260.0, 825.9593948), (265.0, 831.6340137),
    (270.0, 837.0715787), (275.0, 842.2857855), (276.0, 843.3029640), (280.0, 847.2894155),
    (285.0, 852.0944014), (290.0, 856.7118887), (295.0, 861.1522922), (296.5, 862.4513544),
    (300.0, 865.4253488), (310.0, 873.5052679), (320.0, 881.0177459), (330.0, 888.0207999),
    (340.0, 894.5654664), (350.0, 900.6967433),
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
                f"Recalculated Cp at {temperature:g} K (J/kg/K)",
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
            test_description="A 1 kg calcium fluoride thermal mass heats from 70 K through a 1 K/W resistor toward a 125 K reservoir, while fixed-temperature probes check recalculated table values through 350 K and an external boundary checks initialization.",
            reference_description="A piecewise-linear interpolation of the recalculated Cp table provides the Python reference. The charging trajectory is integrated with RK4, and the enthalpy change is integrated exactly over each linear table segment.",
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
