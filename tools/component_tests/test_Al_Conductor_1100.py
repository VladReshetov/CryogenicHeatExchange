"""Independent quadrature and geometry checks for the aluminum conductor."""

from __future__ import annotations

import math
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src"))

from modelica_reviewer import config, omc
from modelica_reviewer.result_csv import parse_final_values
from component_test_utils import compare, write_html_report


def k_al_1100(temperature: float) -> float:
    if not math.isfinite(temperature):
        raise ValueError("Temperature must be finite")
    t = min(300.0, max(4.0, temperature))
    x = math.log10(t)
    return 10**((((((((1.770187*x - 22.2781)*x + 118.4276)*x - 346.152)*x
                    + 607.0402)*x - 653.6664)*x + 422.1917)*x - 148.5733)*x + 23.39172)


def conductivity_integral(temperature_a: float, temperature_b: float) -> float:
    if not all(math.isfinite(t) for t in (temperature_a, temperature_b)):
        raise ValueError("Temperatures must be finite")
    lo, hi = sorted((temperature_a, temperature_b))
    cuts = sorted({lo, hi, *(t for t in (4.0, 300.0) if lo < t < hi)})
    integral = 0.0
    for a, b in zip(cuts, cuts[1:]):
        intervals = 200
        h = (b - a)/intervals
        integral += h/3*(k_al_1100(a) + k_al_1100(b)
                         + sum((4 if i % 2 else 2)*k_al_1100(a + i*h)
                               for i in range(1, intervals)))
    return integral if temperature_a >= temperature_b else -integral


def main() -> int:
    model = "CryogenicHeatExchange.tests.Al_Conductor_1100_Test"
    cases = [
        (300, 100, 0.1, 0.01, 0.002, True),
        (100, 300, 0.1, 0.01, 0.002, True),
        (200, 200, 0.1, 0.01, 0.002, True),
        (300, 100, 0.2, 0.01, 0.002, True),
        (300, 100, 0.1, 0.02, 0.002, True),
        (300, 100, 0.1, 0.01, 0.004, True),
        (20, 4, 0.1, 0.01, 0.002, True),
        (800, 400, 0.1, 0.01, 0.002, True),
        (8, 2, 0.1, 0.01, 0.002, True),
        (320, 280, 0.1, 0.01, 0.002, True),
        (200.0000001, 200, 0.1, 0.01, 0.002, True),
        (300, 100, 0.1, 0.01, 0.002, False),
    ]
    comparisons = []
    outputs = []
    for t, anchor in ((4, 54.105580701795), (30, 371.728203644721),
                      (100, 249.684739796315), (200, 215.521273332270),
                      (300, 211.788115436832)):
        comparisons.append(compare(f"NIST fit regression anchor at {t} K", anchor,
                                   k_al_1100(t), abs_tol=1e-8, rel_tol=1e-10))
    for index, (ta, tb, length, width, thickness, integrated) in enumerate(cases):
        if index == 0:
            execution = omc.simulate_modelica_model_by_name_csv(model, file_name_prefix="Al_Conductor_1100_Test")
        else:
            with tempfile.TemporaryDirectory(prefix="al-conductor-case-") as directory:
                wrapper = Path(directory, "AlConductorCase.mo")
                wrapper.write_text(
                    "model AlConductorCase\n"
                    f"extends {model}(T_hot={ta},T_cold={tb},length={length},width={width},"
                    f"thickness={thickness},useIntegratedConductivity={str(integrated).lower()});\n"
                    "end AlConductorCase;\n", encoding="utf-8")
                execution = omc.simulate_modelica_model_by_name_csv(
                    "AlConductorCase", extra_load_files=[str(wrapper)], file_name_prefix="al_case")
        with execution:
            values = parse_final_values(execution.csv_path, [
                "T_mean_sim", "k_sim", "k_effective_sim", "G_sim", "Q_sim", "Q_a_sim", "Q_b_sim"
            ]).values
            midpoint_k = k_al_1100((ta + tb)/2)
            delta = ta - tb
            effective = conductivity_integral(ta, tb)/delta if delta and integrated else midpoint_k
            conductance = effective*width*thickness/length
            heat = conductance*delta
            targets = {"T_mean_sim": (ta + tb)/2, "k_sim": midpoint_k,
                       "k_effective_sim": effective, "G_sim": conductance,
                       "Q_sim": heat, "Q_a_sim": heat, "Q_b_sim": -heat}
            comparisons.extend(compare(f"Case {index}: {name}", target, values[name],
                                       abs_tol=1e-8, rel_tol=2e-7)
                               for name, target in targets.items())
            outputs.append(execution.omc_output)
    exact = conductivity_integral(300, 100)*0.0002
    midpoint = k_al_1100(200)*0.04
    comparisons.append(compare("Midpoint relative error below 2% (100–300 K)", 0,
                               abs(midpoint - exact)/exact, abs_tol=0.02, rel_tol=0))
    write_html_report(str(Path(config.MODELICA_DIR, "tests", "reports", "Al_Conductor_1100_Test.html")),
                      model_name=model, params={"length (m)": 0.1, "width (m)": 0.01,
                                               "thickness (m)": 0.002, "abs_tol": 1e-8, "rel_tol": 2e-7},
                      comparisons=comparisons, omc_output="\n".join(outputs),
                      reference_description="Independent composite Simpson quadrature of the endpoint-held NIST log-polynomial conductivity fit; fixed coefficient-regression anchors verify transcription but are not independent material measurements.",
                       extra_html="<p>Integrated conduction is the default. The optional midpoint approximation has a 2% acceptance bound only for the 100–300 K reference case. The source fit is stated for 4–300 K and reports 2% curve-fit error relative to data.</p>")
    return 0 if all(item.passed for item in comparisons) else 2


if __name__ == "__main__":
    raise SystemExit(main())
