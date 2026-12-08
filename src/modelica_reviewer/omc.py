"""Helpers for strict, isolated OpenModelica compiler execution."""

from __future__ import annotations

import atexit
import logging
import os
import re
import shutil
import signal
import subprocess
import tempfile
import threading
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Iterator, List, Optional, Tuple

from . import config
from .result_csv import parse_final_values

logger = logging.getLogger(__name__)
_IDENTIFIER_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*(?:\.[A-Za-z_][A-Za-z0-9_]*)*$")
_RUN_DIRECTORIES: set[str] = set()


def _to_posix_path(path: str) -> str:
    return (path or "").replace("\\", "/")


def _mos_string(value: str) -> str:
    escaped = value.replace("\\", "\\\\").replace('"', '\\"')
    escaped = escaped.replace("\r", "\\r").replace("\n", "\\n").replace("\t", "\\t")
    return f'"{escaped}"'


def _validate_model_name(model_name: str) -> str:
    if not _IDENTIFIER_RE.fullmatch(model_name or ""):
        raise ValueError(f"Invalid qualified Modelica identifier: {model_name!r}")
    return model_name


def _sanitize_file_prefix(prefix: str, max_len: int = 120) -> str:
    safe = re.sub(r"[^A-Za-z0-9_]+", "_", (prefix or "").strip()).strip("_")
    return (safe or "run")[:max_len]


def find_omc_path() -> Optional[str]:
    override = os.getenv("MODEL_REVIEWER_OMC_PATH")
    if override:
        candidate = Path(override).expanduser()
        if candidate.is_file():
            return str(candidate.resolve())
        return None
    for path in config.POSSIBLE_OMC_PATHS:
        if path == "omc":
            resolved = shutil.which("omc")
            if resolved:
                return resolved
        elif os.path.isfile(path):
            return path
    return None


OMC_PATH = find_omc_path()


@dataclass(frozen=True)
class OmcProcessResult:
    command: Tuple[str, ...]
    cwd: str
    exit_code: Optional[int]
    timed_out: bool
    stdout: str
    stderr: str
    started_at: float
    ended_at: float

    @property
    def output(self) -> str:
        return self.stdout + self.stderr


@dataclass(frozen=True)
class OmcSimulationResult:
    result_file: str
    simulation_options: str
    messages: str
    expected_final_time: float


@dataclass(frozen=True)
class SimulationExecution:
    process: OmcProcessResult
    simulation: OmcSimulationResult
    run_directory: str
    csv_path: str
    start_timestamp: float
    actual_final_time: float

    @property
    def omc_output(self) -> str:
        return self.process.output

    def __iter__(self) -> Iterator[str]:
        yield self.omc_output
        yield self.csv_path

    def cleanup(self) -> None:
        _cleanup_run_directory(self.run_directory)

    def __enter__(self) -> "SimulationExecution":
        return self

    def __exit__(self, exc_type, exc_value, traceback) -> None:
        self.cleanup()


class OmcExecutionError(RuntimeError):
    def __init__(self, message: str, process: Optional[OmcProcessResult] = None):
        super().__init__(message)
        self.process = process


def _cleanup_run_directory(run_directory: str) -> None:
    _RUN_DIRECTORIES.discard(run_directory)
    shutil.rmtree(run_directory, ignore_errors=True)


def _cleanup_all_run_directories() -> None:
    for run_directory in tuple(_RUN_DIRECTORIES):
        _cleanup_run_directory(run_directory)


atexit.register(_cleanup_all_run_directories)


