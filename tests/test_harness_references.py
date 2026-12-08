from __future__ import annotations

import math
import ast
import copy
import importlib.util
import sys
from decimal import Decimal, localcontext
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.path.insert(0, str(ROOT / "tools" / "component_tests"))

from modelica_reviewer import config, metrics
from component_test_utils import (
    AttainableFlowError,
    ConstGSegment,
    KSegment,
    RadCondSegment,
    TempDepRadCondSegment,
    compare,
    solve_series_heat_flow,
    _solve_coupled_series_heat_flow,
)


@pytest.mark.parametrize("value", [math.nan, math.inf, -math.inf])
def test_nonfinite_comparisons_fail_closed(value):
    assert not config.values_match(value, value, 1e-9, 1e-6)
    assert not metrics.metrics_match([value], [value])
    assert not compare("bad", value, value, abs_tol=1e-9, rel_tol=1e-6).passed


@pytest.mark.parametrize("value", [-1.0, math.nan, math.inf, -math.inf])
def test_invalid_tolerances_raise(value, monkeypatch):
    for absolute, relative in [(value, 0.0), (0.0, value)]:
        with pytest.raises(ValueError):
            metrics.metrics_match([1.0], [1.0], absolute, relative)
        with pytest.raises(ValueError):
            compare("bad", 1.0, 1.0, abs_tol=absolute, rel_tol=relative)
    monkeypatch.setenv("HARNESS_TEST_TOL", str(value))
    with pytest.raises(ValueError):
        config._env_float("HARNESS_TEST_TOL", 0.0)


def test_nonempty_metrics_and_finite_extreme_comparison():
    assert not metrics.metrics_match([], [])
    assert not metrics.metrics_match([1.0], [])
    assert not metrics._parse_metrics_from_result_csv("unused.csv", 0)[0]
    assert config.values_match(0.0, 0.0, 0.0, 0.0)
    assert config.values_match(1.0, 1.01, 0.02, 0.0)
    assert not config.values_match(-1e308, 1e308, 1e308, 0.0)


def test_exact_subkelvin_radiation_and_unattainable_outer_trial():
    segment = RadCondSegment(G=0.0, Gr=1.0, sigma=1.0)
    exact = 9.375e-5
    assert solve_series_heat_flow([segment], T_hot=0.1, T_cold=0.05) == pytest.approx(exact, rel=3e-12)
    assert segment.next_temperature(0.1, exact) == pytest.approx(0.05, abs=1e-12)
    with pytest.raises(AttainableFlowError):
        segment.next_temperature(0.1, 1.0)
    chain = [segment, RadCondSegment(0.0, 2.0, 1.0)]
    assert solve_series_heat_flow(chain, T_hot=0.1, T_cold=0.05) == pytest.approx(exact / 1.5, rel=3e-12)


@pytest.mark.parametrize("delta", [1e-3, 1e-6, 1e-9, 1e-11])
@pytest.mark.parametrize("kind", ["radiation", "mixed", "temperature_dependent", "conduction"])
def test_near_equal_si_heat_flow_converges_with_bounded_roundoff(delta, kind):
    hot = 300.0
    cold = hot - delta
    sigma = 5.67e-8
    if kind == "radiation":
        segment = RadCondSegment(0.0, 1.0, sigma)
        conductance, radiation = 0.0, 1.0
    elif kind == "mixed":
        segment = RadCondSegment(2.0, 1.0, sigma)
        conductance, radiation = 2.0, 1.0
    elif kind == "temperature_dependent":
        segment = TempDepRadCondSegment(
            A=1.0, n_layers=1, sigma=sigma, eps_a=0.5, eps_b=0.0,
            eps_c=0.0, dg_k=2.0, dg_m=0.0,
        )
        conductance, radiation = 2.0, 1.0 / 3.0
    else:
        segment = KSegment(1.0, 1.0, lambda temperature: 2.0)
        conductance, radiation = 2.0, 0.0
    with localcontext() as context:
        context.prec = 80
        h, c = Decimal.from_float(hot), Decimal.from_float(cold)
        exact = float(
            Decimal.from_float(conductance) * (h - c)
            + Decimal.from_float(radiation) * Decimal.from_float(sigma) * (h**4 - c**4)
        )
    slope = conductance + 4.0 * radiation * sigma * hot**3
    roundoff = 4.0 * slope * math.ulp(hot)
    flow = solve_series_heat_flow([segment], T_hot=hot, T_cold=cold)
    assert flow > 0
    assert flow == pytest.approx(exact, rel=3e-12, abs=roundoff)
    assert segment.next_temperature(hot, exact) == pytest.approx(cold, rel=0.0, abs=2.0 * math.ulp(hot))
    residual = getattr(segment, "_f", getattr(segment, "_g", None))
    assert abs(residual(hot, cold, flow)) <= roundoff + 3e-12 * exact


