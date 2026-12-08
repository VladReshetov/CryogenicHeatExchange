"""Shared utilities for component-level tests.

These tests follow a common pattern:
1) Run an OpenModelica simulation and emit a CSV result.
2) Parse a few final values.
3) Compare to an analytic / algorithmic Python reference.
4) Write an HTML report (MathJax) and clean OpenModelica build artifacts.

This module is intentionally dependency-free (standard library only).
"""

from __future__ import annotations

import inspect
import hashlib
import html as html_lib
import math
import os
import re
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path
from typing import Callable, Dict, Iterable, List, Sequence, Tuple

from modelica_reviewer.report_metadata import get_report_metadata
from modelica_reviewer.report_reference_code import build_reference_section_html
from modelica_reviewer.config import MODELICA_DIR, values_match
from modelica_reviewer.omc import SimulationExecution, _omc_output_has_fatal_error


@dataclass(frozen=True)
class Comparison:
    name: str
    analytic: float
    simulation: float
    abs_err: float
    rel_err: float
    passed: bool


def compare(
    name: str,
    analytic: float,
    simulation: float,
    *,
    abs_tol: float,
    rel_tol: float,
) -> Comparison:
    abs_err = simulation - analytic
    denom = max(abs(analytic), abs(simulation), 1e-12)
    rel_err = abs_err / denom
    passed = values_match(analytic, simulation, abs_tol, rel_tol)
    return Comparison(
        name=name,
        analytic=analytic,
        simulation=simulation,
        abs_err=abs_err,
        rel_err=rel_err,
        passed=passed,
    )


def _truncate(s: str, *, max_chars: int) -> str:
    s = (s or "").strip()
    if len(s) <= max_chars:
        return s
    return "... [TRUNCATED]\n\n" + s[-max_chars:]


def _format_float(v: float) -> str:
    return f"{v:.12g}"


def _classify_report_params(params: Dict[str, float]) -> tuple[list[tuple[str, float]], list[tuple[str, float]]]:
    input_params: list[tuple[str, float]] = []
    tolerance_params: list[tuple[str, float]] = []
    for key, value in params.items():
        key_l = key.lower()
        if "tol" in key_l or "tolerance" in key_l:
            tolerance_params.append((key, value))
        elif "_ref" in key_l or "reference" in key_l or key_l.startswith("ref "):
            continue
        else:
            input_params.append((key, value))
    return input_params, tolerance_params