def _attach_process_tree(proc: subprocess.Popen[str]) -> None:
    if os.name != "nt":
        return
    import ctypes
    from ctypes import wintypes

    class BasicLimits(ctypes.Structure):
        _fields_ = [
            ("PerProcessUserTimeLimit", ctypes.c_int64),
            ("PerJobUserTimeLimit", ctypes.c_int64),
            ("LimitFlags", wintypes.DWORD),
            ("MinimumWorkingSetSize", ctypes.c_size_t),
            ("MaximumWorkingSetSize", ctypes.c_size_t),
            ("ActiveProcessLimit", wintypes.DWORD),
            ("Affinity", ctypes.c_size_t),
            ("PriorityClass", wintypes.DWORD),
            ("SchedulingClass", wintypes.DWORD),
        ]

    class IoCounters(ctypes.Structure):
        _fields_ = [(name, ctypes.c_uint64) for name in (
            "ReadOperationCount", "WriteOperationCount", "OtherOperationCount",
            "ReadTransferCount", "WriteTransferCount", "OtherTransferCount",
        )]

    class ExtendedLimits(ctypes.Structure):
        _fields_ = [
            ("BasicLimitInformation", BasicLimits), ("IoInfo", IoCounters),
            ("ProcessMemoryLimit", ctypes.c_size_t), ("JobMemoryLimit", ctypes.c_size_t),
            ("PeakProcessMemoryUsed", ctypes.c_size_t), ("PeakJobMemoryUsed", ctypes.c_size_t),
        ]

    kernel = ctypes.WinDLL("kernel32", use_last_error=True)
    kernel.CreateJobObjectW.argtypes = [ctypes.c_void_p, wintypes.LPCWSTR]
    kernel.CreateJobObjectW.restype = wintypes.HANDLE
    kernel.SetInformationJobObject.argtypes = [wintypes.HANDLE, ctypes.c_int, ctypes.c_void_p, wintypes.DWORD]
    kernel.AssignProcessToJobObject.argtypes = [wintypes.HANDLE, wintypes.HANDLE]
    kernel.CloseHandle.argtypes = [wintypes.HANDLE]
    job = kernel.CreateJobObjectW(None, None)
    if not job:
        raise ctypes.WinError(ctypes.get_last_error())
    limits = ExtendedLimits()
    limits.BasicLimitInformation.LimitFlags = 0x2000
    try:
        if not kernel.SetInformationJobObject(job, 9, ctypes.byref(limits), ctypes.sizeof(limits)):
            raise ctypes.WinError(ctypes.get_last_error())
        if not kernel.AssignProcessToJobObject(job, int(proc._handle)):
            raise ctypes.WinError(ctypes.get_last_error())
    except BaseException:
        kernel.CloseHandle(job)
        _kill_process_tree(proc)
        raise
    proc._modelica_job = job


def _release_process_tree(proc: subprocess.Popen[str]) -> None:
    job = getattr(proc, "_modelica_job", None)
    if os.name == "nt" and job:
        import ctypes
        from ctypes import wintypes

        kernel = ctypes.WinDLL("kernel32", use_last_error=True)
        kernel.CloseHandle.argtypes = [wintypes.HANDLE]
        kernel.CloseHandle(job)
        proc._modelica_job = None


def _kill_process_tree(proc: subprocess.Popen[str]) -> None:
    try:
        if os.name == "nt":
            if getattr(proc, "_modelica_job", None):
                _release_process_tree(proc)
                return
            killed = subprocess.run(
                ["taskkill", "/PID", str(proc.pid), "/T", "/F"],
                capture_output=True,
                text=True,
                check=False,
                timeout=10,
            )
            if killed.returncode != 0 and proc.poll() is None:
                proc.kill()
        else:
            os.killpg(proc.pid, signal.SIGKILL)
    except (OSError, subprocess.SubprocessError):
        try:
            proc.kill()
        except OSError:
            pass


def _decode_process_output(value: str | bytes | None) -> str:
    if isinstance(value, bytes):
        return value.decode("utf-8", errors="replace")
    return value or ""


def _communicate_after_timeout(
    proc: subprocess.Popen[str], exc: subprocess.TimeoutExpired
) -> Tuple[str, str]:
    _kill_process_tree(proc)
    try:
        stdout, stderr = proc.communicate(timeout=10)
    except (subprocess.SubprocessError, OSError) as drain_error:
        stdout = getattr(drain_error, "stdout", None) or exc.stdout
        stderr = getattr(drain_error, "stderr", None) or exc.stderr
        for stream in (proc.stdout, proc.stderr):
            if stream is not None:
                stream.close()
    return _decode_process_output(stdout), _decode_process_output(stderr)


def _execute_omc_script(
    script_content: str,
    timeout_seconds: int,
    run_directory: str,
) -> OmcProcessResult:
    started_at = time.time()
    if not OMC_PATH:
        return OmcProcessResult((), run_directory, None, False, "", "OpenModelica Compiler not found.", started_at, time.time())

    script_path = os.path.join(run_directory, "run.mos")
    with open(script_path, "w", encoding="utf-8", newline="\n") as script_file:
        script_file.write(script_content)

    command = (OMC_PATH, script_path)
    creationflags = getattr(subprocess, "CREATE_NEW_PROCESS_GROUP", 0) if os.name == "nt" else 0
    proc: Optional[subprocess.Popen[str]] = None
    heartbeat_stop = threading.Event()

    def heartbeat() -> None:
        while not heartbeat_stop.wait(config.OMC_HEARTBEAT_INTERVAL_S):
            logger.info(
                "OMC still running... elapsed=%ss (timeout=%ss)",
                int(time.time() - started_at),
                timeout_seconds,
            )

    heartbeat_thread: Optional[threading.Thread] = None
    try:
        proc = subprocess.Popen(
            command,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            cwd=run_directory,
            creationflags=creationflags,
            start_new_session=os.name != "nt",
        )
        _attach_process_tree(proc)
        if config.OMC_HEARTBEAT_INTERVAL_S > 0:
            heartbeat_thread = threading.Thread(target=heartbeat, daemon=True)
            heartbeat_thread.start()
        try:
            stdout, stderr = proc.communicate(timeout=timeout_seconds)
            return OmcProcessResult(command, run_directory, proc.returncode, False, stdout or "", stderr or "", started_at, time.time())
        except subprocess.TimeoutExpired as exc:
            stdout, stderr = _communicate_after_timeout(proc, exc)
            return OmcProcessResult(command, run_directory, proc.returncode, True, stdout or "", stderr or "", started_at, time.time())
    except OSError as exc:
        if proc is not None:
            _kill_process_tree(proc)
        return OmcProcessResult(command, run_directory, None, False, "", str(exc), started_at, time.time())
    except KeyboardInterrupt:
        if proc is not None:
            _kill_process_tree(proc)
        raise
    finally:
        if proc is not None:
            _release_process_tree(proc)
        heartbeat_stop.set()
        if heartbeat_thread is not None:
            heartbeat_thread.join(timeout=1)


