from __future__ import annotations

import os
import sys
import tempfile
import threading
import unittest
from pathlib import Path
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))

from modelica_reviewer import omc


def _fake_simulator(prefix: str, final_time: float = 1.0, stop_time: float = 1.0, stale: bool = False) -> str:
    csv_name = f"{prefix}_res.csv"
    output = (
        "record SimulationResult\n"
        f'    resultFile = "{csv_name}",\n'
        f'    simulationOptions = "startTime = 0.0, stopTime = {stop_time}, outputFormat = \'csv\', simflags = \'\'",\n'
        '    messages = "The simulation finished successfully.",\n'
        "    timeFrontend = 0.0\n"
        "end SimulationResult;"
    )
    stale_line = f"os.utime({csv_name!r}, (1, 1))" if stale else ""
    return (
        "import os\n"
        f"open({csv_name!r}, 'w', encoding='utf-8').write('time,Q\\n0,0\\n{final_time},1\\n')\n"
        f"{stale_line}\n"
        f"print({output!r})\n"
    )


class OmcTests(unittest.TestCase):
    def test_modelica_string_escaping_and_identifier_validation(self) -> None:
        self.assertEqual(omc._mos_string('a"b\\c\n'), '"a\\"b\\\\c\\n"')
        with self.assertRaises(ValueError):
            omc._validate_model_name("Valid.Model;system(1)")

    def test_missing_compiler_raises(self) -> None:
        with patch.object(omc, "OMC_PATH", None):
            with self.assertRaisesRegex(omc.OmcExecutionError, "unavailable"):
                omc.simulate_modelica_model_by_name_csv("CryogenicHeatExchange.tests.Case")

    def test_timeout_is_reported(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(omc, "OMC_PATH", sys.executable):
                result = omc._execute_omc_script("import time; time.sleep(5)", 1, directory)
        self.assertTrue(result.timed_out)

    def test_nonzero_compiler_exit_is_rejected(self) -> None:
        with patch.object(omc, "OMC_PATH", sys.executable), patch.object(
            omc, "_simulation_script", return_value="raise SystemExit(7)"
        ):
            with self.assertRaisesRegex(omc.OmcExecutionError, "status 7"):
                omc.simulate_modelica_model_by_name_csv("CryogenicHeatExchange.tests.Case")

    def test_wrong_final_time_is_rejected(self) -> None:
        with patch.object(omc, "OMC_PATH", sys.executable), patch.object(
            omc,
            "_simulation_script",
            side_effect=lambda model, files, prefix, flags: _fake_simulator(prefix, 0.5, 1.0),
        ):
            with self.assertRaisesRegex(omc.OmcExecutionError, "stopped at"):
                omc.simulate_modelica_model_by_name_csv("CryogenicHeatExchange.tests.Case")

    def test_stale_csv_is_rejected(self) -> None:
        with patch.object(omc, "OMC_PATH", sys.executable), patch.object(
            omc,
            "_simulation_script",
            side_effect=lambda model, files, prefix, flags: _fake_simulator(prefix, stale=True),
        ):
            with self.assertRaisesRegex(omc.OmcExecutionError, "predates"):
                omc.simulate_modelica_model_by_name_csv("CryogenicHeatExchange.tests.Case")

    def test_concurrent_runs_use_distinct_directories(self) -> None:
        executions = []
        errors = []

        def run() -> None:
            try:
                executions.append(
                    omc.simulate_modelica_model_by_name_csv(
                        "CryogenicHeatExchange.tests.Case", file_name_prefix="same"
                    )
                )
            except Exception as exc:
                errors.append(exc)

        with patch.object(omc, "OMC_PATH", sys.executable), patch.object(
            omc,
            "_simulation_script",
            side_effect=lambda model, files, prefix, flags: _fake_simulator(prefix),
        ):
            threads = [threading.Thread(target=run) for _ in range(2)]
            for thread in threads:
                thread.start()
            for thread in threads:
                thread.join()
        self.assertFalse(errors)
        self.assertEqual(len({item.run_directory for item in executions}), 2)
        for execution in executions:
            execution.cleanup()


if __name__ == "__main__":
    unittest.main()