def write_html_report(
    report_path: str,
    *,
    model_name: str,
    params: Dict[str, float],
    comparisons: Sequence[Comparison],
    omc_output: str,
    test_description: str = "",
    reference_description: str = "",
    reference_code: str = "",
    mathjax_blocks: Sequence[str] = (),
    extra_html: str = "",
    execution: SimulationExecution | None = None,
) -> None:
    os.makedirs(os.path.dirname(report_path), exist_ok=True)

    caller_file = None
    frame = inspect.currentframe()
    try:
        if frame is not None and frame.f_back is not None:
            caller_file = frame.f_back.f_code.co_filename
    finally:
        del frame

    metadata = get_report_metadata(os.path.basename(report_path))
    if metadata is not None:
        if not (test_description or "").strip():
            test_description = metadata.description
        if not (reference_description or "").strip():
            reference_description = metadata.reference

    finite_comparisons = all(
        all(math.isfinite(value) for value in (c.analytic, c.simulation, c.abs_err, c.rel_err))
        for c in comparisons
    )
    result_files = re.findall(r'resultFile\s*=\s*"([^"]*)"', omc_output)
    execution_evidence = (
        bool(result_files)
        and all(value.strip() for value in result_files)
        and not _omc_output_has_fatal_error(omc_output)
    )
    all_passed = bool(comparisons) and finite_comparisons and all(c.passed for c in comparisons)
    status = "PASS" if all_passed else "FAIL"
    if not comparisons or not finite_comparisons or not execution_evidence:
        status = "UNVERIFIED"
    provenance: list[str] = []
    if re.fullmatch(r"[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*", model_name):
        parts = model_name.split(".")
        if parts[0] == Path(MODELICA_DIR).name:
            model_path = Path(MODELICA_DIR, *parts[1:]).with_suffix(".mo")
            if model_path.is_file():
                digest = hashlib.sha256(model_path.read_bytes()).hexdigest()
                provenance.append(f"Model/test source {model_path.relative_to(MODELICA_DIR).as_posix()} SHA-256 at report generation: {digest}")
                loaded_sources = {model_path.resolve()}
                pending_sources = [model_path]
                while pending_sources:
                    source = pending_sources.pop()
                    source_text = source.read_text(encoding="utf-8-sig")
                    names = re.findall(r"\b" + re.escape(parts[0]) + r"\.([A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*)", source_text)
                    for name in names:
                        dependency = Path(MODELICA_DIR, *name.split(".")).with_suffix(".mo")
                        if dependency.resolve() in loaded_sources or not dependency.is_file():
                            continue
                        loaded_sources.add(dependency.resolve())
                        pending_sources.append(dependency)
                        digest = hashlib.sha256(dependency.read_bytes()).hexdigest()
                        provenance.append(f"Referenced project source {dependency.relative_to(MODELICA_DIR).as_posix()} SHA-256 at report generation: {digest}")
    if execution is not None:
        accepted = (
            execution.process.exit_code == 0
            and not execution.process.timed_out
            and not _omc_output_has_fatal_error(execution.omc_output)
            and bool(execution.simulation.result_file)
            and values_match(execution.actual_final_time, execution.simulation.expected_final_time, 1e-9, 1e-7)
        )
        csv_path = Path(execution.csv_path)
        if csv_path.is_file() and csv_path.stat().st_size:
            provenance.append(f"CSV SHA-256: {hashlib.sha256(csv_path.read_bytes()).hexdigest()}")
        else:
            accepted = False
        if not accepted:
            status = "UNVERIFIED"
        provenance.extend([
            f"Recorded execution acceptance: {accepted}; exit code: {execution.process.exit_code}; timeout: {execution.process.timed_out}",
            f"Final time: {execution.actual_final_time}; expected: {execution.simulation.expected_final_time}",
            f"Toolchain command: {execution.process.command!r}",
            f"Simulation options: {execution.simulation.simulation_options}",
        ])
    else:
        provenance.append("Typed execution/CSV acceptance and toolchain identity were not supplied; status uses recorded output and comparisons only.")
    provenance_html = "<h2>Generation Provenance</h2>" + "".join(
        f"<p>{html_lib.escape(value)}</p>" for value in provenance
    )

    rows = "\n".join(
        f"<tr><td>{c.name}</td>"
        f"<td style='text-align:right'>{_format_float(c.analytic)}</td>"
        f"<td style='text-align:right'>{_format_float(c.simulation)}</td>"
        f"<td style='text-align:right'>{_format_float(c.abs_err)}</td>"
        f"<td style='text-align:right'>{_format_float(c.rel_err)}</td>"
        f"<td style='text-align:center'>{'OK' if c.passed else 'OUT OF TOL'}</td></tr>"
        for c in comparisons
    )

    input_params, tolerance_params = _classify_report_params(params)
    param_rows = "\n".join(
        f"<tr><td>{k}</td><td style='text-align:right'>{_format_float(v)}</td></tr>"
        for k, v in input_params
    )

    tolerance_html = ""
    if tolerance_params:
        joined = ", ".join(f"{k} = {_format_float(v)}" for k, v in tolerance_params)
        tolerance_html = f"\n  <p><strong>Comparison tolerances:</strong> {joined}</p>\n"

    mathjax_html = "\n".join(f"<p>\\[{b}\\]</p>" for b in mathjax_blocks)
    omc_tail = html_lib.escape(_truncate(omc_output, max_chars=4000), quote=False)

    test_desc_html = ""
    if (test_description or "").strip():
        test_desc_html = (
            "\n  <h2>Test Description</h2>\n"
            f"  <p>{test_description}</p>\n"
        )

    reference_html = ""
    reference_inner_html = build_reference_section_html(
        report_name=os.path.basename(report_path),
        reference_summary=reference_description,
        reference_code=reference_code,
        caller_file=caller_file,
        helper_modules=(__name__, values_match.__module__),
    )
    if reference_inner_html:
        reference_html = (
            "\n  <h2>Reference</h2>\n"
            f"  {reference_inner_html}\n"
        )

    html = f"""<!doctype html>
<html lang='en'>
<head>
  <meta charset='utf-8' />
  <title>{model_name} report</title>
  <style>
    body {{ font-family: Segoe UI, Arial, sans-serif; margin: 24px; }}
    code, pre {{ background: #f6f8fa; padding: 2px 4px; }}
    pre {{ padding: 12px; overflow-x: auto; }}
    table {{ border-collapse: collapse; width: 100%; margin: 12px 0; }}
    th, td {{ border: 1px solid #ddd; padding: 8px; }}
    th {{ background: #f0f0f0; }}
    .status-pass {{ color: #0a6; font-weight: bold; }}
    .status-fail {{ color: #c00; font-weight: bold; }}
  </style>
  <script>
    // NOTE: In JavaScript string literals, a single backslash starts an escape.
    // MathJax expects the *literal* delimiters "\\(" and "\\)", so we must
    // emit "\\\\(" and "\\\\)" here.
    window.MathJax = {{ tex: {{ inlineMath: [['$','$'], ['\\\\(','\\\\)']] }} }};
  </script>
  <script defer src='https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-chtml.js'></script>
</head>
<body>
  <h1>{model_name} — Test Report</h1>
  <p>Generated: {datetime.now().isoformat(timespec='seconds')}</p>
  <p>Status: <span class='status-{status.lower()}'>{status}</span></p>

  {provenance_html}

  {test_desc_html}

  <h2>Mathematical Model</h2>
  {mathjax_html}

  {reference_html}

  {extra_html}

  <h2>Input Test Parameters</h2>
  <table>
    <thead><tr><th>Parameter</th><th>Value</th></tr></thead>
    <tbody>
      {param_rows}
    </tbody>
  </table>

  <h2>Results Comparison (Python reference vs OpenModelica)</h2>
  {tolerance_html}
  <table>
    <thead>
      <tr>
        <th>Quantity</th>
        <th>Reference</th>
        <th>OpenModelica</th>
        <th>Abs error</th>
        <th>Rel error</th>
        <th>Result</th>
      </tr>
    </thead>
    <tbody>
      {rows}
    </tbody>
  </table>

  <h2>OpenModelica Output (tail)</h2>
  <pre>{omc_tail}</pre>

</body>
</html>
"""

    with open(report_path, "w", encoding="utf-8") as f:
        f.write(html)