def _run_omc_script(script_content: str, timeout_seconds: int) -> str:
    run_directory = tempfile.mkdtemp(prefix="modelica-reviewer-")
    try:
        result = _execute_omc_script(script_content, timeout_seconds, run_directory)
        if result.timed_out:
            return "Error: OMC timed out.\n" + result.output
        if result.exit_code is None:
            return "Error: " + result.stderr
        return result.output
    finally:
        shutil.rmtree(run_directory, ignore_errors=True)


def _absolute_load_file(path: str) -> str:
    candidate = Path(path)
    if not candidate.is_absolute():
        candidate = Path(config.MODELICA_DIR, candidate)
    candidate = candidate.resolve()
    if not candidate.is_file():
        raise FileNotFoundError(f"Modelica load file not found: {candidate}")
    return f"loadFile({_mos_string(_to_posix_path(str(candidate)))});\n"


def _package_load_script(extra_load_files: Optional[List[str]]) -> str:
    package_file = Path(config.MODELICA_DIR, "package.mo").resolve()
    loads = "".join(_absolute_load_file(path) for path in (extra_load_files or []))
    return f"loadModel(Modelica);\nloadFile({_mos_string(_to_posix_path(str(package_file)))});\n{loads}"


def _ensure_process_success(process: OmcProcessResult) -> None:
    if process.timed_out:
        raise OmcExecutionError("OpenModelica execution timed out.", process)
    if process.exit_code is None:
        raise OmcExecutionError("OpenModelica compiler is unavailable: " + process.stderr, process)
    if process.exit_code != 0:
        raise OmcExecutionError(
            f"OpenModelica exited with status {process.exit_code}.\n{process.output}",
            process,
        )
    if _omc_output_has_fatal_error(process.output):
        raise OmcExecutionError("OpenModelica reported a fatal diagnostic.\n" + process.output, process)


def _parse_simulation_result(output: str) -> OmcSimulationResult:
    result_match = re.search(r'resultFile\s*=\s*"([^"]*)"', output)
    options_match = re.search(r'simulationOptions\s*=\s*"([^"]*)"', output)
    messages_match = re.search(r'messages\s*=\s*"(.*?)"\s*,\s*timeFrontend', output, re.DOTALL)
    if not result_match or not options_match:
        raise OmcExecutionError("OpenModelica did not return a complete SimulationResult.\n" + output)
    result_file = result_match.group(1)
    if not result_file:
        raise OmcExecutionError("OpenModelica returned an empty simulation result file.\n" + output)

    options = options_match.group(1)
    stop_matches = re.findall(r"stopTime\s*=\s*([-+0-9.eE]+)", options)
    if not stop_matches:
        raise OmcExecutionError("SimulationResult does not declare stopTime.\n" + output)
    expected_final_time = float(stop_matches[-1])
    simflags_match = re.search(r"simflags\s*=\s*'([^']*)'", options)
    if simflags_match:
        overrides = re.findall(r"(?:^|,)stopTime=([-+0-9.eE]+)", simflags_match.group(1))
        if overrides:
            expected_final_time = float(overrides[-1])
    if not config.values_match(expected_final_time, expected_final_time, 0.0, 0.0):
        raise OmcExecutionError("SimulationResult stopTime must be finite.")
    return OmcSimulationResult(result_file, options, messages_match.group(1) if messages_match else "", expected_final_time)