def test_large_si_segment_residual_is_still_rejected():
    class IncorrectRadiationSegment(RadCondSegment):
        def next_temperature(self, temperature, flow):
            return temperature - 0.1

    with pytest.raises(RuntimeError, match="residual validation"):
        solve_series_heat_flow([IncorrectRadiationSegment(0.0, 1.0, 5.67e-8), ConstGSegment(1.0)], T_hot=300.0, T_cold=299.999)


@pytest.mark.parametrize("layers,hot,cold", [(10, 300.0, 77.0), (20, 300.0, 77.0), (30, 300.0, 77.0), (40, 300.0, 77.0), (10, 77.0, 4.0)])
def test_default_coolcat_network_converges_with_strict_gap_residuals(layers, hot, cold):
    segments = [
        TempDepRadCondSegment(
            A=1.0, n_layers=layers, sigma=5.670374419184431e-8,
            eps_a=0.012, eps_b=4.5e-5, eps_c=7.0e-8,
            dg_k=1.5164793257680264e-6, dg_m=1.3233333333333333,
        )
        for _ in range(layers - 1)
    ]
    flow = solve_series_heat_flow(segments, T_hot=hot, T_cold=cold)
    assert math.isfinite(flow) and flow > 0
    temperature = hot
    for index, segment in enumerate(segments):
        endpoint = cold if index == len(segments) - 1 else segment.next_temperature(temperature, flow)
        assert 0 <= endpoint <= temperature
        assert abs(segment._f(temperature, endpoint, flow)) <= segment._residual_tolerance(temperature, endpoint, flow)
        temperature = endpoint
    assert abs(temperature - cold) <= 1e-9


def test_nonmonotonic_gap_brackets_attainable_interior_flow_peak():
    gap = TempDepRadCondSegment(
        A=1.0, n_layers=1, sigma=1e-30, eps_a=0.5, eps_b=0.0,
        eps_c=0.0, dg_k=1.0, dg_m=2.0,
    )
    flow = 1210.0
    assert gap._f(16.0, 0.0, flow) < 0
    assert gap._f(16.0, 8.0, flow) < 0
    endpoint = gap.next_temperature(16.0, flow)
    assert endpoint == pytest.approx(6.0, rel=0.0, abs=1e-12)
    assert abs(gap._f(16.0, endpoint, flow)) <= gap._residual_tolerance(16.0, endpoint, flow)


def test_fixed_cold_boundary_selects_valid_lower_gap_branch():
    gap = TempDepRadCondSegment(
        A=1.0, n_layers=1, sigma=1e-30, eps_a=0.5, eps_b=0.0,
        eps_c=0.0, dg_k=1.0, dg_m=2.0,
    )
    exact = 1083.75
    conductor = ConstGSegment(exact)
    flow = solve_series_heat_flow([conductor, gap], T_hot=17.0, T_cold=1.0)
    assert flow == pytest.approx(exact, rel=2e-12)
    intermediate = conductor.next_temperature(17.0, flow)
    assert gap._flow_derivative(intermediate, 1.0) > 0
    assert gap.next_temperature(intermediate, flow) > 5.0
    assert abs(gap._f(intermediate, 1.0, flow)) <= gap._residual_tolerance(intermediate, 1.0, flow)