# -----------------------------------------------------------------------------
# Simple 1D series solver for steady-state conduction with k(T_avg)
# -----------------------------------------------------------------------------


@dataclass(frozen=True)
class ConstGSegment:
    """Segment with constant thermal conductance G (W/K)."""

    G: float
    name: str = ""

    def __post_init__(self) -> None:
        _require_positive(G=self.G)

    def next_temperature(self, T_in: float, Q: float) -> float:
        _validate_trial(T_in, Q)
        result = T_in - Q / self.G
        if result < 0:
            raise AttainableFlowError("Heat flow exceeds the positive-temperature segment range.")
        return result

    def _f(self, T_in: float, T_out: float, Q: float) -> float:
        return self.G * (T_in - T_out) - Q

    def _residual_tolerance(self, T_in: float, T_out: float, Q: float) -> float:
        return _flow_residual_tolerance(T_in, T_out, Q, self.G)


class AttainableFlowError(ValueError):
    pass


def _require_positive(**values: float) -> None:
    for name, value in values.items():
        if not math.isfinite(value) or value <= 0:
            raise ValueError(f"{name} must be finite and positive.")


def _require_nonnegative(**values: float) -> None:
    for name, value in values.items():
        if not math.isfinite(value) or value < 0:
            raise ValueError(f"{name} must be finite and nonnegative.")


def _validate_trial(T_in: float, Q: float) -> None:
    _require_nonnegative(T_in=T_in, Q=Q)


def _flow_residual_tolerance(T_in: float, T_out: float, Q: float, conductance: float, rel_tol: float = 1e-12) -> float:
    tolerance = rel_tol * Q + 8.0 * math.ulp(Q) + conductance * (math.ulp(T_in) + math.ulp(T_out))
    _require_nonnegative(residual_tolerance=tolerance)
    return tolerance


