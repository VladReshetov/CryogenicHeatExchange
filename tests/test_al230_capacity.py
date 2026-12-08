from __future__ import annotations

import math
import re
import sys
from contextlib import nullcontext
from pathlib import Path
from types import SimpleNamespace

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.path.insert(0, str(ROOT / "tools" / "component_tests"))

import test_CRYOMECH_AL230 as regression
from test_CRYOMECH_AL230 import (
    CAPACITY_TABLES,
    WARM_PLATEAU_RATIO,
    _pchip_slopes,
    q_cryomech_al230,
)


@pytest.mark.parametrize("frequency", [60, 50])
def test_manufacturer_knots(frequency):
    x, y = CAPACITY_TABLES[frequency]
    for temperature, capacity in zip(x, y):
        assert q_cryomech_al230(temperature, frequency) == pytest.approx(capacity, abs=1e-12)
    assert q_cryomech_al230(10, frequency) == 0
    assert q_cryomech_al230(17, frequency) == 0


def test_manufacturer_marked_30k_ratings_are_explicit():
    expected = regression.expected_outputs()
    assert expected["Q_rating_60Hz_30K"] == 60.0
    assert expected["Q_rating_50Hz_30K"] == 50.0


@pytest.mark.parametrize("frequency", [60, 50])
@pytest.mark.parametrize("ratio", [1.01, WARM_PLATEAU_RATIO, 3])
def test_monotonicity_and_saturation(frequency, ratio):
    x, y = CAPACITY_TABLES[frequency]
    values = [q_cryomech_al230(10 + i / 10, frequency, warmPlateauRatio=ratio) for i in range(3001)]
    assert all(math.isfinite(value) and 0 <= value <= ratio * y[-1] for value in values)
    assert all(a <= b + 1e-12 for a, b in zip(values, values[1:]))
    assert q_cryomech_al230(310, frequency, warmPlateauRatio=ratio) == values[-1]
    assert q_cryomech_al230(1e6, frequency, warmPlateauRatio=ratio) == values[-1]


@pytest.mark.parametrize("frequency,slope", [(60, 2.469005847953216), (50, 1.4508771929824544)])
def test_join_derivative(frequency, slope):
    x, y = CAPACITY_TABLES[frequency]
    assert _pchip_slopes(x, y)[-1] == pytest.approx(slope, abs=1e-12)
    for ratio in (1.5, WARM_PLATEAU_RATIO, 3):
        delta_q = (ratio - 1) * y[-1]
        tau = delta_q / slope
        assert delta_q / tau == pytest.approx(slope, abs=1e-12)
        epsilon = 1e-4
        center = q_cryomech_al230(49.5, frequency, warmPlateauRatio=ratio)
        left = q_cryomech_al230(49.5 - epsilon, frequency, warmPlateauRatio=ratio)
        right = q_cryomech_al230(49.5 + epsilon, frequency, warmPlateauRatio=ratio)
        assert (center - left) / epsilon == pytest.approx(slope, rel=5e-6)
        assert (right - center) / epsilon == pytest.approx(slope, rel=5e-6)


@pytest.mark.parametrize("frequency,q300", [(60, 235.674976), (50, 173.503950)])
def test_warm_extension_and_reduced_cap(frequency, q300):
    assert q_cryomech_al230(300, frequency) == pytest.approx(q300, abs=5e-7)
    for cap in (49.5, 100, 200, 300):
        assert q_cryomech_al230(310, frequency, cap) == q_cryomech_al230(cap, frequency)
    assert q_cryomech_al230(200, frequency, warmPlateauRatio=3) > q_cryomech_al230(200, frequency)


@pytest.mark.parametrize("temperature", [0, -1, math.nan, math.inf, -math.inf])
def test_invalid_temperature(temperature):
    with pytest.raises(ValueError):
        q_cryomech_al230(temperature)


@pytest.mark.parametrize("frequency", [0, 55, 59, 61, math.nan, math.inf])
def test_invalid_frequency(frequency):
    with pytest.raises(ValueError):
        q_cryomech_al230(200, frequency)


