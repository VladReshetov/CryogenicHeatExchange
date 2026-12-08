"""Normalize archived/generated HTML component-test reports.

This module centralizes report post-processing so both one-off maintenance scripts
and regular component tests can enforce the same HTML structure.
"""

from __future__ import annotations

import html as html_lib
import re
from pathlib import Path

from modelica_reviewer.report_metadata import get_report_metadata
from modelica_reviewer.omc import _omc_output_has_fatal_error


_STATUS_LINE_RE = re.compile(
    r"(<p>Status:\s*<span[^>]*>[^<]*</span></p>\s*)",
    flags=re.IGNORECASE,
)
_GENERATED_LINE_RE = re.compile(
    r"(<p>Generated:\s*[^<]*</p>\s*)",
    flags=re.IGNORECASE,
)
_STRAY_GROUP_REF_LINE_RE = re.compile(r"^\s*\\1\s*$\n?", flags=re.MULTILINE)
_OUT_OF_TOL_RE = re.compile(r">\s*OUT OF TOL\s*<", flags=re.IGNORECASE)

_TEST_DESCRIPTION_BLOCK_RE = re.compile(
    r"(<h2>\s*Test Description\s*</h2>\s*<p>)(.*?)(</p>)",
    flags=re.IGNORECASE | re.DOTALL,
)
_REFERENCE_SECTION_RE = re.compile(
    r"\s*<h2>\s*Reference\s*</h2>\s*.*?(?=\n\s*<h2\b|\s*</body>)",
    flags=re.IGNORECASE | re.DOTALL,
)
_LEGACY_MODEL_UNDER_TEST_RE = re.compile(
    r"\s*<h2>\s*Model Under Test\s*</h2>\s*<p>.*?</p>\s*",
    flags=re.IGNORECASE | re.DOTALL,
)
_TEST_SCENARIO_HEADING_RE = re.compile(r"<h2>\s*Test Scenario\s*</h2>", flags=re.IGNORECASE)
_TEST_PARAMETERS_HEADING_RE = re.compile(r"<h2>\s*Test Parameters\s*</h2>", flags=re.IGNORECASE)
_INPUT_TEST_PARAMETERS_HEADING_RE = re.compile(r"<h2>\s*Input Test Parameters\s*</h2>", flags=re.IGNORECASE)
_PARAMETERS_HEADER_PARAGRAPH_TO_TABLE_RE = re.compile(
    r"(<h2>\s*(?:Test Scenario|Test Parameters|Input Test Parameters)\s*</h2>)(\s*)(?:<p>.*?</p>\s*)+(<table\b[^>]*>)",
    flags=re.IGNORECASE | re.DOTALL,
)
_SECTION_HEADING_RE = re.compile(r"<h2>\s*(.*?)\s*</h2>", flags=re.IGNORECASE | re.DOTALL)
_PARAMETER_ROW_RE = re.compile(
    r"<tr>\s*<td>(?P<name>.*?)</td>\s*<td[^>]*>.*?</td>\s*</tr>",
    flags=re.IGNORECASE | re.DOTALL,
)


def _sanitize_html(text: str) -> str:
    return _STRAY_GROUP_REF_LINE_RE.sub("", text)