def _segment_residual_tolerance(
    residual: Callable[[float, float, float], float], T_in: float, T_out: float, Q: float,
    *, roundoff_only: bool = False,
) -> float:
    segment = getattr(residual, "__self__", None)
    tolerance = getattr(segment, "_roundoff_tolerance" if roundoff_only else "_residual_tolerance", None)
    return tolerance(T_in, T_out, Q) if tolerance is not None else 1e-12 * Q


def _solve_segment_temperature(
    residual: Callable[[float, float, float], float], T_in: float, Q: float, span: float
) -> float:
    _validate_trial(T_in, Q)
    _require_positive(bracket_span_K=span)

    def evaluate(T_out: float) -> float:
        value = residual(T_in, T_out, Q)
        if not math.isfinite(value):
            raise ValueError("Segment residual must be finite.")
        return value

    if Q == 0:
        if evaluate(T_in) != 0:
            raise RuntimeError("Segment has a nonzero residual at zero flow.")
        return T_in
    hi = T_in
    lo_limit = max(0.0, T_in - span)
    step = min(1.0, T_in - lo_limit)
    lo = max(lo_limit, hi - step)
    g_lo = evaluate(lo)
    derivative = getattr(getattr(residual, "__self__", None), "_flow_derivative", None)
    for _ in range(80):
        if g_lo >= 0:
            break
        if derivative is not None:
            d_lo, d_hi = derivative(T_in, lo), derivative(T_in, hi)
            if not math.isfinite(d_lo) or not math.isfinite(d_hi):
                raise ValueError("Segment flow derivative must be finite.")
            if d_lo > 0 and d_hi < 0:
                peak_lo, peak_hi = lo, hi
                for _ in range(200):
                    peak_mid = peak_lo + 0.5 * (peak_hi - peak_lo)
                    if peak_mid == peak_lo or peak_mid == peak_hi:
                        break
                    d_mid = derivative(T_in, peak_mid)
                    if not math.isfinite(d_mid):
                        raise ValueError("Segment flow derivative must be finite.")
                    if d_mid > 0:
                        peak_lo = peak_mid
                    else:
                        peak_hi = peak_mid
                peak = max((peak_lo, peak_hi), key=evaluate)
                g_peak = evaluate(peak)
                if g_peak >= 0:
                    lo, g_lo = peak, g_peak
                    break
        if lo == lo_limit:
            break
        step *= 2
        lo = max(lo_limit, T_in - step)
        g_lo = evaluate(lo)
    if g_lo < 0:
        if lo == 0:
            raise AttainableFlowError("Heat flow exceeds the positive-temperature segment range.")
        raise RuntimeError("Segment root is not bracketed within bracket_span_K.")
    if evaluate(hi) >= 0:
        raise RuntimeError("Segment root has an invalid upper bracket.")
    for _ in range(250):
        mid = lo + 0.5 * (hi - lo)
        g_mid = evaluate(mid)
        if abs(g_mid) <= _segment_residual_tolerance(residual, T_in, mid, Q, roundoff_only=True):
            return mid
        if mid == lo or mid == hi:
            break
        if g_mid >= 0:
            lo = mid
        else:
            hi = mid
    raise RuntimeError("Segment root failed residual convergence.")


@dataclass(frozen=True)
class KSegment:
    """Segment with Q = k(T_avg)*A/L*(T_in - T_out)."""

    L: float
    A: float
    k_fun: Callable[[float], float]
    name: str = ""
    bracket_span_K: float = 2000.0

    def __post_init__(self) -> None:
        _require_positive(L=self.L, A=self.A, bracket_span_K=self.bracket_span_K)

    def _g(self, T_in: float, T_out: float, Q: float) -> float:
        T_avg = 0.5 * (T_in + T_out)
        k = self.k_fun(T_avg)
        _require_positive(k=k)
        G = k * self.A / self.L
        return G * (T_in - T_out) - Q

    def next_temperature(self, T_in: float, Q: float) -> float:
        return _solve_segment_temperature(self._g, T_in, Q, self.bracket_span_K)

    def _residual_tolerance(self, T_in: float, T_out: float, Q: float) -> float:
        k = self.k_fun(0.5 * (T_in + T_out))
        _require_positive(k=k)
        return _flow_residual_tolerance(T_in, T_out, Q, k * self.A / self.L)

    def _roundoff_tolerance(self, T_in: float, T_out: float, Q: float) -> float:
        k = self.k_fun(0.5 * (T_in + T_out))
        _require_positive(k=k)
        return _flow_residual_tolerance(T_in, T_out, Q, k * self.A / self.L, 0.0)


