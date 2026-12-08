"""Helpers for embedding the Python reference-calculation code in HTML reports."""

from __future__ import annotations

import ast
import hashlib
import html as html_lib
import importlib.util
import sys
from pathlib import Path


_REPO_ROOT = Path(__file__).resolve().parents[2]
_COMPONENT_TESTS_DIR = _REPO_ROOT / "tools" / "component_tests"


def _component_name_from_report_name(report_name: str) -> str:
    stem = Path(report_name).stem
    if stem.lower().endswith("_test"):
        return stem[:-5]
    return stem


def find_test_script_for_report(report_name: str, caller_file: str | None = None) -> Path | None:
    if caller_file:
        caller_path = Path(caller_file)
        if caller_path.is_file():
            return caller_path

    component_name = _component_name_from_report_name(report_name)
    target_name = f"test_{component_name}.py".lower()

    candidates = sorted(_COMPONENT_TESTS_DIR.glob("test_*.py"))
    for path in candidates:
        if path.name.lower() == target_name:
            return path

    return None


def load_reference_code(report_name: str, caller_file: str | None = None) -> tuple[str, str]:
    path = find_test_script_for_report(report_name, caller_file=caller_file)
    if path is None:
        return "", ""

    try:
        return path.read_text(encoding="utf-8").strip(), str(path.relative_to(_REPO_ROOT))
    except (OSError, ValueError):
        try:
            return path.read_text(encoding="utf-8").strip(), str(path)
        except OSError:
            return "", ""


def build_reference_section_html(
    *,
    report_name: str,
    reference_summary: str = "",
    reference_code: str = "",
    caller_file: str | None = None,
    helper_modules: tuple[str, ...] = (),
) -> str:
    parts: list[str] = []

    summary = (reference_summary or "").strip()
    if summary:
        parts.append(f"<p>{html_lib.escape(summary, quote=False)}</p>")

    code = (reference_code or "").strip()
    source_label = ""
    if not code:
        code, source_label = load_reference_code(report_name, caller_file=caller_file)

    if code:
        details_html = ["<details>", "<summary>Python reference calculation code</summary>"]
        if source_label:
            details_html.append(f"<p><em>Source: {html_lib.escape(source_label, quote=False)}</em></p>")
        else:
            details_html.append("<p>Source: explicitly supplied reference snippet.</p>")
        digest = hashlib.sha256(code.encode("utf-8")).hexdigest()
        details_html.append(f"<p>Report-generation text snapshot SHA-256: {digest}</p>")
        details_html.append(f"<pre><code>{html_lib.escape(code, quote=False)}</code></pre>")
        details_html.append("</details>")
        parts.append("\n".join(details_html))

        dependency_code = code
        if caller_file:
            caller_path = Path(caller_file)
            if caller_path.is_file():
                dependency_code = caller_path.read_text(encoding="utf-8")
        seen: set[str] = set()
        pending = _imported_modules(dependency_code) | set(helper_modules)
        snapshots: list[str] = []
        while pending:
            module_name = sorted(pending)[0]
            pending.remove(module_name)
            if module_name in seen:
                continue
            seen.add(module_name)
            module = sys.modules.get(module_name)
            module_file = getattr(module, "__file__", None)
            if not module_file:
                continue
            path = Path(module_file).resolve()
            try:
                label = path.relative_to(_REPO_ROOT).as_posix()
                if path.suffix != ".py":
                    continue
                helper_code = path.read_text(encoding="utf-8")
            except (OSError, ValueError):
                continue
            pending.update(_imported_modules(helper_code, getattr(module, "__package__", "")) - seen)
            digest = hashlib.sha256(helper_code.encode("utf-8")).hexdigest()
            snapshots.append(
                "<details><summary>Imported helper implementation snapshot: "
                + html_lib.escape(label)
                + "</summary>"
                + f"<p>Report-generation text snapshot SHA-256: {digest}</p>"
                + f"<pre><code>{html_lib.escape(helper_code, quote=False)}</code></pre></details>"
            )
        if snapshots:
            parts.extend(snapshots)
        parts.append(
            "<p>Snapshots capture source files at report generation, not historical execution. "
            "Only the listed loaded project helpers are included; external dependencies and "
            "dynamic imports are not a complete environment snapshot.</p>"
        )

    return "\n".join(parts).strip()


def _imported_modules(code: str, package: str = "") -> set[str]:
    try:
        tree = ast.parse(code)
    except SyntaxError:
        return set()
    modules: set[str] = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            modules.update(alias.name for alias in node.names)
        elif isinstance(node, ast.ImportFrom):
            name = node.module or ""
            if node.level:
                if not package:
                    continue
                name = importlib.util.resolve_name("." * node.level + name, package)
            if name:
                modules.add(name)
                modules.update(f"{name}.{alias.name}" for alias in node.names)
    return modules


__all__ = [
    "build_reference_section_html",
    "find_test_script_for_report",
    "load_reference_code",
]