@pytest.mark.parametrize("cap", [0, 49.49, 300.01, math.nan, math.inf, -math.inf])
def test_invalid_upper_limit(cap):
    with pytest.raises(ValueError):
        q_cryomech_al230(200, T_max_supported=cap)


@pytest.mark.parametrize("ratio", [0, 1, -1, math.nan, math.inf, -math.inf])
def test_invalid_plateau_ratio(ratio):
    with pytest.raises(ValueError):
        q_cryomech_al230(200, warmPlateauRatio=ratio)


def test_modelica_outputs_and_samples_are_all_checked():
    source = (ROOT / "CryogenicHeatExchange" / "tests" / "Cryomech_AL230_Test.mo").read_text()
    temperatures = re.search(r"sampleTemperatures\[:\] = \{([^}]+)\}", source)
    assert temperatures is not None
    assert tuple(float(value) for value in temperatures[1].split(",")) == regression.SAMPLE_TEMPERATURES
    expected_names = set()
    for name, dimension in re.findall(r"output SI\.HeatFlowRate (\w+)(?:\[([^]]+)\])?", source):
        if dimension:
            count = len(regression.SAMPLE_TEMPERATURES) if dimension == "n" else int(dimension)
            expected_names.update(f"{name}[{i}]" for i in range(1, count + 1))
        else:
            expected_names.add(name)
    assert set(regression.expected_outputs()) == expected_names


@pytest.mark.parametrize("bad_output", [None, "Q_ratio_capacity[2]", "Q_sample_capacity_50Hz[23]", "Q_off_60Hz"])
def test_main_isolated_and_checks_outputs(monkeypatch, bad_output):
    original_directory = regression.config.MODELICA_DIR
    expected = regression.expected_outputs()
    values = dict(expected)
    if bad_output is not None:
        values[bad_output] += 1
    package_paths = []
    report_calls = []

    def check_model(model):
        package = Path(regression.config.MODELICA_DIR)
        assert package != Path(original_directory)
        assert (package / "package.mo").is_file()
        assert not (package / "tests" / "reports").exists()
        package_paths.append(package)
        return f"Check of {model} completed successfully."

    def parse_values(csv_path, names):
        assert set(names) == set(expected)
        return SimpleNamespace(values=values)

    monkeypatch.setattr(regression.omc, "check_modelica_model_by_name", check_model)
    monkeypatch.setattr(
        regression.omc, "simulate_modelica_model_by_name_csv",
        lambda *args, **kwargs: nullcontext(SimpleNamespace(csv_path="unused.csv", omc_output="success")),
    )
    monkeypatch.setattr(regression, "parse_final_values", parse_values)
    monkeypatch.setattr(regression, "write_html_report", lambda *args, **kwargs: report_calls.append((args, kwargs)))
    assert regression.main() == (0 if bad_output is None else 2)
    assert regression.config.MODELICA_DIR == original_directory
    assert package_paths and all(not package.exists() for package in package_paths)
    assert report_calls
    report_comparisons = {comparison.name: comparison.analytic for comparison in report_calls[0][1]["comparisons"]}
    assert report_comparisons["Q_rating_60Hz_30K"] == 60.0
    assert report_comparisons["Q_rating_50Hz_30K"] == 50.0


def test_main_restores_package_on_simulation_failure(monkeypatch):
    original_directory = regression.config.MODELICA_DIR
    package_paths = []

    def fail_simulation(*args, **kwargs):
        package_paths.append(Path(regression.config.MODELICA_DIR))
        raise RuntimeError("simulation failed")

    monkeypatch.setattr(regression.omc, "check_modelica_model_by_name", lambda model: "completed successfully")
    monkeypatch.setattr(regression.omc, "simulate_modelica_model_by_name_csv", fail_simulation)
    with pytest.raises(RuntimeError, match="simulation failed"):
        regression.main()
    assert regression.config.MODELICA_DIR == original_directory
    assert package_paths and all(not package.exists() for package in package_paths)