def _solve_series_heat_flow_shooting(
    segments: Sequence[object],
    *,
    T_hot: float,
    T_cold: float,
    abs_tol_T: float = 1e-9,
    max_iter: int = 200,
) -> float:
    """Solve steady-state heat flow for a 1D series chain.

    The chain is assumed ordered from hot boundary to cold boundary.
    Returns Q (>0 if T_hot > T_cold).
    """

    _require_nonnegative(T_hot=T_hot, T_cold=T_cold, abs_tol_T=abs_tol_T)
    if not segments:
        raise ValueError("Series chain must contain at least one segment.")
    if not isinstance(max_iter, int) or max_iter <= 0:
        raise ValueError("max_iter must be a positive integer.")
    if T_hot == T_cold:
        for seg in segments:
            seg.next_temperature(T_hot, 0.0)
        return 0.0

    direction = 1.0
    if T_hot < T_cold:
        T_hot, T_cold = T_cold, T_hot
        segments = tuple(reversed(segments))
        direction = -1.0

    def shooting_residual(Q: float) -> tuple[float, float]:
        T = T_hot
        for seg in segments[:-1]:
            T_next = seg.next_temperature(T, Q)
            if not math.isfinite(T_next) or not 0 <= T_next <= T:
                raise ValueError("Segment returned a nonphysical temperature.")
            residual = getattr(seg, "_f", getattr(seg, "_g", None))
            if residual is not None:
                error = residual(T, T_next, Q)
                if not math.isfinite(error) or abs(error) > _segment_residual_tolerance(residual, T, T_next, Q):
                    raise RuntimeError("Series segment failed residual validation.")
            T = T_next
        last = segments[-1]
        residual = getattr(last, "_f", getattr(last, "_g", None))
        if residual is not None:
            error = residual(T, T_cold, Q)
            if not math.isfinite(error):
                raise ValueError("Boundary segment residual must be finite.")
            return error, _segment_residual_tolerance(residual, T, T_cold, Q)
        endpoint = last.next_temperature(T, Q)
        if not math.isfinite(endpoint) or not 0 <= endpoint <= T:
            raise ValueError("Segment returned a nonphysical temperature.")
        temperature_tolerance = min(abs_tol_T, 1e-12 * (T_hot - T_cold))
        return endpoint - T_cold, max(temperature_tolerance, math.ulp(endpoint) + math.ulp(T_cold))

    def trial_residual(Q: float) -> tuple[float, float]:
        try:
            return shooting_residual(Q)
        except AttainableFlowError:
            return -math.inf, 0.0

    Q_lo = 0.0
    Q_hi = 1.0
    for _ in range(80):
        if trial_residual(Q_hi)[0] <= 0:
            break
        Q_hi *= 2.0
    else:
        raise RuntimeError("Series heat flow is not bracketed.")

    for _ in range(max_iter):
        Q_mid = 0.5 * (Q_lo + Q_hi)
        error, tolerance = trial_residual(Q_mid)
        if math.isfinite(error) and abs(error) <= tolerance:
            return direction * Q_mid
        if error > 0:
            Q_lo = Q_mid
        else:
            Q_hi = Q_mid

    raise RuntimeError(f"Series heat flow failed convergence: Q bracket [{Q_lo}, {Q_hi}], boundary residual {error}, tolerance {tolerance}.")


def _solve_linear_system(matrix: list[list[float]], rhs: list[float]) -> list[float]:
    size = len(rhs)
    rows = [row[:] + [value] for row, value in zip(matrix, rhs)]
    for column in range(size):
        pivot = max(range(column, size), key=lambda index: abs(rows[index][column]))
        rows[column], rows[pivot] = rows[pivot], rows[column]
        divisor = rows[column][column]
        if not math.isfinite(divisor) or divisor == 0:
            raise RuntimeError("Coupled network Jacobian is singular.")
        for index in range(column + 1, size):
            factor = rows[index][column] / divisor
            for entry in range(column + 1, size + 1):
                rows[index][entry] -= factor * rows[column][entry]
    solution = [0.0] * size
    for index in range(size - 1, -1, -1):
        solution[index] = (rows[index][size] - math.fsum(rows[index][column] * solution[column] for column in range(index + 1, size))) / rows[index][index]
    if any(not math.isfinite(value) for value in solution):
        raise RuntimeError("Coupled network Newton step is nonfinite.")
    return solution


