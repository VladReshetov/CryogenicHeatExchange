"""Cleanup utilities for OpenModelica-generated artifacts.

OpenModelica simulations generate a large number of compilation artifacts
(*.c, *.o, *.exe, *_res.mat, etc.) in the current working directory.

For this repository we want the Modelica library directory to remain clean after
tests, so this module provides a best-effort cleanup that targets common OMC
outputs while avoiding source files (e.g. *.mo).
"""

from __future__ import annotations

import fnmatch
import os
import shutil
from dataclasses import dataclass
from typing import List, Sequence


@dataclass(frozen=True)
class CleanupResult:
    deleted_files: List[str]
    deleted_dirs: List[str]


_DELETE_FILE_PATTERNS: Sequence[str] = (
    # Result files
    "*_res.mat",
    "*_res.csv",
    "*_info.json",
    "*_init.xml",
    "*_JacA.bin",
    # Jacobian dumps (solver debugging / caching)
    "*_Jac*.bin",
    # Generated build scripts / metadata
    "*.makefile",
    "*_makefile",
    "*.libs",
    "*.o",
    "*.obj",
)

_DELETE_DIR_PATTERNS: Sequence[str] = (
    "*_build",
)


def _matches_any(name: str, patterns: Sequence[str]) -> bool:
    return any(fnmatch.fnmatch(name, pat) for pat in patterns)


def clean_openmodelica_artifacts(
    modelica_dir: str,
    *,
    recursive: bool = True,
    dry_run: bool = False,
) -> CleanupResult:
    """Delete common OpenModelica-generated build artifacts under ``modelica_dir``.

    This is a best-effort cleanup. If a file cannot be deleted (e.g. locked),
    it is skipped.
    """

    deleted_files: List[str] = []
    deleted_dirs: List[str] = []

    if not modelica_dir or not os.path.isdir(modelica_dir):
        return CleanupResult(deleted_files=deleted_files, deleted_dirs=deleted_dirs)

    # Directories first (walk bottom-up so we can remove empty dirs cleanly)
    if recursive:
        for root, dirs, files in os.walk(modelica_dir, topdown=False):
            # Skip our own report outputs; they are part of the test deliverables.
            # (This also avoids accidentally deleting anything under tests/reports.)
            rel_root = os.path.relpath(root, modelica_dir)
            if rel_root.replace("\\", "/").startswith("tests/reports"):
                continue

            for d in list(dirs):
                if _matches_any(d, _DELETE_DIR_PATTERNS):
                    full = os.path.join(root, d)
                    if dry_run:
                        deleted_dirs.append(full)
                        continue
                    try:
                        shutil.rmtree(full)
                        deleted_dirs.append(full)
                    except OSError:
                        pass

            for f in files:
                if _matches_any(f, _DELETE_FILE_PATTERNS):
                    full = os.path.join(root, f)
                    # Never delete Modelica sources even if patterns would match.
                    if full.lower().endswith(".mo"):
                        continue
                    if dry_run:
                        deleted_files.append(full)
                        continue
                    try:
                        os.remove(full)
                        deleted_files.append(full)
                    except OSError:
                        pass
    else:
        for name in os.listdir(modelica_dir):
            full = os.path.join(modelica_dir, name)
            if os.path.isdir(full) and _matches_any(name, _DELETE_DIR_PATTERNS):
                if dry_run:
                    deleted_dirs.append(full)
                    continue
                try:
                    shutil.rmtree(full)
                    deleted_dirs.append(full)
                except OSError:
                    pass
            if os.path.isfile(full) and _matches_any(name, _DELETE_FILE_PATTERNS):
                if full.lower().endswith(".mo"):
                    continue
                if dry_run:
                    deleted_files.append(full)
                    continue
                try:
                    os.remove(full)
                    deleted_files.append(full)
                except OSError:
                    pass

    return CleanupResult(deleted_files=deleted_files, deleted_dirs=deleted_dirs)


__all__ = ["CleanupResult", "clean_openmodelica_artifacts"]
