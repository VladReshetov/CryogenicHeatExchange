"""Helpers to read OpenModelica CSV result files.

This module is intentionally small and dependency-free so component-specific
Python test scripts can parse key variables from ``simulate(..., outputFormat=\"csv\")``
results.
"""

from __future__ import annotations

import csv
import math
import os
from dataclasses import dataclass
from typing import Dict, List, Sequence


def _detect_csv_delimiter(sample_line: str) -> str:
    """Detect the delimiter used by OpenModelica CSV result files."""

    if not sample_line:
        return ","
    # Common OpenModelica separators are comma or semicolon.
    if ";" in sample_line and "," not in sample_line:
        return ";"
    return ","


@dataclass(frozen=True)
class CsvFinalValues:
    """Parsed final values from a result CSV."""

    csv_path: str
    values: Dict[str, float]
    header: List[str]
    final_time: float


def _column_index(header: Sequence[str], name: str) -> int:
    exact = [index for index, column in enumerate(header) if column == name]
    if len(exact) == 1:
        return exact[0]
    if len(exact) > 1:
        raise ValueError(f"Result CSV has duplicate exact columns for '{name}'.")

    suffix = [
        index for index, column in enumerate(header) if column.endswith("." + name)
    ]
    if len(suffix) == 1:
        return suffix[0]
    if len(suffix) > 1:
        candidates = [header[index] for index in suffix]
        raise ValueError(
            f"Ambiguous suffix match for '{name}' in result CSV: {candidates}"
        )
    raise ValueError(f"Could not find column for '{name}' in result CSV header.")


def _finite_float(cell: str, name: str, csv_path: str) -> float:
    text = (cell or "").strip().strip('"')
    try:
        value = float(text)
    except ValueError as exc:
        raise ValueError(
            f"Non-numeric value for '{name}' in {csv_path}: '{text}'"
        ) from exc
    if not math.isfinite(value):
        raise ValueError(f"Non-finite value for '{name}' in {csv_path}: {value}")
    return value


def parse_final_values(
    csv_path: str,
    variable_names: Sequence[str],
) -> CsvFinalValues:
    """Parse the final-row values for ``variable_names`` from an OpenModelica CSV.

    ``variable_names`` are matched either by exact header name or by suffix match
    (e.g. ``MyModel.Q`` in the CSV header will match requested name ``Q``).

    Raises ``FileNotFoundError`` / ``ValueError`` on failures.
    """

    if not os.path.exists(csv_path):
        raise FileNotFoundError(f"Result CSV not found: {csv_path}")

    names = [n.strip() for n in variable_names]
    if not names:
        raise ValueError("No variable names provided.")

    with open(csv_path, "r", encoding="utf-8", errors="ignore") as f:
        first_line = f.readline()
        if not first_line:
            raise ValueError(f"Result CSV is empty: {csv_path}")

        delimiter = _detect_csv_delimiter(first_line)
        f.seek(0)

        reader = csv.reader(f, delimiter=delimiter)
        header = next(reader, None)
        if not header:
            raise ValueError(f"Result CSV missing header row: {csv_path}")

        header_norm = [h.strip().strip('"') for h in header]

        col_idx: Dict[str, int] = {}
        for name in names:
            try:
                col_idx[name] = _column_index(header_norm, name)
            except ValueError as exc:
                raise ValueError(
                    f"{exc} First columns: {header_norm[:50]}"
                    f"{'...' if len(header_norm) > 50 else ''}"
                ) from exc

        time_idx = _column_index(header_norm, "time")

        last_row: List[str] | None = None
        for row in reader:
            if not row or not any(cell.strip() for cell in row):
                continue
            if len(row) != len(header_norm):
                raise ValueError(
                    f"Malformed or truncated terminal data in {csv_path}: "
                    f"expected {len(header_norm)} columns, got {len(row)}"
                )
            last_row = row

        if last_row is None:
            raise ValueError(f"No data rows found in result CSV: {csv_path}")

        out: Dict[str, float] = {}
        for name, idx in col_idx.items():
            out[name] = _finite_float(last_row[idx], name, csv_path)

        return CsvFinalValues(
            csv_path=csv_path,
            values=out,
            header=header_norm,
            final_time=_finite_float(last_row[time_idx], "time", csv_path),
        )


__all__ = ["CsvFinalValues", "parse_final_values"]
