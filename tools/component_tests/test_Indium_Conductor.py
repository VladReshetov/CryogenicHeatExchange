"""Component-level test for CryogenicHeatExchange.Indium_Conductor.

The reference uses the published polycrystalline-indium conductivity table with
an independent bisect-based piecewise-linear interpolation and an exact
piecewise-trapezoid integral of the same interpolant.
"""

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

from component_test_utils import compare, write_html_report  # noqa: E402
from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402

T_TABLE = (
    0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0,
    14.0, 15.0, 16.0, 18.0, 20.0, 25.0, 30.0, 35.0, 40.0, 45.0, 50.0, 60.0,
    70.0, 80.0, 90.0, 100.0, 123.2, 150.0, 173.2, 200.0, 223.2, 250.0, 273.2,
    298.2, 300.0, 323.2, 350.0, 373.2, 400.0, 429.784,
)
K_TABLE = (
    0.0, 4020.0, 6490.0, 6400.0, 4960.0, 3240.0, 2070.0, 1410.0, 1010.0, 747.0,
    588.0, 486.0, 412.0, 359.0, 318.0, 286.0, 261.0, 222.0, 194.0, 151.0,
    128.0, 115.0, 109.0, 106.0, 104.0, 102.0, 100.0, 99.2, 98.3, 97.6, 95.8,
    93.9, 92.0, 89.7, 87.8, 85.6, 83.7, 81.8, 81.6, 79.8, 77.8, 76.2, 74.5,
    72.9,
)
T_MIN_VALID = T_TABLE[0]
T_MAX_VALID = T_TABLE[-1]

LENGTH = 0.10
AREA = 1e-4

SCENARIOS = (
    ("reference span 200/100 K", "cond_main", 200.0, 100.0),
    ("mid-range span 145/5 K", "cond_mid", 145.0, 5.0),
    ("cryogenic step 20/10 K", "cond_cryo", 20.0, 10.0),
    ("peak region 3/1 K", "cond_peak", 3.0, 1.0),
    ("high-end solid 429.784/300 K", "cond_hot", 429.784, 300.0),
)
PROBES = (
    ("table node at 2 K", "k_probe_2", 2.0),
    ("interpolated 75 K", "k_probe_75", 75.0),
    ("interpolated 130 K", "k_probe_130", 130.0),
    ("interpolated 364.892 K", "k_probe_364", 364.892),
)

ABS_TOL = 1e-9
REL_TOL = 1e-12


def clamp_temperature(temperature: float) -> float:
    return min(T_MAX_VALID, max(T_MIN_VALID, temperature))


def k_indium(temperature: float) -> float:
    """Piecewise-linear interpolation of the tabulated conductivity (W/(m.K))."""

    evaluation = clamp_temperature(temperature)
    index = bisect.bisect_left(T_TABLE, evaluation)
    if index <= 0:
        return K_TABLE[0]
    if index >= len(T_TABLE):
        return K_TABLE[-1]
    if T_TABLE[index] == evaluation:
        return K_TABLE[index]
    lower, upper = index - 1, index
    fraction = (evaluation - T_TABLE[lower]) / (T_TABLE[upper] - T_TABLE[lower])
    return K_TABLE[lower] + fraction * (K_TABLE[upper] - K_TABLE[lower])


def integrate_k(lower: float, upper: float) -> float:
    """Exact integral of the piecewise-linear interpolant over a temperature span."""

    lo, hi = sorted((clamp_temperature(lower), clamp_temperature(upper)))
    total = 0.0
    for start_index in range(len(T_TABLE) - 1):
        node_lo, node_hi = T_TABLE[start_index], T_TABLE[start_index + 1]
        segment_lo = max(lo, node_lo)
        segment_hi = min(hi, node_hi)
        if segment_hi <= segment_lo:
            continue
        total += 0.5 * (k_indium(segment_lo) + k_indium(segment_hi)) * (segment_hi - segment_lo)
    return total


def mean_k_reference(temperature_hot: float, temperature_cold: float) -> tuple[float, float, float, float]:
    """Return (T_avg, k, G, Q) for the mean-temperature model definition."""

    temperature_average = 0.5 * (temperature_hot + temperature_cold)
    conductance = k_indium(temperature_average) * AREA / LENGTH
    return temperature_average, k_indium(temperature_average), conductance, conductance * (temperature_hot - temperature_cold)