def test_coupled_solve_selects_required_lower_internal_branch():
    gap = TempDepRadCondSegment(
        A=1.0, n_layers=1, sigma=1e-30, eps_a=0.5, eps_b=0.0,
        eps_c=0.0, dg_k=1.0, dg_m=2.0,
    )
    conductor = ConstGSegment(2167.5)
    segments = [gap, conductor]
    flow = solve_series_heat_flow(segments, T_hot=16.0, T_cold=0.5)
    coupled_flow, temperatures = _solve_coupled_series_heat_flow(segments, T_hot=16.0, T_cold=0.5)
    assert flow == pytest.approx(1083.75, rel=2e-12)
    assert solve_series_heat_flow([conductor, gap], T_hot=0.5, T_cold=16.0) == pytest.approx(-1083.75, rel=2e-12)
    assert coupled_flow == pytest.approx(flow, rel=2e-12)
    assert temperatures[1] == pytest.approx(1.0, rel=2e-12)
    for index, segment in enumerate(segments):
        assert abs(segment._f(temperatures[index], temperatures[index + 1], coupled_flow)) <= segment._residual_tolerance(temperatures[index], temperatures[index + 1], coupled_flow)


def _has_series_reference(node):
    return any(isinstance(child, ast.Call) and isinstance(child.func, ast.Name) and child.func.id == "solve_series_heat_flow" for child in ast.walk(node))


def _series_reference_scripts():
    paths = []
    for path in sorted((ROOT / "tools" / "component_tests").glob("test_*.py")):
        tree = ast.parse(path.read_text(encoding="utf-8-sig"))
        if any(isinstance(node, ast.FunctionDef) and node.name == "main" and _has_series_reference(node) for node in tree.body):
            paths.append(path)
    return paths


def _reference_prefix(statements):
    last = max(index for index, statement in enumerate(statements) if _has_series_reference(statement))
    result = copy.deepcopy(statements[:last + 1])
    if isinstance(result[-1], (ast.For, ast.While)):
        result[-1].body = _reference_prefix(result[-1].body)
    return result


@pytest.mark.parametrize("script", _series_reference_scripts(), ids=lambda path: path.stem)
def test_all_shared_series_script_references_without_omc(script, monkeypatch):
    specification = importlib.util.spec_from_file_location("reference_only_" + script.stem, script)
    module = importlib.util.module_from_spec(specification)
    specification.loader.exec_module(module)

    def forbidden_side_effect(*args, **kwargs):
        raise AssertionError("Reference-only execution must not simulate, write reports, or clean artifacts.")

    monkeypatch.setattr(module.omc, "simulate_modelica_model_by_name_csv", forbidden_side_effect)
    monkeypatch.setattr(module, "write_html_report", forbidden_side_effect)
    monkeypatch.setattr(module, "clean_openmodelica_artifacts", forbidden_side_effect)
    tree = ast.parse(script.read_text(encoding="utf-8-sig"))
    main = copy.deepcopy(next(node for node in tree.body if isinstance(node, ast.FunctionDef) and node.name == "main"))
    main.name = "_reference_only_main"
    main.body = _reference_prefix(main.body)
    calls = []

    def verified_reference(segments, *, T_hot, T_cold, **kwargs):
        result = solve_series_heat_flow(segments, T_hot=T_hot, T_cold=T_cold, **kwargs)
        coupled, temperatures = _solve_coupled_series_heat_flow(segments, T_hot=T_hot, T_cold=T_cold)
        assert result == pytest.approx(coupled, rel=1e-10)
        assert temperatures[0] == T_hot and temperatures[-1] == T_cold
        for index, segment in enumerate(segments):
            residual = getattr(segment, "_f", getattr(segment, "_g", None))
            assert 0 <= temperatures[index + 1] <= temperatures[index]
            assert abs(residual(temperatures[index], temperatures[index + 1], coupled)) <= segment._residual_tolerance(temperatures[index], temperatures[index + 1], coupled)
        calls.append(result)
        return result

    module.solve_series_heat_flow = verified_reference
    executable = ast.fix_missing_locations(ast.Module(body=[main], type_ignores=[]))
    exec(compile(executable, str(script), "exec"), module.__dict__)
    module._reference_only_main()
    assert len(calls) == (5 if script.stem == "test_Coolcat_2_NW_MLI_Network" else 1)


def test_coupled_network_does_not_return_unverified_solution():
    class InvalidSegment:
        def _f(self, temperature, endpoint, flow):
            return 1.0

    with pytest.raises(RuntimeError, match="singular"):
        _solve_coupled_series_heat_flow([InvalidSegment(), InvalidSegment()], T_hot=2.0, T_cold=1.0)


