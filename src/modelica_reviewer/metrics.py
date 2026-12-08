"""Metric extraction and comparison helpers for Modelica simulations."""

from __future__ import annotations

import logging
import time
from typing import List, Optional, Tuple

from . import config
from .omc import _omc_output_has_fatal_error, simulate_modelica_model_by_name_csv
from .result_csv import parse_final_values


logger = logging.getLogger(__name__)


def _parse_metrics_from_result_csv(
    csv_path: str,
    metrics_count: int = config.TEST_METRICS_COUNT,
) -> Tuple[bool, List[float], str]:
    """Parse the final values of ``metrics[1..N]`` from a result CSV file."""

    try:
        if not isinstance(metrics_count, int) or metrics_count <= 0:
            raise ValueError("metrics_count must be a positive integer")
        names = [f"metrics[{index}]" for index in range(1, metrics_count + 1)]
        parsed = parse_final_values(csv_path, names)
        return True, [parsed.values[name] for name in names], ""
    except (FileNotFoundError, ValueError) as exc:
        return False, [], f"Failed to parse result CSV '{csv_path}': {exc}"


def simulate_and_extract_metrics(
    model_name: str,
    extra_load_files: Optional[List[str]],
    run_label: str,
) -> Tuple[bool, str, List[float], str]:
    """Simulate a model and extract ``metrics[1..N]`` from generated CSV results.

    Returns ``(ok, omc_output, metrics, csv_path)``.
    """

    unique_prefix = f"{model_name}_{run_label}_{int(time.time() * 1000)}"
    omc_output, csv_path = simulate_modelica_model_by_name_csv(
        model_name,
        extra_load_files=extra_load_files,
        file_name_prefix=unique_prefix,
    )

    if _omc_output_has_fatal_error(omc_output):
        return False, omc_output, [], csv_path

    ok, metrics, err = _parse_metrics_from_result_csv(
        csv_path, metrics_count=config.TEST_METRICS_COUNT
    )
    if not ok:
        return False, omc_output + "\n" + err, [], csv_path

    return True, omc_output, metrics, csv_path


def metrics_match(
    baseline: List[float],
    current: List[float],
    abs_tol: float = config.METRICS_ABS_TOL,
    rel_tol: float = config.METRICS_REL_TOL,
) -> bool:
    """Return True if two metric vectors match within combined abs/rel tolerances."""

    config.validate_tolerances(abs_tol, rel_tol)
    if not baseline or len(baseline) != len(current):
        return False
    for a, b in zip(baseline, current):
        if not config.values_match(a, b, abs_tol, rel_tol):
            return False
    return True


def format_metrics_compact(metrics: List[float]) -> str:
    """Format metrics as a compact comma-separated string."""

    return ", ".join(f"{m:.10g}" for m in metrics)


def format_metrics_table(baseline: List[float], current: List[float]) -> str:
    """Return a CSV-style table comparing baseline vs current metrics."""

    lines = ["idx, baseline, current, abs_diff, rel_diff"]
    for i, (a, b) in enumerate(zip(baseline, current), start=1):
        abs_diff = b - a
        denom = max(abs(a), 1e-12)
        rel_diff = abs_diff / denom
        lines.append(f"{i}, {a:.10g}, {b:.10g}, {abs_diff:.10g}, {rel_diff:.10g}")
    return "\n".join(lines)


__all__ = [
    "simulate_and_extract_metrics",
    "metrics_match",
    "format_metrics_compact",
    "format_metrics_table",
]
