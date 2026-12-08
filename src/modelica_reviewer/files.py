"""File and package utilities for the Modelica reviewer."""

from __future__ import annotations

import logging
import os
import re
from typing import List, Optional, Tuple


logger = logging.getLogger(__name__)


def get_package_info(directory: str) -> Tuple[str, str]:
    """Extract package name and structure from ``package.mo``.

    Returns ``(package_name, package_path)``. Empty strings are returned if
    the package file is missing or cannot be parsed.
    """

    package_file = os.path.join(directory, "package.mo")
    if not os.path.exists(package_file):
        return "", ""

    try:
        with open(package_file, "r", encoding="utf-8", errors="ignore") as f:
            content = f.read()

        # Extract package name from "package PackageName" declaration
        match = re.search(r"package\s+(\w+)", content)
        if match:
            return match.group(1), package_file
    except Exception as e:  # pylint: disable=broad-except
        logger.error("Error reading package.mo: %s", e)

    return "", ""


def find_modelica_files(directory: str) -> List[str]:
    """Walk the given directory and find all ``.mo`` files except ``package.mo``.

    Test directories (named ``tests``) are skipped so that auto-generated
    tests are not treated as models under review.
    """

    if not os.path.exists(directory):
        logger.warning("Directory %s does not exist.", directory)
        return []

    modelica_files: List[str] = []
    for root, dirs, files in os.walk(directory):
        # Do not treat tests as “models under review”.
        # This prevents runaway creation/review of auto-generated tests.
        dirs[:] = [d for d in dirs if d.lower() != "tests"]
        for file in files:
            if file.endswith(".mo") and file.lower() != "package.mo":
                modelica_files.append(os.path.join(root, file))
    return sorted(modelica_files)


def safe_file_read(file_path: str, *, missing_ok: bool = False) -> Optional[str]:
    """Safely read a text file.

    If ``missing_ok=True`` and the file does not exist, returns ``None``
    without logging an error.
    """

    try:
        with open(file_path, "r", encoding="utf-8", errors="ignore") as f:
            return f.read()
    except FileNotFoundError as e:
        if missing_ok:
            return None
        logger.error("Error reading file %s: %s", file_path, e)
        return None
    except IOError as e:  # pragma: no cover - filesystem issues
        logger.error("Error reading file %s: %s", file_path, e)
        return None


def safe_file_write(file_path: str, content: str) -> bool:
    """Safely write content to a file with backup and error handling."""

    backup_path = f"{file_path}.backup"

    try:
        # Create backup of original file if it exists
        if os.path.exists(file_path):
            with open(file_path, "r", encoding="utf-8", errors="ignore") as f:
                original_content = f.read()
            with open(backup_path, "w", encoding="utf-8") as f:
                f.write(original_content)

        # Write new content
        with open(file_path, "w", encoding="utf-8") as f:
            f.write(content)

        return True

    except IOError as e:  # pragma: no cover - filesystem issues
        logger.error("Error writing to file %s: %s", file_path, e)
        # Restore from backup if write failed
        if os.path.exists(backup_path):
            try:
                with open(backup_path, "r", encoding="utf-8", errors="ignore") as f:
                    backup_content = f.read()
                with open(file_path, "w", encoding="utf-8") as f:
                    f.write(backup_content)
                logger.info("Restored from backup.")
            except IOError:
                logger.error("Failed to restore from backup.")
        return False


__all__ = [
    "get_package_info",
    "find_modelica_files",
    "safe_file_read",
    "safe_file_write",
]