def _solve_coupled_series_heat_flow(
    segments: Sequence[object], *, T_hot: float, T_cold: float, max_iter: int = 200
) -> tuple[float, list[float]]:
    count = len(segments)
    span = T_hot - T_cold
    _require_positive(temperature_span=span)
    residuals = [getattr(segment, "_f", getattr(segment, "_g", None)) for segment in segments]
    if any(residual is None for residual in residuals):
        raise RuntimeError("Coupled network requires explicit segment residuals.")

    def evaluate(fractions: list[float]) -> tuple[list[float], list[float]]:
        temperatures = [T_hot] + [T_cold + span * value for value in fractions] + [T_cold]
        if any(not math.isfinite(value) or not T_cold <= value <= T_hot for value in temperatures):
            raise RuntimeError("Coupled network temperatures are outside the positive boundary interval.")
        if any(left < right for left, right in zip(temperatures, temperatures[1:])):
            raise RuntimeError("Coupled network temperatures are not ordered.")
        flows = [residual(temperatures[index], temperatures[index + 1], 0.0) for index, residual in enumerate(residuals)]
        if any(not math.isfinite(value) or value < 0 for value in flows):
            raise ValueError("Coupled network segment flows must be finite and nonnegative.")
        return temperatures, flows

    def verified_flow(temperatures: list[float], flows: list[float], flow: float) -> float | None:
        tolerances = [_segment_residual_tolerance(residual, temperatures[index], temperatures[index + 1], flow) for index, residual in enumerate(residuals)]
        low = max(value - tolerance for value, tolerance in zip(flows, tolerances))
        high = min(value + tolerance for value, tolerance in zip(flows, tolerances))
        if low > high:
            return None
        candidate = low + 0.5 * (high - low)
        if not math.isfinite(candidate) or candidate <= 0:
            return None
        for index, residual in enumerate(residuals):
            error = residual(temperatures[index], temperatures[index + 1], candidate)
            if not math.isfinite(error) or abs(error) > _segment_residual_tolerance(residual, temperatures[index], temperatures[index + 1], candidate):
                return None
        return candidate

    fractions = [1.0 - index / count for index in range(1, count)]
    temperatures, flows = evaluate(fractions)
    if any(value == 0 for value in flows):
        raise RuntimeError("Coupled network initial flow is not resolvable.")
    flow_scale = 1.0 / math.fsum(1.0 / value for value in flows) * count
    _require_positive(flow_scale=flow_scale)
    scaled_flow = 1.0
    for _ in range(max_iter):
        temperatures, flows = evaluate(fractions)
        flow = scaled_flow * flow_scale
        candidate = verified_flow(temperatures, flows, flow)
        if candidate is not None:
            return candidate, temperatures
        errors = [(value - flow) / flow_scale for value in flows]
        merit = max(abs(value) for value in errors)
        matrix = [[0.0] * count for _ in range(count)]
        for index, residual in enumerate(residuals):
            for endpoint in (index, index + 1):
                if endpoint == 0 or endpoint == count:
                    continue
                temperature = temperatures[endpoint]
                step = math.ulp(1.0)**(1.0 / 3.0) * max(1.0, abs(temperature))
                low = max(T_cold, temperature - step)
                high = min(T_hot, temperature + step)
                if low == high:
                    raise RuntimeError("Coupled network derivative interval is not resolvable.")
                left, right = temperatures[index], temperatures[index + 1]
                upper = residual(high, right, 0.0) if endpoint == index else residual(left, high, 0.0)
                lower = residual(low, right, 0.0) if endpoint == index else residual(left, low, 0.0)
                derivative = (upper - lower) / (high - low)
                if not math.isfinite(derivative):
                    raise ValueError("Coupled network flow derivative must be finite.")
                matrix[index][endpoint - 1] = derivative * span / flow_scale
            matrix[index][-1] = -1.0
        delta = _solve_linear_system(matrix, [-value for value in errors])
        alpha = 1.0
        nodes = [1.0] + fractions + [0.0]
        changes = [0.0] + delta[:-1] + [0.0]
        for index in range(count):
            difference = changes[index] - changes[index + 1]
            if difference < 0:
                alpha = min(alpha, 0.99 * (nodes[index] - nodes[index + 1]) / -difference)
        if delta[-1] < 0:
            alpha = min(alpha, 0.99 * scaled_flow / -delta[-1])
        for _ in range(60):
            proposed = [value + alpha * change for value, change in zip(fractions, delta[:-1])]
            proposed_flow = scaled_flow + alpha * delta[-1]
            new_temperatures, new_flows = evaluate(proposed)
            qualified = verified_flow(new_temperatures, new_flows, proposed_flow * flow_scale)
            if qualified is not None:
                return qualified, new_temperatures
            new_merit = max(abs(value / flow_scale - proposed_flow) for value in new_flows)
            if new_merit < merit:
                fractions, scaled_flow = proposed, proposed_flow
                break
            alpha *= 0.5
        else:
            raise RuntimeError("Coupled network line search failed residual convergence.")
    raise RuntimeError("Coupled network failed residual convergence.")


