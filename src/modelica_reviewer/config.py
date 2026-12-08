"""Configuration and constants for the Modelica reviewer / test harness.

This repository intentionally keeps the Python side lightweight.

Most values can be overridden via environment variables.
"""

from __future__ import annotations

import math
import os
from pathlib import Path


def _env_int(name: str, default: int) -> int:
    raw = os.getenv(name)
    try:
        return default if raw is None else int(raw)
    except ValueError as exc:
        raise ValueError(f"{name} must be an integer, got {raw!r}") from exc


def _env_float(name: str, default: float) -> float:
    raw = os.getenv(name)
    try:
        value = default if raw is None else float(raw)
    except ValueError as exc:
        raise ValueError(f"{name} must be a number, got {raw!r}") from exc
    if not math.isfinite(value) or value < 0:
        raise ValueError(f"{name} must be finite and nonnegative, got {value!r}")
    return value


def validate_tolerances(abs_tol: float, rel_tol: float) -> None:
    if any(not math.isfinite(value) or value < 0 for value in (abs_tol, rel_tol)):
        raise ValueError("Comparison tolerances must be finite and nonnegative.")


def values_match(a: float, b: float, abs_tol: float, rel_tol: float) -> bool:
    validate_tolerances(abs_tol, rel_tol)
    if not math.isfinite(a) or not math.isfinite(b):
        return False
    scale = max(abs(a), abs(b))
    if scale == 0:
        return True
    return abs(a / scale - b / scale) <= abs_tol / scale + rel_tol


# --- OpenModelica invocation controls ---
# OpenModelica simulations often include C-code generation + compilation.
# On Windows this can take a while, so we:
# - provide configurable timeouts
# - emit periodic “still running” heartbeats
OMC_CHECK_TIMEOUT_S = _env_int("MODEL_REVIEWER_OMC_CHECK_TIMEOUT_S", 60)
OMC_SIM_TIMEOUT_S = _env_int("MODEL_REVIEWER_OMC_SIM_TIMEOUT_S", 180)
OMC_HEARTBEAT_INTERVAL_S = _env_int("MODEL_REVIEWER_OMC_HEARTBEAT_INTERVAL_S", 15)


# --- Modelica package location ---
_REPOSITORY_ROOT = Path(__file__).resolve().parents[2]
_modelica_override = os.getenv("MODEL_REVIEWER_MODELICA_DIR")
MODELICA_DIR = str(
    Path(_modelica_override).expanduser().resolve()
    if _modelica_override
    else _REPOSITORY_ROOT / "CryogenicHeatExchange"
)
if not Path(MODELICA_DIR, "package.mo").is_file():
    source = "MODEL_REVIEWER_MODELICA_DIR" if _modelica_override else "repository layout"
    raise ValueError(
        f"Invalid Modelica package directory from {source}: {MODELICA_DIR!r}; "
        "expected package.mo"
    )


# --- Metric extraction controls ---
# Some internal tooling uses a fixed-size `metrics` vector.
TEST_METRICS_COUNT = _env_int("MODEL_REVIEWER_TEST_METRICS_COUNT", 6)
if TEST_METRICS_COUNT <= 0:
    raise ValueError("MODEL_REVIEWER_TEST_METRICS_COUNT must be positive.")
METRICS_ABS_TOL = _env_float("MODEL_REVIEWER_METRICS_ABS_TOL", 1e-9)
METRICS_REL_TOL = _env_float("MODEL_REVIEWER_METRICS_REL_TOL", 1e-6)


# --- OpenModelica path discovery ---
# Check multiple common locations.
POSSIBLE_OMC_PATHS = [
    r"C:\\Program Files\\OpenModelica1.25.0-64bit\\bin\\omc.exe",
    r"C:\\Program Files\\OpenModelica\\bin\\omc.exe",
    r"C:\\OpenModelica\\bin\\omc.exe",
    "/usr/bin/omc",  # Linux
    "/opt/openmodelica/bin/omc",  # Linux alternative
    "omc",  # If in PATH
]


__all__ = [
    "OMC_CHECK_TIMEOUT_S",
    "OMC_SIM_TIMEOUT_S",
    "OMC_HEARTBEAT_INTERVAL_S",
    "MODELICA_DIR",
    "TEST_METRICS_COUNT",
    "METRICS_ABS_TOL",
    "METRICS_REL_TOL",
    "POSSIBLE_OMC_PATHS",
]