def _ensure_status_line(text: str) -> str:
    existing = _STATUS_LINE_RE.search(text)
    output_match = re.search(
        r"<h2>\s*OpenModelica Output(?:\s*\(tail\))?\s*</h2>\s*<pre[^>]*>(.*?)</pre>",
        text,
        flags=re.IGNORECASE | re.DOTALL,
    )
    output = html_lib.unescape(output_match.group(1)) if output_match else ""
    result_files = re.findall(r'resultFile\s*=\s*"([^"]*)"', output)
    comparison_match = re.search(
        r"<h2>\s*(?:Results )?Comparison[^<]*</h2>(.*?)(?=<h2\b|</body>)",
        text,
        flags=re.IGNORECASE | re.DOTALL,
    )
    comparison = comparison_match.group(1) if comparison_match else ""
    has_results = bool(re.search(r">\s*OK\s*<", comparison, flags=re.IGNORECASE))
    invalid = (
        not has_results
        or bool(_OUT_OF_TOL_RE.search(comparison))
        or bool(re.search(r">\s*[-+]?(?:nan|inf|infinity)\s*<", comparison, flags=re.IGNORECASE))
        or not result_files
        or any(not value.strip() for value in result_files)
        or _omc_output_has_fatal_error(output)
    )
    status_line = "<p>Status: <span class='status-unverified'>UNVERIFIED</span></p>\n"
    if existing:
        if invalid and re.search(r">\s*PASS\s*</span>", existing.group(0), flags=re.IGNORECASE):
            return text[:existing.start()] + status_line + text[existing.end():]
        return text

    updated, n = _GENERATED_LINE_RE.subn(r"\1" + status_line, text, count=1)
    if n == 1:
        return updated

    updated, n = re.subn(
        r"(<h1>.*?</h1>\s*)",
        r"\1" + status_line,
        text,
        count=1,
        flags=re.IGNORECASE | re.DOTALL,
    )
    if n != 1:
        raise RuntimeError("Could not insert Status line (no Generated or <h1> tag found).")
    return updated


def _upsert_test_description(text: str, *, description: str) -> str:
    text = _sanitize_html(text)
    text = _ensure_status_line(text)
    description_escaped = html_lib.escape((description or "").strip(), quote=False)
    if not description_escaped:
        return text

    def _replace_block(m: re.Match[str]) -> str:
        return f"{m.group(1)}{description_escaped}{m.group(3)}"

    if _TEST_DESCRIPTION_BLOCK_RE.search(text):
        return _TEST_DESCRIPTION_BLOCK_RE.sub(_replace_block, text, count=1)

    block = "\n  <h2>Test Description</h2>\n" f"  <p>{description_escaped}</p>\n"
    updated, n = _STATUS_LINE_RE.subn(r"\1" + block + "\n", text, count=1)
    if n != 1:
        raise RuntimeError("Could not find Status line to insert description.")
    return updated


def _upsert_reference(text: str, *, report_name: str, reference: str) -> str:
    return text


def _rename_test_scenario_to_test_parameters(text: str) -> str:
    text = _sanitize_html(text)
    if _INPUT_TEST_PARAMETERS_HEADING_RE.search(text):
        return text
    text = _TEST_PARAMETERS_HEADING_RE.sub("<h2>Input Test Parameters</h2>", text)
    return _TEST_SCENARIO_HEADING_RE.sub("<h2>Input Test Parameters</h2>", text)


def _strip_test_parameters_paragraph(text: str) -> str:
    text = _sanitize_html(text)

    def _repl(m: re.Match[str]) -> str:
        header = m.group(1)
        ws = m.group(2) or "\n  "
        table_tag = m.group(3)
        return f"{header}{ws}{table_tag}"

    updated, _ = _PARAMETERS_HEADER_PARAGRAPH_TO_TABLE_RE.subn(_repl, text)
    return updated


def _remove_legacy_sections(text: str) -> str:
    return _LEGACY_MODEL_UNDER_TEST_RE.sub("\n", text)


def _normalize_comparison_headers(text: str) -> str:
    text = re.sub(
        r"<h2>\s*Comparison\s*\(.*?\)\s*</h2>",
        "<h2>Results Comparison (Python reference vs OpenModelica)</h2>",
        text,
        count=1,
        flags=re.IGNORECASE | re.DOTALL,
    )
    text = re.sub(r"<th>\s*Analytic\s*</th>", "<th>Reference</th>", text, flags=re.IGNORECASE)
    text = re.sub(r"<th>\s*Python\s*</th>", "<th>Reference</th>", text, flags=re.IGNORECASE)
    text = re.sub(r"<th>\s*Simulation\s*</th>", "<th>OpenModelica</th>", text, flags=re.IGNORECASE)
    return text