def solve_series_heat_flow(
    segments: Sequence[object], *, T_hot: float, T_cold: float,
    abs_tol_T: float = 1e-9, max_iter: int = 200,
) -> float:
    try:
        return _solve_series_heat_flow_shooting(segments, T_hot=T_hot, T_cold=T_cold, abs_tol_T=abs_tol_T, max_iter=max_iter)
    except RuntimeError:
        if max_iter <= 1 or any(type(segment) not in (ConstGSegment, KSegment, RadCondSegment, TempDepRadCondSegment) for segment in segments):
            raise
        if T_hot < T_cold:
            flow, _ = _solve_coupled_series_heat_flow(tuple(reversed(segments)), T_hot=T_cold, T_cold=T_hot, max_iter=max_iter)
            return -flow
        flow, _ = _solve_coupled_series_heat_flow(segments, T_hot=T_hot, T_cold=T_cold, max_iter=max_iter)
        return flow


@dataclass(frozen=True)
class RadCondSegment:
    """Segment with parallel linear conduction + radiation.

    Implements:
      Q = G*(T_in - T_out) + Gr*sigma*(T_in^4 - T_out^4)
    """

    G: float
    Gr: float
    sigma: float
    name: str = ""
    bracket_span_K: float = 2000.0

    def __post_init__(self) -> None:
        _require_nonnegative(G=self.G, Gr=self.Gr, sigma=self.sigma)
        _require_positive(bracket_span_K=self.bracket_span_K)
        if self.G == 0 and (self.Gr == 0 or self.sigma == 0):
            raise ValueError("Segment must have positive conductance or radiation.")

    def _f(self, T_in: float, T_out: float, Q: float) -> float:
        radiation_conductance = self.Gr * self.sigma * (T_in + T_out) * (T_in**2 + T_out**2)
        return (self.G + radiation_conductance) * (T_in - T_out) - Q

    def _residual_tolerance(self, T_in: float, T_out: float, Q: float) -> float:
        conductance = self.G + 4.0 * self.Gr * self.sigma * max(T_in, T_out)**3
        return _flow_residual_tolerance(T_in, T_out, Q, conductance)

    def _roundoff_tolerance(self, T_in: float, T_out: float, Q: float) -> float:
        conductance = self.G + 4.0 * self.Gr * self.sigma * max(T_in, T_out)**3
        return _flow_residual_tolerance(T_in, T_out, Q, conductance, 0.0)

    def next_temperature(self, T_in: float, Q: float) -> float:
        return _solve_segment_temperature(self._f, T_in, Q, self.bracket_span_K)