def _approximation_note_html(values: dict[str, float]) -> str:
    rows = []
    for label, instance, temperature_hot, temperature_cold in SCENARIOS:
        Q_exact = AREA / LENGTH * integrate_k(temperature_cold, temperature_hot)
        Q_simulated = values[f"{instance}.Q_flow"]
        percent = 100.0 * (Q_simulated - Q_exact) / Q_exact
        rows.append(
            f"<tr><td>{label}</td>"
            f"<td style='text-align:right'>{Q_simulated:.6g}</td>"
            f"<td style='text-align:right'>{Q_exact:.6g}</td>"
            f"<td style='text-align:right'>{percent:.3g}%</td></tr>"
        )
    return (
        "<h2>Mean-Temperature Approximation Note (not a pass/fail gate)</h2>"
        "<p>The conductor is defined as a single mean-temperature element, so the gated comparisons use"
        " that definition. For a homogeneous bar the exact result integrates the same tabulated"
        " conductivity along the span. The table below reports that difference; it measures how far the"
        " implemented element departs from the exact integral where the tabulated conductivity varies"
        " steeply, and it is not an independent validation of the published data.</p>"
        "<table><thead><tr><th>Scenario</th><th>Model Q (W)</th><th>Exact integral Q (W)</th>"
        f"<th>Model minus exact</th></tr></thead><tbody>{''.join(rows)}</tbody></table>"
    )


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Indium_Conductor_Test"
    outputs: list[str] = []
    for _, instance, _, _ in SCENARIOS:
        outputs.extend((f"{instance}.T_avg", f"{instance}.G", f"{instance}.Q_flow"))
    outputs.extend(("cond_rev.G", "cond_rev.Q_flow"))
    outputs.extend(f"{instance}.G" for _, instance, _ in PROBES)
    with omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Indium_Conductor_Test",
    ) as execution:
        values = parse_final_values(execution.csv_path, outputs).values
        references = {
            instance: mean_k_reference(temperature_hot, temperature_cold)
            for _, instance, temperature_hot, temperature_cold in SCENARIOS
        }
        comparisons = []
        for label, instance, temperature_hot, temperature_cold in SCENARIOS:
            temperature_average, _, conductance_reference, Q_reference = references[instance]
            comparisons.append(
                compare(f"{label}: T_avg (K)", temperature_average, values[f"{instance}.T_avg"], abs_tol=ABS_TOL, rel_tol=REL_TOL)
            )
            comparisons.append(
                compare(f"{label}: G (W/K)", conductance_reference, values[f"{instance}.G"], abs_tol=ABS_TOL, rel_tol=REL_TOL)
            )
            comparisons.append(
                compare(f"{label}: Q (W)", Q_reference, values[f"{instance}.Q_flow"], abs_tol=ABS_TOL, rel_tol=REL_TOL)
            )
        _, _, conductance_main, Q_main = references["cond_main"]
        comparisons.append(compare("Reversed polarity: G (W/K)", conductance_main, values["cond_rev.G"], abs_tol=ABS_TOL, rel_tol=REL_TOL))
        comparisons.append(compare("Reversed polarity: Q (W)", -Q_main, values["cond_rev.Q_flow"], abs_tol=ABS_TOL, rel_tol=REL_TOL))
        comparisons.extend(
            compare(
                f"Probe {label}: G (W/K)",
                k_indium(temperature) * AREA / LENGTH,
                values[f"{instance}.G"],
                abs_tol=ABS_TOL,
                rel_tol=REL_TOL,
            )
            for label, instance, temperature in PROBES
        )
        comparisons = tuple(comparisons)
        report_path = os.path.join(
            config.MODELICA_DIR,
            "tests",
            "reports",
            "Indium_Conductor_Test.html",
        )
        write_html_report(
            report_path,
            model_name=test_model,
            params={
                "conductor length (m)": LENGTH,
                "cross-sectional area (m^2)": AREA,
                "reference hot temperature (K)": 200.0,
                "reference cold temperature (K)": 100.0,
                "table lower bound (K)": T_MIN_VALID,
                "table upper bound (K)": T_MAX_VALID,
                "quantity abs tolerance": ABS_TOL,
                "quantity relative tolerance": REL_TOL,
            },
            comparisons=comparisons,
            omc_output=execution.omc_output,
            execution=execution,
            test_description=(
                "Five conductors are held between fixed-temperature sources covering the peak region (3/1 K), a cryogenic step (20/10 K), "
                "the reference span (200/100 K), a wide mid-range span (145/5 K), and the high-end solid range (429.784/300 K); a sixth conductor "
                "joins the reference baths in reverse to check the heat-flow sign convention. Four isothermal probes hold both ports at 2 K, 75 K, "
                "130 K, and 364.892 K to check interpolation between table nodes. Each conductor's T_avg, G, and Q_flow are read from the instance."
            ),
            reference_description=(
                "The Python reference recomputes k(T) from the published Ho-Powell-Liley polycrystalline-indium table with bisect-based piecewise-linear "
                "interpolation and endpoint clamping, then evaluates the mean-temperature element definition Q = k(T_avg)*A/L*(T_hot - T_cold). "
                "Conductivity is gated through G = k*A/L because OpenModelica inlines the evaluated k_ind into G in the result CSV."
            ),
            mathjax_blocks=[
                r"Q = \frac{k(T_{\mathrm{avg}})\,A}{L}\,(T_a - T_b), \qquad T_{\mathrm{avg}} = \frac{T_a + T_b}{2}",
                r"Q_{\mathrm{exact}} = \frac{A}{L}\int_{T_b}^{T_a} k(T)\,\mathrm{d}T",
            ],
            extra_html=_approximation_note_html(values),
        )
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
