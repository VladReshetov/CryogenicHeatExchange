"""Component-level test for CryogenicHeatExchange.Cryomech_AL230."""

from __future__ import annotations

import math
import shutil
import sys
import tempfile
from pathlib import Path

_REPO_ROOT = Path(__file__).resolve().parents[2]
_SRC_DIR = _REPO_ROOT / "src"
if _SRC_DIR.is_dir():
    sys.path.insert(0, str(_SRC_DIR))

from modelica_reviewer import config, omc
from modelica_reviewer.result_csv import parse_final_values
from component_test_utils import compare, write_html_report
from test_CRYOMECH_AL600 import _pchip_slopes, _pchip_value


TABLE_TEMPERATURES = (17, 18, 19, 20, 25, 30, 35, 40, 45, 49.5)
CAPACITY_TABLES = {
    60: (TABLE_TEMPERATURES, (0, 11, 19.5, 25, 43.4, 60, 75.4, 89.5, 102.5, 113.8)),
    50: (TABLE_TEMPERATURES, (0, 8.5, 15.5, 19.9, 36.2, 50, 61, 70.2, 77.7, 84.3)),
}
WARM_PLATEAU_RATIO = 400 / 192.5
SAMPLE_TEMPERATURES = (
    10, 16.999999, 17, 17.5, 18, 18.5, 19, 19.5, 20, 22.5, 25, 27.5,
    30, 32.5, 35, 37.5, 40, 42.5, 45, 47.25, 49.499999, 49.5, 49.500001,
    60, 80, 100, 150, 200, 250, 300, 310,
)


def q_cryomech_al230(
    T: float,
    frequency: int = 60,
    T_max_supported: float = 300.0,
    warmPlateauRatio: float = WARM_PLATEAU_RATIO,
) -> float:
    if frequency not in CAPACITY_TABLES:
        raise ValueError("frequency must be 50 or 60 Hz")
    if not math.isfinite(T) or T <= 0:
        raise ValueError("temperature must be finite and positive")
    if not math.isfinite(T_max_supported) or not 49.5 <= T_max_supported <= 300:
        raise ValueError("T_max_supported must be between 49.5 and 300 K")
    if not math.isfinite(warmPlateauRatio) or warmPlateauRatio <= 1:
        raise ValueError("warmPlateauRatio must be finite and greater than one")
    if T <= 17:
        return 0.0
    T_eval = min(T, T_max_supported)
    x, y = CAPACITY_TABLES[frequency]
    if T_eval <= x[-1]:
        return max(0.0, _pchip_value(T_eval, x, y))
    q_join = y[-1]
    delta_q = (warmPlateauRatio - 1) * q_join
    tau = delta_q / _pchip_slopes(x, y)[-1]
    return q_join - delta_q * math.expm1(-(T_eval - x[-1]) / tau)


def expected_outputs() -> dict[str, float]:
    expected = {
        "Q_sim": q_cryomech_al230(200),
        "Q_rating_60Hz_30K": 60.0,
        "Q_rating_50Hz_30K": 50.0,
    }
    for frequency in (60, 50):
        q_test = q_cryomech_al230(200, frequency)
        expected[f"Q_{frequency}Hz_sim"] = q_test
        expected[f"Q_capacity_{frequency}Hz"] = q_test
        expected[f"Q_off_{frequency}Hz"] = 0.0
        expected[f"Q_off_capacity_{frequency}Hz"] = q_test
        for i, temperature in enumerate(SAMPLE_TEMPERATURES, 1):
            capacity = q_cryomech_al230(temperature, frequency)
            expected[f"Q_samples_{frequency}Hz[{i}]"] = capacity
            expected[f"Q_sample_capacity_{frequency}Hz[{i}]"] = capacity
    for i, frequency in enumerate((60, 50), 1):
        expected[f"Q_capped[{i}]"] = q_cryomech_al230(310, frequency, 100)
        expected[f"Q_capped_capacity[{i}]"] = expected[f"Q_capped[{i}]"]
        expected[f"Q_ratio[{i}]"] = q_cryomech_al230(200, frequency, warmPlateauRatio=3)
        expected[f"Q_ratio_capacity[{i}]"] = expected[f"Q_ratio[{i}]"]
    return expected


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Cryomech_AL230_Test"
    expected = expected_outputs()
    original_directory = config.MODELICA_DIR
    with tempfile.TemporaryDirectory(prefix="al230-regression-") as temporary:
        package = Path(temporary) / "CryogenicHeatExchange"
        shutil.copytree(original_directory, package, ignore=shutil.ignore_patterns("reports"))
        try:
            config.MODELICA_DIR = str(package)
            for model in ("CryogenicHeatExchange.Cryomech_AL230", test_model):
                output = omc.check_modelica_model_by_name(model)
                print(output)
                if "completed successfully" not in output or "Error:" in output:
                    return 2
            with omc.simulate_modelica_model_by_name_csv(
                test_model, file_name_prefix="Cryomech_AL230_Test"
            ) as execution:
                vals = parse_final_values(execution.csv_path, list(expected)).values
                print(execution.omc_output)
                comparisons = tuple(
                    compare(name, reference, vals[name], abs_tol=1e-7, rel_tol=1e-8)
                    for name, reference in expected.items()
                )
                report_path = Path(original_directory, "tests", "reports", "Cryomech_AL230_Test.html")
                write_html_report(
                    str(report_path),
                    model_name=test_model,
                    params={
                        "Test temperature (K)": 200.0,
                        "60 Hz drive frequency (Hz)": 60.0,
                        "50 Hz drive frequency (Hz)": 50.0,
                        "Maximum supported temperature (K)": 300.0,
                        "Warm plateau ratio": WARM_PLATEAU_RATIO,
                        "abs_tol": 1e-7,
                        "rel_tol": 1e-8,
                    },
                    comparisons=comparisons,
                    omc_output=execution.omc_output,
                    execution=execution,
                )
        finally:
            config.MODELICA_DIR = original_directory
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
