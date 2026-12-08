"""Patch generated HTML test reports in-place.

This repo keeps archived HTML reports under:
  CryogenicHeatExchange/tests/reports/*.html

This script iterates through the reports one-by-one and enforces:

1) No duplicated **Test Description** / physical-setup paragraphs.
   - Each report should have exactly one "Test Description" section.
   - If the exact same paragraph appears elsewhere, duplicates are removed.

2) MathJax + LaTeX rendering fixes:
   - Fix MathJax inline delimiter config so that "\\( ... \\)" works.
   - Fix over-escaped TeX commands inside math blocks (e.g. "\\\\frac" -> "\\frac").

Run:
  python tools/patch_html_reports.py

Optional:
  python tools/patch_html_reports.py --check

The --check mode does not modify files and exits with code 2 if any issues are found.
"""

from __future__ import annotations

import argparse
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable, List


REPO_ROOT = Path(__file__).resolve().parents[1]
REPORTS_DIR = REPO_ROOT / "CryogenicHeatExchange" / "tests" / "reports"


_MATHJAX_INLINE_BAD = "inlineMath: [['$','$'], ['\\(','\\)']]"  # what we currently have (renders as '(' ')')
_MATHJAX_INLINE_GOOD = "inlineMath: [['$','$'], ['\\\\(','\\\\)']]"  # JS string literal for \( \)


_TEST_DESCRIPTION_BLOCK_RE = re.compile(
    r"(<h2>\s*Test Description\s*</h2>\s*<p>)(.*?)(</p>)",
    flags=re.IGNORECASE | re.DOTALL,
)


# Display math blocks: \[ ... \]
_DISPLAY_MATH_RE = re.compile(r"\\\[(.*?)\\\]", flags=re.DOTALL)

# Inline math blocks: \( ... \)
_INLINE_MATH_RE = re.compile(r"\\\((.*?)\\\)", flags=re.DOTALL)


def _fix_over_escaped_tex(tex: str) -> str:
    """Fix common over-escaping that breaks MathJax.

    The most common failure mode in this repo is that TeX commands were written with
    *two* leading backslashes (e.g. "\\\\frac") in Python raw-strings, which
    makes it into HTML as "\\\\frac". MathJax interprets "\\\\" as a
    newline and then sees "frac" as plain letters.
    """

    # Replace double-backslash *before a TeX command or spacing escape* with single.
    # - Letters: \frac, \sigma, \left, ...
    # - Spacing: \, \; \, etc
    # - Space command: "\ "
    return re.sub(r"\\\\(?=[A-Za-z,;:!\s])", r"\\", tex)


def _dedupe_test_description(html: str) -> tuple[str, List[str]]:
    """Ensure the physical-setup description paragraph is not duplicated."""

    notes: List[str] = []

    matches = list(_TEST_DESCRIPTION_BLOCK_RE.finditer(html))
    if not matches:
        notes.append("missing_test_description")
        return html, notes

    if len(matches) > 1:
        # Keep the first one; remove the rest.
        notes.append(f"multiple_test_description_blocks={len(matches)}")
        first = matches[0]
        kept = html[: first.end()]
        # Remove other blocks.
        rest = html[first.end() :]
        rest = _TEST_DESCRIPTION_BLOCK_RE.sub("", rest)
        html = kept + rest
        # Recompute matches / description text.
        matches = list(_TEST_DESCRIPTION_BLOCK_RE.finditer(html))

    # Extract exact paragraph HTML (inner content), not including tags.
    desc_inner = matches[0].group(2)
    desc_inner_stripped = desc_inner.strip()
    if not desc_inner_stripped:
        notes.append("empty_test_description")
        return html, notes

    # Remove any duplicate paragraph occurrences elsewhere.
    # Most likely duplication form is another <p>...same text...</p>.
    desc_paragraph_html = f"<p>{desc_inner_stripped}</p>"

    start, end = matches[0].span()
    before = html[:start]
    block = html[start:end]
    after = html[end:]

    count_after = after.count(desc_paragraph_html)
    count_before = before.count(desc_paragraph_html)
    dup_count = count_before + count_after
    if dup_count:
        notes.append(f"removed_duplicate_description_paragraphs={dup_count}")
        before = before.replace(desc_paragraph_html, "")
        after = after.replace(desc_paragraph_html, "")
        html = before + block + after

    return html, notes


def _patch_mathjax_config(html: str) -> tuple[str, List[str]]:
    notes: List[str] = []
    if _MATHJAX_INLINE_BAD in html:
        html = html.replace(_MATHJAX_INLINE_BAD, _MATHJAX_INLINE_GOOD)
        notes.append("fixed_mathjax_inline_delims")
    return html, notes


def _patch_math_blocks(html: str) -> tuple[str, List[str]]:
    notes: List[str] = []

    def repl_display(m: re.Match[str]) -> str:
        inner = m.group(1)
        fixed = _fix_over_escaped_tex(inner)
        if fixed != inner:
            notes.append("fixed_display_math")
        return "\\[" + fixed + "\\]"

    def repl_inline(m: re.Match[str]) -> str:
        inner = m.group(1)
        fixed = _fix_over_escaped_tex(inner)
        if fixed != inner:
            notes.append("fixed_inline_math")
        return "\\(" + fixed + "\\)"

    html2 = _DISPLAY_MATH_RE.sub(repl_display, html)
    html3 = _INLINE_MATH_RE.sub(repl_inline, html2)
    return html3, notes


@dataclass(frozen=True)
class ReportResult:
    name: str
    changed: bool
    notes: List[str]


def _process_report(path: Path, *, check_only: bool) -> ReportResult:
    original = path.read_text(encoding="utf-8")
    html = original
    notes: List[str] = []

    html, n = _dedupe_test_description(html)
    notes.extend(n)
    html, n = _patch_mathjax_config(html)
    notes.extend(n)
    html, n = _patch_math_blocks(html)
    notes.extend(n)

    changed = html != original
    if changed and not check_only:
        path.write_text(html, encoding="utf-8")

    return ReportResult(path.name, changed, notes)


def main(argv: Iterable[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="Do not modify files; exit nonzero if any issues are found.")
    args = parser.parse_args(list(argv) if argv is not None else None)

    if not REPORTS_DIR.is_dir():
        raise SystemExit(f"Reports directory not found: {REPORTS_DIR}")

    report_paths = sorted(REPORTS_DIR.glob("*.html"))
    if not report_paths:
        print(f"No HTML reports found in: {REPORTS_DIR}")
        return 0

    results: List[ReportResult] = []
    for p in report_paths:
        r = _process_report(p, check_only=args.check)
        results.append(r)
        # One-by-one logging (requested)
        if r.notes:
            print(f"{r.name}: {';'.join(r.notes)}")
        else:
            print(f"{r.name}: OK")

    changed = sum(1 for r in results if r.changed)
    issues = sum(1 for r in results if r.notes)

    print("\nSummary:")
    print(f"  reports: {len(results)}")
    print(f"  changed: {changed}")
    print(f"  with_notes: {issues}")

    if args.check and issues:
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