def _remove_non_input_parameter_rows(text: str) -> str:
    text = _sanitize_html(text)
    match = re.search(
        r"(<h2>\s*Input Test Parameters\s*</h2>\s*<table\b[^>]*>.*?<tbody>)(.*?)(</tbody>\s*</table>)",
        text,
        flags=re.IGNORECASE | re.DOTALL,
    )
    if not match:
        return text

    def _keep_row(m: re.Match[str]) -> str:
        name = html_lib.unescape(re.sub(r"<.*?>", "", m.group("name"))).strip().lower()
        if "tol" in name or "tolerance" in name or "_ref" in name or "reference" in name or name.startswith("ref "):
            return ""
        return m.group(0)

    body = _PARAMETER_ROW_RE.sub(_keep_row, match.group(2))
    return text[: match.start(2)] + body + text[match.end(2) :]


def _iter_section_blocks(body: str) -> list[tuple[str, str]]:
    matches = list(_SECTION_HEADING_RE.finditer(body))
    blocks: list[tuple[str, str]] = []
    for i, m in enumerate(matches):
        start = m.start()
        end = matches[i + 1].start() if i + 1 < len(matches) else len(body)
        title = re.sub(r"\s+", " ", m.group(1)).strip().lower()
        block = body[start:end].strip()
        blocks.append((title, block))
    return blocks


def _reorder_sections(text: str) -> str:
    body_match = re.search(r"(<body>)(.*?)(</body>)", text, flags=re.IGNORECASE | re.DOTALL)
    if not body_match:
        return text

    body = body_match.group(2)
    header_match = re.search(
        r"^\s*(<h1>.*?</h1>\s*<p>Generated:.*?</p>\s*<p>Status:.*?</p>)",
        body,
        flags=re.IGNORECASE | re.DOTALL,
    )
    if not header_match:
        return text

    header = header_match.group(1).strip()
    classified: dict[str, list[str]] = {
        "test_description": [],
        "mathematical_model": [],
        "reference": [],
        "test_parameters": [],
        "comparison": [],
        "omc": [],
        "extra": [],
    }

    for title, block in _iter_section_blocks(body):
        if title == "test description":
            classified["test_description"].append(block)
        elif title == "mathematical model":
            classified["mathematical_model"].append(block)
        elif title == "reference":
            classified["reference"].append(block)
        elif title in {"test parameters", "input test parameters"}:
            classified["test_parameters"].append(block)
        elif title.startswith("comparison") or title.startswith("results comparison"):
            classified["comparison"].append(block)
        elif title == "openmodelica output (tail)":
            classified["omc"].append(block)
        else:
            classified["extra"].append(block)

    ordered = [header]
    for key in ["test_description", "mathematical_model", "reference"]:
        if classified[key]:
            ordered.append(classified[key][0])
    ordered.extend(classified["extra"])
    for key in ["test_parameters", "comparison", "omc"]:
        if classified[key]:
            ordered.append(classified[key][0])

    new_body = "\n\n  ".join(s.strip() for s in ordered if s.strip())
    return text[: body_match.start(2)] + "\n  " + new_body + "\n" + text[body_match.end(2) :]


def normalize_report_text(text: str, report_name: str) -> str:
    metadata = get_report_metadata(report_name)
    updated = _ensure_status_line(text)
    if metadata is not None and not _TEST_DESCRIPTION_BLOCK_RE.search(updated):
        updated = _upsert_test_description(updated, description=metadata.description)
    updated = _rename_test_scenario_to_test_parameters(updated)
    updated = _normalize_comparison_headers(updated)
    return updated


def normalize_report_file(path: str | Path) -> bool:
    p = Path(path)
    original = p.read_text(encoding="utf-8")
    updated = normalize_report_text(original, p.name)
    if updated != original:
        p.write_text(updated, encoding="utf-8")
        return True
    return False


def normalize_reports_dir(reports_dir: str | Path) -> int:
    reports_path = Path(reports_dir)
    if not reports_path.is_dir():
        return 0

    updated = 0
    for path in sorted(reports_path.glob("*.html")):
        if normalize_report_file(path):
            updated += 1
    return updated


__all__ = [
    "normalize_report_text",
    "normalize_report_file",
    "normalize_reports_dir",
]