def test_constant_conduction_equal_and_reversed_boundaries():
    chain = [ConstGSegment(2.0), KSegment(L=2.0, A=1.0, k_fun=lambda temperature: 4.0)]
    assert solve_series_heat_flow(chain, T_hot=10.0, T_cold=2.0) == pytest.approx(8.0, rel=3e-12)
    assert solve_series_heat_flow(chain, T_hot=2.0, T_cold=10.0) == pytest.approx(-8.0, rel=3e-12)
    assert solve_series_heat_flow(chain, T_hot=2.0, T_cold=2.0) == 0.0


def test_reversed_asymmetric_chain_reverses_segment_order():
    chain = [ConstGSegment(0.01), RadCondSegment(0.0, 1.0, 1.0)]
    forward = solve_series_heat_flow(chain[::-1], T_hot=1.0, T_cold=0.5)
    backward = solve_series_heat_flow(chain, T_hot=0.5, T_cold=1.0)
    assert backward == pytest.approx(-forward, rel=3e-12)


def test_temperature_dependent_constant_properties():
    segment = TempDepRadCondSegment(
        A=1.0, n_layers=1, sigma=1.0, eps_a=0.5, eps_b=0.0,
        eps_c=0.0, dg_k=2.0, dg_m=0.0,
    )
    exact = 2.0 * (0.1 - 0.05) + (0.1**4 - 0.05**4) / 3.0
    flow = solve_series_heat_flow([segment], T_hot=0.1, T_cold=0.05)
    assert flow == pytest.approx(exact, rel=3e-12)
    endpoint = segment.next_temperature(0.1, flow)
    assert abs(segment._f(0.1, endpoint, flow)) <= 1e-12 * flow


@pytest.mark.parametrize("value", [math.nan, math.inf, -math.inf, -1.0])
def test_solver_invalid_boundary_and_tolerance(value):
    segment = RadCondSegment(1.0, 1.0, 1.0)
    with pytest.raises(ValueError):
        solve_series_heat_flow([segment], T_hot=value, T_cold=0.05)
    with pytest.raises(ValueError):
        solve_series_heat_flow([segment], T_hot=0.1, T_cold=value)
    with pytest.raises(ValueError):
        solve_series_heat_flow([segment], T_hot=0.1, T_cold=0.05, abs_tol_T=value)
    with pytest.raises(ValueError):
        segment.next_temperature(0.1, value)


def test_solver_failures_raise_instead_of_fallback():
    with pytest.raises(ValueError):
        solve_series_heat_flow([], T_hot=1.0, T_cold=0.5)
    with pytest.raises(RuntimeError, match="convergence"):
        solve_series_heat_flow([ConstGSegment(1.0)], T_hot=1.0, T_cold=0.7, max_iter=1)
    with pytest.raises(RuntimeError, match="bracket"):
        KSegment(1.0, 1.0, lambda temperature: 1.0, bracket_span_K=0.01).next_temperature(1.0, 0.1)
    with pytest.raises(ValueError):
        KSegment(1.0, 1.0, lambda temperature: math.nan).next_temperature(1.0, 0.1)
    with pytest.raises(ValueError):
        KSegment(1.0, 1.0, lambda temperature: -1.0).next_temperature(1.0, 0.1)
    with pytest.raises(ValueError):
        RadCondSegment(0.0, 0.0, 1.0)
    with pytest.raises(ValueError):
        ConstGSegment(math.inf)
    with pytest.raises(RuntimeError, match="residual convergence"):
        KSegment(1.0, 1.0, lambda temperature: 1.0 if temperature > 0.75 else 2.0).next_temperature(1.0, 0.75)


def test_nonfinite_or_incorrect_segment_results_rejected():
    class NonfiniteSegment:
        def next_temperature(self, temperature, flow):
            return math.nan

    class IncorrectSegment:
        def next_temperature(self, temperature, flow):
            return temperature / 2.0

        def _f(self, temperature, endpoint, flow):
            return 1.0

    with pytest.raises(ValueError, match="nonphysical"):
        solve_series_heat_flow([NonfiniteSegment()], T_hot=1.0, T_cold=0.5)
    with pytest.raises(RuntimeError, match="residual"):
        solve_series_heat_flow([IncorrectSegment(), ConstGSegment(1.0)], T_hot=1.0, T_cold=0.5)
