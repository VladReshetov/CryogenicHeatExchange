"""Fix unit hints in Modelica parameter description strings.

Problem:
Some parameters are typed as SI units (m, m2) but use `displayUnit="mm"` or
`displayUnit="mm2"`. OMEdit then *displays* values in mm/mm2, while the
human-readable description string still says e.g. "width (m)".

This script updates ONLY the description string unit hint:
- if displayUnit="mm"  -> replace "(m)"  with "(mm)"
- if displayUnit="mm2" -> replace "(m2)" with "(mm2)"

It does not change Modelica types, values, or displayUnit attributes.
"""

from __future__ import annotations

import argparse
import pathlib
import re
from typing import Iterable


MM_RE = re.compile(
    r"(parameter\s+[^;\n]*?displayUnit\s*=\s*\"mm\"[^;\n]*?\")([^\"]*?)\(m\)([^\"]*?\")"
)

MM2_RE = re.compile(
    r"(parameter\s+[^;\n]*?displayUnit\s*=\s*\"mm2\"[^;\n]*?\")([^\"]*?)\(m2\)([^\"]*?\")"
)


def iter_modelica_files(root: pathlib.Path) -> Iterable[pathlib.Path]:
    yield from root.rglob("*.mo")


def process_file(path: pathlib.Path) -> bool:
    original = path.read_text(encoding="utf-8")
    updated = original

    updated = MM2_RE.sub(r"\1\2(mm2)\3", updated)
    updated = MM_RE.sub(r"\1\2(mm)\3", updated)

    if updated == original:
        return False

    path.write_text(updated, encoding="utf-8")
    return True


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--root",
        default="CryogenicHeatExchange",
        help="Root folder to scan (default: CryogenicHeatExchange)",
    )
    args = parser.parse_args()

    root = pathlib.Path(args.root)
    if not root.exists():
        raise SystemExit(f"Root not found: {root}")

    changed_files: list[pathlib.Path] = []
    for p in iter_modelica_files(root):
        if process_file(p):
            changed_files.append(p)

    print(f"Updated {len(changed_files)} file(s)")
    for p in changed_files:
        print(f"- {p.as_posix()}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
