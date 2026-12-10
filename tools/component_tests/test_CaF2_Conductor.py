from __future__ import annotations

import os
import sys
import bisect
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

LENGTH = 0.10
AREA = 1e-4
K_TABLE = (
    (30.0, 338.5797), (35.0, 264.6102), (40.0, 213.6665), (45.0, 177.1447),
    (50.0, 150.0857), (55.0, 129.4333), (60.0, 113.1328), (65.0, 99.8948),
    (70.0, 88.9005), (75.0, 79.6061), (80.0, 71.6364), (85.0, 64.7239),
    (88.0, 61.0), (90.0, 58.6729), (95.0, 53.3573), (100.0, 48.6948),
    (105.0, 44.6073), (110.0, 41.0222), (115.0, 37.874), (120.0, 35.1052),
    (125.0, 32.6655), (130.0, 30.5116), (135.0, 28.606), (140.0, 26.9167),
    (145.0, 25.4162), (150.0, 24.0809), (155.0, 22.8907), (160.0, 21.8282),
    (165.0, 20.8784), (170.0, 20.0285), (175.0, 19.2675), (180.0, 18.5857),
    (185.0, 17.9748), (190.0, 17.4276), (195.0, 16.9379), (200.0, 16.5),
    (205.0, 16.1088), (210.0, 15.7576), (215.0, 15.4404), (220.0, 15.1522),
    (225.0, 14.8886), (230.0, 14.646), (235.0, 14.4212), (240.0, 14.2117),
    (245.0, 14.0149), (250.0, 13.829), (255.0, 13.6522), (260.0, 13.483),
    (265.0, 13.32), (270.0, 13.1621), (275.0, 13.0084), (280.0, 12.858),
    (285.0, 12.71), (290.0, 12.5639), (295.0, 12.4191), (300.0, 12.2751),
    (320.0, 11.7), (325.0, 11.5551), (350.0, 10.8332),
)
SCENARIOS = (
    ("reference span", "main", 300.0, 100.0),
    ("cryogenic span", "cryo", 60.0, 30.0),
    ("intermediate span", "mid", 150.0, 100.0),
    ("warm span to 350 K limit", "warm", 350.0, 300.0),
)
PROBES = (
    ("30 K table endpoint", "probe_30", 30.0),
    ("77.5 K linear interpolation", "probe_77_5", 77.5),
    ("88 K Corning anchor", "probe_88", 88.0),
    ("200 K Corning anchor", "probe_200", 200.0),
    ("320 K Corning anchor", "probe_320", 320.0),
    ("350 K operating endpoint", "probe_350", 350.0),
)
ABS_TOL = 1e-9
REL_TOL = 1e-12


def conductivity_caf2(temperature: float) -> float:
    evaluation = min(350.0, max(30.0, temperature))
    temperatures = tuple(point[0] for point in K_TABLE)
    upper = bisect.bisect_left(temperatures, evaluation)
    if upper == 0:
        return K_TABLE[0][1]
    if upper == len(K_TABLE):
        return K_TABLE[-1][1]
    lower_temperature, lower_k = K_TABLE[upper - 1]
    upper_temperature, upper_k = K_TABLE[upper]
    if upper_temperature == evaluation:
        return upper_k
    fraction = (evaluation - lower_temperature) / (upper_temperature - lower_temperature)
    return lower_k + fraction * (upper_k - lower_k)


def integrate_conductivity(start_temperature: float, end_temperature: float) -> float:
    sign = 1.0
    if end_temperature < start_temperature:
        start_temperature, end_temperature = end_temperature, start_temperature
        sign = -1.0
    knots = [start_temperature]
    knots.extend(temperature for temperature, _ in K_TABLE if start_temperature < temperature < end_temperature)
    knots.append(end_temperature)
    integral = sum(
        0.5 * (conductivity_caf2(start) + conductivity_caf2(end)) * (end - start)
        for start, end in zip(knots, knots[1:])
    )
    return sign * integral


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.CaF2_Conductor_Test"
    outputs = [
        "T_mean_main", "k_main", "G_main", "Q_main",
        "T_mean_cryo", "k_cryo", "G_cryo", "Q_cryo",
        "T_mean_mid", "k_mid", "G_mid", "Q_mid",
        "T_mean_warm", "k_warm", "G_warm", "Q_warm",
        "G_reverse", "Q_reverse",
        *(f"{instance}.G" for _, instance, _ in PROBES),
    ]
    with omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="CaF2_Conductor_Test",
    ) as execution:
        values = parse_final_values(execution.csv_path, outputs).values
        comparisons = []
        for label, instance, hot, cold in SCENARIOS:
            mean = 0.5 * (hot + cold)
            conductivity_integral = integrate_conductivity(cold, hot)
            effective_conductivity = conductivity_integral / (hot - cold)
            conductance = effective_conductivity * AREA / LENGTH
            heat_flow = conductivity_integral * AREA / LENGTH
            comparisons.extend((
                compare(f"{label}: T_mean (K)", mean, values[f"T_mean_{instance}"], abs_tol=ABS_TOL, rel_tol=REL_TOL),
                compare(f"{label}: effective k (W/m/K)", effective_conductivity, values[f"k_{instance}"], abs_tol=ABS_TOL, rel_tol=REL_TOL),
                compare(f"{label}: G (W/K)", conductance, values[f"G_{instance}"], abs_tol=ABS_TOL, rel_tol=REL_TOL),
                compare(f"{label}: Q (W)", heat_flow, values[f"Q_{instance}"], abs_tol=ABS_TOL, rel_tol=REL_TOL),
            ))
        reverse_conductance = integrate_conductivity(100.0, 300.0) / 200.0 * AREA / LENGTH
        comparisons.extend((
            compare("Reversed polarity: G (W/K)", reverse_conductance, values["G_reverse"], abs_tol=ABS_TOL, rel_tol=REL_TOL),
            compare("Reversed polarity: Q (W)", -reverse_conductance * 200.0, values["Q_reverse"], abs_tol=ABS_TOL, rel_tol=REL_TOL),
        ))
        comparisons.extend(
            compare(f"{label}: k (W/m/K)", conductivity_caf2(temperature), values[f"{instance}.G"]*LENGTH/AREA, abs_tol=ABS_TOL, rel_tol=REL_TOL)
            for label, instance, temperature in PROBES
        )
        comparisons = tuple(comparisons)
        report_path = os.path.join(config.MODELICA_DIR, "tests", "reports", "CaF2_Conductor_Test.html")
        write_html_report(
            report_path,
            model_name=test_model,
            params={
                "conductor length (m)": LENGTH,
                "cross-sectional area (m^2)": AREA,
                "maximum operating temperature (K)": 350.0,
                "reference hot temperature (K)": 300.0,
                "reference cold temperature (K)": 100.0,
                "quantity abs tolerance": ABS_TOL,
                "quantity relative tolerance": REL_TOL,
            },
            comparisons=comparisons,
            omc_output=execution.omc_output,
            execution=execution,
            test_description="Fixed-temperature boundaries check calcium fluoride conductivity and heat flow over cryogenic, intermediate, and near-350 K intervals, including a boundary at the 350 K operating limit and reversed polarity.",
            reference_description="The Python reference independently integrates its piecewise-linear copy of the supplied conductivity table across each boundary-temperature span, then computes effective k, G, and Q. Isothermal probes check table interpolation directly.",
            mathjax_blocks=[r"Q = \frac{A}{L}\int_{T_b}^{T_a} k(T)\,dT", r"k_{eff}=\frac{1}{T_a-T_b}\int_{T_b}^{T_a}k(T)\,dT"],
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