def _simulation_script(
    model_name: str,
    extra_load_files: Optional[List[str]],
    prefix: str,
    simflags: Optional[str],
) -> str:
    model_name = _validate_model_name(model_name)
    simflags_arg = "" if not simflags else f", simflags={_mos_string(simflags)}"
    return (
        _package_load_script(extra_load_files)
        + f"simulate({model_name}, outputFormat=\"csv\", fileNamePrefix={_mos_string(prefix)}{simflags_arg});\n"
        + "getErrorString();\n"
    )


def simulate_modelica_model_by_name_csv(
    model_name: str,
    extra_load_files: Optional[List[str]] = None,
    file_name_prefix: Optional[str] = None,
    simflags: Optional[str] = None,
) -> SimulationExecution:
    prefix = _sanitize_file_prefix(file_name_prefix or model_name)
    run_directory = tempfile.mkdtemp(prefix=f"modelica-reviewer-{prefix}-")
    _RUN_DIRECTORIES.add(run_directory)
    try:
        process = _execute_omc_script(
            _simulation_script(model_name, extra_load_files, prefix, simflags),
            config.OMC_SIM_TIMEOUT_S,
            run_directory,
        )
        _ensure_process_success(process)
        simulation = _parse_simulation_result(process.output)
        csv_path = os.path.join(run_directory, f"{prefix}_res.csv")
        if not os.path.isfile(csv_path) or os.path.getsize(csv_path) == 0:
            raise OmcExecutionError(f"Fresh result CSV was not produced: {csv_path}", process)
        if os.path.getmtime(csv_path) + 1e-6 < process.started_at:
            raise OmcExecutionError(f"Result CSV predates this simulation: {csv_path}", process)
        parsed = parse_final_values(csv_path, ["time"])
        tolerance = max(1e-9, abs(simulation.expected_final_time) * 1e-7)
        if abs(parsed.final_time - simulation.expected_final_time) > tolerance:
            raise OmcExecutionError(
                f"Simulation stopped at {parsed.final_time}, expected {simulation.expected_final_time}.",
                process,
            )
        return SimulationExecution(
            process,
            simulation,
            run_directory,
            csv_path,
            process.started_at,
            parsed.final_time,
        )
    except Exception:
        _cleanup_run_directory(run_directory)
        raise


def check_modelica_model_by_name(model_name: str, extra_load_files: Optional[List[str]] = None) -> str:
    model_name = _validate_model_name(model_name)
    script = _package_load_script(extra_load_files) + f"checkModel({model_name});\ngetErrorString();\n"
    return _run_omc_script(script, config.OMC_CHECK_TIMEOUT_S)


def simulate_modelica_model_by_name(model_name: str, extra_load_files: Optional[List[str]] = None) -> str:
    execution = simulate_modelica_model_by_name_csv(model_name, extra_load_files)
    return execution.omc_output


def check_modelica_file(file_path: str, package_name: Optional[str] = None) -> str:
    path = Path(file_path).resolve()
    if not path.is_file():
        return f"Error: File {file_path} does not exist."
    base_name = _validate_model_name(path.stem)
    model_name = _validate_model_name(f"{package_name}.{base_name}" if package_name else base_name)
    script = f"loadFile({_mos_string(_to_posix_path(str(path)))});\ncheckModel({model_name});\ngetErrorString();\n"
    return _run_omc_script(script, config.OMC_CHECK_TIMEOUT_S)


def run_modelica_simulation(file_path: str, package_name: Optional[str] = None) -> str:
    path = Path(file_path).resolve()
    if not path.is_file():
        return f"Error: File {file_path} does not exist."
    base_name = _validate_model_name(path.stem)
    model_name = _validate_model_name(f"{package_name}.{base_name}" if package_name else base_name)
    script = f"loadFile({_mos_string(_to_posix_path(str(path)))});\nsimulate({model_name});\ngetErrorString();\n"
    return _run_omc_script(script, config.OMC_SIM_TIMEOUT_S)


def _omc_output_has_fatal_error(output: str) -> bool:
    if not output:
        return False
    return (
        any(marker in output for marker in ("[Syntax Error]", "[Error]", "Error:", "error:", "FAILED", "Failed", "failed"))
        or bool(re.search(r"\bLOG_\w+\s*\|\s*(?:error|fatal)\b|\bfatal error\b|\bERROR:", output, flags=re.IGNORECASE))
    )


def _omc_output_is_timeout(output: str) -> bool:
    return "Error: OMC timed out." in (output or "")


__all__ = [
    "OMC_PATH",
    "OmcExecutionError",
    "OmcProcessResult",
    "OmcSimulationResult",
    "SimulationExecution",
    "check_modelica_file",
    "run_modelica_simulation",
    "check_modelica_model_by_name",
    "simulate_modelica_model_by_name",
    "simulate_modelica_model_by_name_csv",
    "_omc_output_has_fatal_error",
    "_omc_output_is_timeout",
]