@dataclass(frozen=True)
class TempDepRadCondSegment:
    """Series segment with temperature-dependent radiation + conduction properties.

    This mirrors the Modelica MLI gap model where, for each gap:
      eps = clamp(eps_a + eps_b*T_mean + eps_c*T_mean^2)
      Gr  = A*eps/(2-eps)
      dg  = n_layers * dg_k * T_mean^dg_m
      Gc  = dg*A
      Q   = Gc*(T_in - T_out) + Gr*sigma*(T_in^4 - T_out^4)

    Note: Properties are evaluated at T_mean=(T_in+T_out)/2, which makes the per-gap
    equation nonlinear in T_out.
    """

    A: float
    n_layers: int
    sigma: float
    eps_a: float
    eps_b: float
    eps_c: float
    dg_k: float
    dg_m: float
    eps_min: float = 1e-6
    eps_max: float = 0.999999
    name: str = ""
    bracket_span_K: float = 2000.0

    def __post_init__(self) -> None:
        _require_positive(A=self.A, sigma=self.sigma, bracket_span_K=self.bracket_span_K)
        _require_nonnegative(dg_k=self.dg_k)
        if not isinstance(self.n_layers, int) or self.n_layers <= 0:
            raise ValueError("n_layers must be a positive integer.")
        if not 0 < self.eps_min <= self.eps_max < 1:
            raise ValueError("Emissivity bounds must satisfy 0 < eps_min <= eps_max < 1.")
        if any(not math.isfinite(v) for v in (self.eps_a, self.eps_b, self.eps_c, self.dg_m)):
            raise ValueError("Temperature-dependent coefficients must be finite.")

    def _clamp_eps(self, eps: float) -> float:
        return min(self.eps_max, max(self.eps_min, eps))

    def _conductances(self, T_in: float, T_out: float) -> tuple[float, float]:
        T_mean = 0.5 * (T_in + T_out)
        eps_raw = self.eps_a + self.eps_b * T_mean + self.eps_c * T_mean * T_mean
        if not math.isfinite(eps_raw):
            raise ValueError("Emissivity polynomial must be finite.")
        eps = self._clamp_eps(eps_raw)
        Gr = self.A * eps / (2.0 - eps)
        dg_base = self.dg_k * (max(1e-12, T_mean) ** self.dg_m)
        dg = dg_base * float(self.n_layers)
        Gc = dg * self.A
        return Gc, Gr

    def _f(self, T_in: float, T_out: float, Q: float) -> float:
        Gc, Gr = self._conductances(T_in, T_out)
        radiation_conductance = Gr * self.sigma * (T_in + T_out) * (T_in**2 + T_out**2)
        return (Gc + radiation_conductance) * (T_in - T_out) - Q

    def _flow_derivative(self, T_in: float, T_out: float) -> float:
        Gc, Gr = self._conductances(T_in, T_out)
        mean = 0.5 * (T_in + T_out)
        eps_raw = self.eps_a + self.eps_b * mean + self.eps_c * mean**2
        eps = self._clamp_eps(eps_raw)
        eps_derivative = 0.5 * (self.eps_b + 2.0 * self.eps_c * mean) if self.eps_min < eps_raw < self.eps_max else 0.0
        Gr_derivative = 2.0 * self.A * eps_derivative / (2.0 - eps)**2
        Gc_derivative = 0.5 * Gc * self.dg_m / mean if mean > 1e-12 else 0.0
        power_difference = (T_in - T_out) * (T_in + T_out) * (T_in**2 + T_out**2)
        return Gc_derivative * (T_in - T_out) - Gc + self.sigma * (Gr_derivative * power_difference - 4.0 * Gr * T_out**3)

    def _residual_tolerance(self, T_in: float, T_out: float, Q: float) -> float:
        Gc, Gr = self._conductances(T_in, T_out)
        conductance = Gc + 4.0 * Gr * self.sigma * max(T_in, T_out)**3
        return _flow_residual_tolerance(T_in, T_out, Q, conductance)

    def _roundoff_tolerance(self, T_in: float, T_out: float, Q: float) -> float:
        Gc, Gr = self._conductances(T_in, T_out)
        conductance = Gc + 4.0 * Gr * self.sigma * max(T_in, T_out)**3
        return _flow_residual_tolerance(T_in, T_out, Q, conductance, 0.0)

    def next_temperature(self, T_in: float, Q: float) -> float:
        return _solve_segment_temperature(self._f, T_in, Q, self.bracket_span_K)
