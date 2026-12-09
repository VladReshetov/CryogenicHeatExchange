from __future__ import annotations

import math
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
from modelica_reviewer.cleanup import clean_openmodelica_artifacts
from modelica_reviewer.result_csv import parse_final_values
from modelica_reviewer.thermal_reference import charging_trajectory, read_series, sample_at


CP_ANCHORS = {
    4.0: 0.9463466379040831,
    20.0: 61.08159774933824,
    50.0: 163.2824747155705,
    100.0: 203.07419484249093,
    200.0: 225.01202883760647,
    295.0: 228.1652836809429,
}


def cp_indium(temperature: float) -> float:
    evaluation_temperature = min(295.0, max(4.0, temperature))
    log_temperature = math.log10(evaluation_temperature)
    coefficients = (
        -2.4259351,
        12.613611,
        -46.472893,
        104.64717,
        -127.18630,
        88.805612,
        -35.915625,
        7.8307989,
        -0.71218931,
    )
    log_cp = coefficients[-1]
    for coefficient in reversed(coefficients[:-1]):
        log_cp = log_cp * log_temperature + coefficient
    return 10**log_cp


def integrate_cp(T0: float, T1: float, steps: int = 30000) -> float:
    direction = 1.0
    lower, upper = T0, T1
    if upper < lower:
        direction = -1.0
        lower, upper = upper, lower
    interval = (upper - lower) / steps
    total = 0.5 * (cp_indium(lower) + cp_indium(upper))
    total += sum(cp_indium(lower + index * interval) for index in range(1, steps))
    return direction * interval * total


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Indium_Heat_Capacitor_Test"
    mass = 1.0
    initial_temperature = 70.0
    reservoir_temperature = 125.0
    resistance = 1.0
    stop_time = 300.0
    sample_times = [0.0, 100.0, 200.0, stop_time]
    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Indium_Heat_Capacitor_Test",
    )
    sample_names = [f"Cp_samples_sim[{index}]" for index in range(1, len(CP_ANCHORS) + 1)]
    values = parse_final_values(
        csv_path,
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
    trajectory = read_series(csv_path, ["time", "T_final"])
    reference_temperatures = charging_trajectory(
        cp_indium,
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
            f"NIST Cp at {temperature:g} K (J/kg/K)",
            expected,
            values[f"Cp_samples_sim[{index}]"],
            abs_tol=1e-6,
            rel_tol=1e-8,
        )
        for index, (temperature, expected) in enumerate(CP_ANCHORS.items(), start=1)
    ) + (
        compare("Cp(T_final) (J/kg/K)", cp_indium(values["T_final"]), values["Cp_final"], abs_tol=1e-6, rel_tol=1e-8),
        compare("State-based energy change (J)", state_energy_reference, values["delta_E_state_final"], abs_tol=0.01, rel_tol=1e-7),
        compare("Integrated port heat (J)", state_energy_reference, values["Q_integrated_final"], abs_tol=0.01, rel_tol=1e-7),
        compare("Energy balance error (J)", 0.0, values["energy_balance_error"], abs_tol=1e-4, rel_tol=0.0),
        compare("Externally initialized temperature (K)", 90.0, values["T_external"], abs_tol=1e-9, rel_tol=0.0),
    )
    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Indium_Heat_Capacitor_Test.html",
    )
    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "mass (kg)": mass,
            "initial temperature (K)": initial_temperature,
            "reservoir temperature (K)": reservoir_temperature,
            "thermal resistance (K/W)": resistance,
            "stop time (s)": stop_time,
            "RK4 maximum step (s)": 0.02,
            "Cp integration steps": 30000,
            "temperature abs tolerance (K)": 0.01,
            "Cp abs tolerance (J/kg/K)": 1e-6,
            "energy abs tolerance (J)": 0.01,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        test_description="A 1 kg indium thermal mass is heated from 70 K through a 1 K/W resistor toward a 125 K reservoir, with specific heat probes spanning the NIST equation range and a boundary-driven initialization check.",
        reference_description="The temperature trajectory is independently integrated with RK4 from the lumped heat balance. Specific-heat anchor values check the published NIST logarithmic polynomial, and the energy change is independently integrated over temperature.",
        mathjax_blocks=[r"m C_p(T) \dot{T} = \frac{T_{hot}-T}{R}"],
    )
    clean_openmodelica_artifacts(config.MODELICA_DIR, recursive=True, dry_run=False)
    passed = all(comparison.passed for comparison in comparisons)
    print(f"Report written: {report_path}")
    for comparison in comparisons:
        print(
            f"{comparison.name}: reference={comparison.analytic:.12g} "
            f"simulation={comparison.simulation:.12g} abs_err={comparison.abs_err:.3g} "
            f"rel_err={comparison.rel_err:.3g} -> {'OK' if comparison.passed else 'FAIL'}"
        )
    return 0 if passed else 2


if __name__ == "__main__":
    raise SystemExit(main())
