from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path
from unittest.mock import Mock, patch

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.path.insert(0, str(ROOT / "tools"))

import run_component_tests
from modelica_reviewer import omc


def test_timeout_bytes_decode_and_cases_continue(tmp_path):
    first = Mock()
    first.communicate.side_effect = [
        subprocess.TimeoutExpired("case", 1, output=b"partial\xff", stderr=b"failure\xfe"),
        subprocess.TimeoutExpired("case", 10),
    ]
    second = Mock(returncode=0)
    second.communicate.return_value = ("continued", "")
    cases = [Path("first.py"), Path("second.py")]
    with patch.object(run_component_tests.subprocess, "Popen", side_effect=[first, second]), patch.object(run_component_tests, "_attach_process_tree"), patch.object(run_component_tests, "_release_process_tree"), patch.object(omc, "_kill_process_tree") as kill:
        results = run_component_tests.run_suite(cases, 1, tmp_path)
    assert results[0].return_code == 124
    assert results[0].stdout == "partial\ufffd"
    assert "failure\ufffd" in results[0].stderr
    assert results[1].return_code == 0
    kill.assert_called_once_with(first)


def test_case_launch_failure_continues(tmp_path):
    process = Mock(returncode=0)
    process.communicate.return_value = ("success", "")
    with patch.object(run_component_tests.subprocess, "Popen", side_effect=[OSError("launch failed"), process]), patch.object(run_component_tests, "_attach_process_tree"), patch.object(run_component_tests, "_release_process_tree"):
        results = run_component_tests.run_suite([Path("first.py"), Path("second.py")], 1, tmp_path)
    assert [result.return_code for result in results] == [127, 0]


def test_windows_tree_termination_and_failed_taskkill_fallback():
    process = Mock(pid=123)
    process._modelica_job = None
    process.poll.return_value = None
    with patch.object(omc.os, "name", "nt"), patch.object(omc.subprocess, "run", return_value=Mock(returncode=1)) as taskkill:
        omc._kill_process_tree(process)
    assert taskkill.call_args.args[0] == ["taskkill", "/PID", "123", "/T", "/F"]
    assert taskkill.call_args.kwargs["timeout"] == 10
    process.kill.assert_called_once()


def test_posix_tree_kill_even_when_leader_has_exited():
    process = Mock(pid=123)
    process.poll.return_value = 0
    with patch.object(omc.os, "name", "posix"), patch.object(omc.os, "killpg", create=True) as killpg, patch.object(omc.signal, "SIGKILL", 9, create=True):
        omc._kill_process_tree(process)
    killpg.assert_called_once_with(123, 9)


@pytest.mark.parametrize("parent_exits", [False, True])
def test_timeout_terminates_real_descendant_and_continues(tmp_path, parent_exits):
    first = tmp_path / "first.py"
    second = tmp_path / "second.py"
    first.write_text(
        "import subprocess, sys, time\n"
        "child = subprocess.Popen([sys.executable, '-c', 'import time; time.sleep(30)'])\n"
        "print(child.pid, flush=True)\n"
        + ("" if parent_exits else "time.sleep(30)\n"),
        encoding="utf-8",
    )
    second.write_text("print('continued')\n", encoding="utf-8")
    results = run_component_tests.run_suite([first, second], 2, tmp_path)
    assert results[0].return_code == 124
    assert results[1].return_code == 0
    pid = int(results[0].stdout.strip())
    if os.name == "nt":
        import ctypes
        from ctypes import wintypes

        kernel = ctypes.WinDLL("kernel32", use_last_error=True)
        kernel.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
        kernel.OpenProcess.restype = wintypes.HANDLE
        kernel.GetExitCodeProcess.argtypes = [wintypes.HANDLE, ctypes.POINTER(wintypes.DWORD)]
        kernel.CloseHandle.argtypes = [wintypes.HANDLE]
        handle = kernel.OpenProcess(0x1000, False, pid)
        if handle:
            code = wintypes.DWORD()
            try:
                assert kernel.GetExitCodeProcess(handle, ctypes.byref(code))
                assert code.value != 259
            finally:
                kernel.CloseHandle(handle)
    else:
        try:
            os.kill(pid, 0)
        except ProcessLookupError:
            return
        status = Path(f"/proc/{pid}/stat")
        if status.is_file():
            assert status.read_text().split()[2] == "Z"
        else:
            pytest.fail("Descendant is still alive after timeout.")
