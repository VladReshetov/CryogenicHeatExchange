from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, Iterable, List


ROOT = Path(__file__).resolve().parents[1]
SCRIPTS_DIR = ROOT / "tools" / "component_tests"
REPORTS_DIR = ROOT / "CryogenicHeatExchange" / "tests" / "reports"
PACKAGE_ORDER = ROOT / "CryogenicHeatExchange" / "tests" / "package.order"
sys.path.insert(0, str(ROOT / "src"))

from modelica_reviewer.omc import _attach_process_tree, _communicate_after_timeout, _kill_process_tree, _release_process_tree


@dataclass(frozen=True)
class CaseResult:
    script: Path
    return_code: int
    stdout: str
    stderr: str


def _discover_cases() -> List[Path]:
    scripts = sorted(SCRIPTS_DIR.glob("test_*.py"), key=lambda path: path.name.lower())
    expected = [
        line.strip()
        for line in PACKAGE_ORDER.read_text(encoding="utf-8-sig").splitlines()
        if line.strip()
    ]
    script_names = {path.stem.removeprefix("test_").lower() for path in scripts}
    expected_names = {
        (name[:-5] if name.lower().endswith("_test") else name).lower()
        for name in expected
    }
    if not scripts:
        raise RuntimeError("No component test scripts were discovered.")
    missing = sorted(expected_names - script_names)
    extra = sorted(script_names - expected_names)
    if missing or extra or len(scripts) != len(expected):
        raise RuntimeError(
            f"Component suite mapping mismatch: expected={len(expected)}, "
            f"scripts={len(scripts)}, missing={missing}, extra={extra}"
        )
    return scripts


def _report_snapshot(reports_dir: Path) -> Dict[str, bytes]:
    if not reports_dir.is_dir():
        return {}
    return {path.name: path.read_bytes() for path in reports_dir.glob("*.html")}


def _changed_reports(before: Dict[str, bytes], reports_dir: Path) -> Dict[str, bytes]:
    changed: Dict[str, bytes] = {}
    for path in reports_dir.glob("*.html"):
        content = path.read_bytes()
        if before.get(path.name) != content:
            changed[path.name] = content
    return changed


def _write_reports(output_dir: Path, reports: Dict[str, bytes]) -> None:
    output_dir.mkdir(parents=True, exist_ok=True)
    for name, content in reports.items():
        (output_dir / name).write_bytes(content)


def run_suite(cases: Iterable[Path], timeout: int, modelica_dir: Path) -> List[CaseResult]:
    if timeout <= 0:
        raise ValueError("Component timeout must be positive.")
    results: List[CaseResult] = []
    environment = os.environ.copy()
    environment["PYTHONIOENCODING"] = "utf-8"
    environment["MODEL_REVIEWER_MODELICA_DIR"] = str(modelica_dir)
    for script in cases:
        process = None
        try:
            process = subprocess.Popen(
                [sys.executable, str(script)],
                cwd=ROOT,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                text=True,
                encoding="utf-8",
                errors="replace",
                creationflags=getattr(subprocess, "CREATE_NEW_PROCESS_GROUP", 0) if os.name == "nt" else 0,
                start_new_session=os.name != "nt",
                env=environment,
            )
            _attach_process_tree(process)
            stdout, stderr = process.communicate(timeout=timeout)
            result = CaseResult(script, process.returncode, stdout, stderr)
        except subprocess.TimeoutExpired as exc:
            stdout, stderr = _communicate_after_timeout(process, exc)
            result = CaseResult(
                script,
                124,
                stdout,
                stderr + f"\nTimed out after {timeout} seconds.",
            )
        except OSError as exc:
            if process is not None:
                _kill_process_tree(process)
            result = CaseResult(script, 127, "", str(exc))
        except KeyboardInterrupt:
            if process is not None:
                _kill_process_tree(process)
            raise
        finally:
            if process is not None:
                _release_process_tree(process)
        results.append(result)
        print(f"{'PASS' if result.return_code == 0 else 'FAIL'} {script.stem}")
    return results


def main(argv: List[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Run every registered component test.")
    parser.add_argument("--report-output-dir", type=Path)
    parser.add_argument("--timeout", type=int, default=300)
    args = parser.parse_args(argv)
    cases = _discover_cases()
    with tempfile.TemporaryDirectory(prefix="modelica-component-suite-") as directory:
        isolated_modelica_dir = Path(directory, "CryogenicHeatExchange")
        shutil.copytree(ROOT / "CryogenicHeatExchange", isolated_modelica_dir)
        isolated_reports_dir = isolated_modelica_dir / "tests" / "reports"
        before = _report_snapshot(isolated_reports_dir)
        results = run_suite(cases, args.timeout, isolated_modelica_dir)
        changed = _changed_reports(before, isolated_reports_dir)
        if args.report_output_dir is not None:
            _write_reports(args.report_output_dir.resolve(), changed)

    failures = [result for result in results if result.return_code != 0]
    for result in failures:
        print(f"\n--- {result.script.name} ---", file=sys.stderr)
        print(result.stdout, file=sys.stderr)
        print(result.stderr, file=sys.stderr)
    print(f"Executed {len(results)} cases: {len(results) - len(failures)} passed, {len(failures)} failed.")
    return 1 if failures or not results else 0


if __name__ == "__main__":
    raise SystemExit(main())
