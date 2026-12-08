from __future__ import annotations

import hashlib
import html
import sys
from pathlib import Path
from unittest.mock import patch

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.path.insert(0, str(ROOT / "tools" / "component_tests"))

import component_test_utils
from modelica_reviewer import report_reference_code
from modelica_reviewer.report_normalizer import normalize_report_text
from modelica_reviewer.omc import OmcProcessResult, OmcSimulationResult, SimulationExecution


def report_text(status="PASS", output='resultFile = "fresh.csv"', results="OK"):
    return (
        "<html><body><h1>Case</h1><p>Generated: historical</p>"
        + (f"<p>Status: <span class='status-pass'>{status}</span></p>" if status else "")
        + "<h2>Reference</h2><p>Historical source</p><pre><code>old_code = 1</code></pre>"
        + f"<h2>Comparison (Python vs OMC)</h2><table><tr><td>{results}</td></tr></table>"
        + f"<h2>OpenModelica Output (tail)</h2><pre>{html.escape(output)}</pre></body></html>"
    )


@pytest.mark.parametrize("output", [
    'resultFile = ""', 'resultFile = "fresh.csv"\nError: execution failed',
    'resultFile = "fresh.csv"\n[Error] bad', "",
    'resultFile = "fresh.csv"\nLOG_ASSERT | error | abort',
])
def test_existing_pass_demoted_on_missing_or_contradictory_execution(output):
    text = normalize_report_text(report_text(output=output), "unknown.html")
    assert ">UNVERIFIED</span>" in text
    assert "old_code = 1" in text


def test_status_never_inferred_and_reference_snapshot_preserved():
    original = report_text(status="")
    with patch.object(report_reference_code, "load_reference_code", side_effect=AssertionError("current source must not be loaded")):
        normalized = normalize_report_text(original, "Al_Conductor_1100_Test.html")
    assert ">UNVERIFIED</span>" in normalized
    assert "<h2>Reference</h2><p>Historical source</p><pre><code>old_code = 1</code></pre>" in normalized
    assert "SHA-256" not in normalized
    assert normalize_report_text(normalized, "Al_Conductor_1100_Test.html") == normalized


@pytest.mark.parametrize("results", ["", "OUT OF TOL", "nan", "inf"])
def test_missing_or_invalid_comparison_demotes_existing_pass(results):
    assert ">UNVERIFIED</span>" in normalize_report_text(report_text(results=results), "unknown.html")


def test_existing_supported_pass_and_fail_are_not_promoted_or_demoted():
    assert ">PASS</span>" in normalize_report_text(report_text(), "unknown.html")
    assert ">FAIL</span>" in normalize_report_text(report_text(status="FAIL", output=""), "unknown.html")


def test_archived_fatal_reports_have_only_status_demoted():
    for name in ["CRYOMECH_AL600", "CRYOTEL_GT"]:
        text = (ROOT / "CryogenicHeatExchange" / "tests" / "reports" / f"{name}_Test.html").read_text(encoding="utf-8")
        assert ">UNVERIFIED</span>" in text
        assert 'resultFile = ""' in text

    for name in ["CRYOMECH_AL230", "LEYBOLD_140T"]:
        text = (ROOT / "CryogenicHeatExchange" / "tests" / "reports" / f"{name}_Test.html").read_text(encoding="utf-8")
        assert ">PASS</span>" in text
        assert 'resultFile = ""' not in text
        assert "LOG_SUCCESS" in text


def test_new_report_includes_actual_shared_helper_snapshot_and_hash(tmp_path):
    target = tmp_path / "Case.html"
    comparison = component_test_utils.compare("Q", 1.0, 1.0, abs_tol=0.0, rel_tol=0.0)
    component_test_utils.write_html_report(
        str(target), model_name="Case", params={}, comparisons=[comparison],
        omc_output='resultFile = "fresh.csv"', reference_code="explicit_reference = 1",
    )
    text = target.read_text(encoding="utf-8")
    helper = Path(component_test_utils.__file__).read_text(encoding="utf-8")
    assert html.escape(helper, quote=False) in text
    assert hashlib.sha256(helper.encode("utf-8")).hexdigest() in text
    assert "modelica_reviewer/config.py" in text
    assert "modelica_reviewer/result_csv.py" in text
    assert "not a complete environment snapshot" in text
    assert ">PASS</span>" in text


@pytest.mark.parametrize("comparisons,output", [
    ([], 'resultFile = "fresh.csv"'),
    ([component_test_utils.Comparison("bad", float("nan"), 1.0, 0.0, 0.0, True)], 'resultFile = "fresh.csv"'),
    ([component_test_utils.Comparison("Q", 1.0, 1.0, 0.0, 0.0, True)], 'resultFile = ""'),
    ([component_test_utils.Comparison("Q", 1.0, 1.0, 0.0, 0.0, True)], 'resultFile = "fresh.csv"\nError: failed'),
])
def test_new_report_never_passes_without_evidence(tmp_path, comparisons, output):
    target = tmp_path / "Case.html"
    component_test_utils.write_html_report(
        str(target), model_name="Case", params={}, comparisons=comparisons,
        omc_output=output, reference_code="reference = 1",
    )
    assert ">UNVERIFIED</span>" in target.read_text(encoding="utf-8")


def test_new_report_model_test_hashes_and_optional_execution_record(tmp_path, monkeypatch):
    package = tmp_path / "CryogenicHeatExchange"
    tests = package / "tests"
    tests.mkdir(parents=True)
    component = package / "Conductor.mo"
    component.write_text("model Conductor end Conductor;", encoding="utf-8")
    scenario = tests / "Case.mo"
    scenario.write_text("model Case CryogenicHeatExchange.Conductor conductor; end Case;", encoding="utf-8")
    csv = tmp_path / "result.csv"
    csv.write_text("time,Q\n0,0\n1,1\n", encoding="utf-8")
    output = f'resultFile = "{csv}"'
    process = OmcProcessResult(("recorded-omc", "run.mos"), str(tmp_path), 0, False, output, "", 0.0, 1.0)
    simulation = OmcSimulationResult(str(csv), "stopTime = 1", "", 1.0)
    execution = SimulationExecution(process, simulation, str(tmp_path), str(csv), 0.0, 1.0)
    monkeypatch.setattr(component_test_utils, "MODELICA_DIR", str(package))
    target = tmp_path / "Case.html"
    component_test_utils.write_html_report(
        str(target), model_name="CryogenicHeatExchange.tests.Case", params={},
        comparisons=[component_test_utils.compare("Q", 1.0, 1.0, abs_tol=0.0, rel_tol=0.0)],
        omc_output=output, reference_code="Q = 1", execution=execution,
    )
    text = target.read_text(encoding="utf-8")
    for path in [component, scenario, csv]:
        assert hashlib.sha256(path.read_bytes()).hexdigest() in text
    assert "Recorded execution acceptance: True" in text
    assert "recorded-omc" in text
