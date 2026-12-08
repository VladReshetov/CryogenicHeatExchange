from __future__ import annotations

import csv
import math
from collections.abc import Callable, Sequence
from pathlib import Path


def charging_trajectory(
    cp: Callable[[float], float], times: Sequence[float], *,
    initial_temperature: float = 70.0, reservoir_temperature: float = 300.0,
    mass: float = 1.0, resistance: float = 1.0, max_step: float = 0.05,
) -> list[float]:
    if any(not math.isfinite(value) or value <= 0 for value in (mass, resistance, max_step)):
        raise ValueError("Mass, resistance and step must be finite and positive")
    if any(not math.isfinite(value) or value < 0
           for value in (initial_temperature, reservoir_temperature)):
        raise ValueError("Initial and reservoir temperatures must be finite and nonnegative")
    if not times or any(not math.isfinite(t) or t < 0 for t in times) or list(times) != sorted(times):
        raise ValueError("Times must be nonempty, finite, nonnegative and ordered")

    def rate(temperature: float) -> float:
        capacity = cp(temperature)
        if not math.isfinite(capacity) or capacity <= 0:
            raise ValueError("Specific heat must be finite and positive")
        return (reservoir_temperature - temperature) / (resistance * mass * capacity)

    temperature = initial_temperature
    time = 0.0
    result = []
    for target in times:
        steps = max(1, math.ceil((target - time) / max_step))
        h = (target - time) / steps
        for _ in range(steps):
            k1 = rate(temperature)
            k2 = rate(temperature + h * k1 / 2)
            k3 = rate(temperature + h * k2 / 2)
            k4 = rate(temperature + h * k3)
            temperature += h * (k1 + 2 * k2 + 2 * k3 + k4) / 6
        time = target
        result.append(temperature)
    return result


def read_series(path: str | Path, names: Sequence[str]) -> list[dict[str, float]]:
    with open(path, encoding="utf-8-sig", newline="") as stream:
        reader = csv.DictReader(stream)
        if reader.fieldnames is None or any(name not in reader.fieldnames for name in names):
            raise ValueError("Missing trajectory columns")
        rows = [{name: float(row[name]) for name in names} for row in reader]
    if not rows or any(not math.isfinite(value) for row in rows for value in row.values()):
        raise ValueError("Empty or nonfinite trajectory")
    if any(b["time"] < a["time"] for a, b in zip(rows, rows[1:])):
        raise ValueError("Unordered trajectory")
    return rows


def sample_at(rows: Sequence[dict[str, float]], time: float, name: str) -> float:
    for row in reversed(rows):
        if abs(row["time"] - time) <= 1e-7:
            return row[name]
    raise ValueError(f"Missing sample at {time}")


def coolcat_flux(
    n: int,
    temperature_a: float,
    temperature_b: float,
    *,
    use_exact_calibration: bool = True,
) -> float:
    dT2_ref = 300.0**2 - 77.0**2
    dT4_ref = 300.0**4 - 77.0**4
    if use_exact_calibration:
        a_cal = (77.0**2 - 4.2**2) / dT2_ref
        b_cal = (77.0**4 - 4.2**4) / dT4_ref
        conduction = 10.0 * (0.020 - b_cal) / (a_cal - b_cal)
        radiation = (1.00 - 0.55 - conduction * (1.0 / 10.0 - 1.0 / 40.0)) / (1.0 / 11.0 - 1.0 / 41.0)
        bypass = 1.00 - conduction / 10.0 - radiation / 11.0
    else:
        bypass, conduction, radiation = 0.391, 2.372, 4.091
    squared_temperature_term = (temperature_a**2 - temperature_b**2) / dT2_ref
    fourth_power_term = (temperature_a**4 - temperature_b**4) / dT4_ref
    return conduction / n * squared_temperature_term + (bypass + radiation / (n + 1)) * fourth_power_term


def clamp_reference(temperature: float, setpoint: float) -> tuple[float, float]:
    resistance = 1e6 if temperature >= setpoint else 1e-6
    return resistance, (temperature - setpoint) / resistance


def pt90_settled(rows: Sequence[dict[str, float]], *, start: float = 18000.0) -> bool:
    window = [row for row in rows if row["time"] >= start]
    return bool(
        window and window[0]["time"] <= start + 40 and window[-1]["time"] >= 20000
        and abs(rows[0]["T_load"] - 293.15) <= 1e-6
        and rows[0]["T_load"] - window[-1]["T_load"] > 200
        and all(abs(row["T_load"] - 80.9) <= 0.01
                and abs(row["T_coldHead"] - 80) <= 0.01
                and abs(row["Q_cooler"] - 90) <= 0.02
                and abs(row["abs_dTdt_load_K_per_min"]) <= 0.001 for row in window)
        and max(row["T_load"] for row in window) - min(row["T_load"] for row in window) <= 0.01
    )
