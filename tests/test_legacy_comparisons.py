from __future__ import annotations

import importlib
import math
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.path.insert(0, str(ROOT / "tools" / "component_tests"))

from modelica_reviewer import config
from modelica_reviewer.thermal_reference import charging_trajectory
from test_Coolcat_2_NW_MLI_Network import compare_upper_bound


LEGACY_MODULES = (
    "test_Al_Heat_Capacitor_1100",
    "test_Al_Conductor_6061",
    "test_Cu_Straps",
    "test_ApiezonN_Heat_Conductor",
    "test_Al_Heat_Capacitor_6061",
    "test_Cu_Heat_Capacitor",
    "test_Cu_Heat_Conductor",
    "test_ZnSe_Heat_Capacitor",
    "test_Zerodur_Heat_Capacitor",
    "test_Zerodur_Conductor",
    "test_Ti6Al4V_Heat_Capacitor",
    "test_Ti6Al4V_Conductor",
    "test_SS304_Heat_Capacitor",
    "test_SS304_Conductor",
    "test_SegmentConductor",
    "test_NodeHeatCapacitor",
    "test_RAD_TWO_SURFACES",
    "test_G10_Supports",
    "test_RAD_TO_ENCLOSURE",
    "test_Invar36_Conductor",
    "test_RAD_PARALL_PLATES",
)
NONFINITE = (math.nan, math.inf, -math.inf)
INVALID_TOLERANCES = (*NONFINITE, -1.0)


class LegacyComparisonTests(unittest.TestCase):
    def test_all_legacy_helpers_delegate_acceptance(self):
        for name in LEGACY_MODULES:
            compare = importlib.import_module(name)._compare
            with self.subTest(module=name):
                with patch.object(config, "values_match", return_value=False) as match:
                    self.assertFalse(compare("value", 1.0, 1.0, abs_tol=0.0, rel_tol=0.0).passed)
                    match.assert_called_once_with(1.0, 1.0, 0.0, 0.0)

    def test_nonfinite_values_fail_closed(self):
        for name in LEGACY_MODULES:
            compare = importlib.import_module(name)._compare
            for invalid in NONFINITE:
                for analytic, simulation in ((1.0, invalid), (invalid, 1.0), (invalid, invalid)):
                    with self.subTest(module=name, analytic=analytic, simulation=simulation):
                        self.assertFalse(compare("value", analytic, simulation,
                                                 abs_tol=1e-6, rel_tol=0.1).passed)

    def test_invalid_tolerances_raise_even_for_nonfinite_values(self):
        for name in LEGACY_MODULES:
            compare = importlib.import_module(name)._compare
            for invalid in INVALID_TOLERANCES:
                for abs_tol, rel_tol in ((invalid, 0.0), (0.0, invalid)):
                    for simulation in (1.0, math.inf):
                        with self.subTest(module=name, abs_tol=abs_tol, rel_tol=rel_tol,
                                          simulation=simulation):
                            with self.assertRaises(ValueError):
                                compare("value", 1.0, simulation, abs_tol=abs_tol, rel_tol=rel_tol)

    def test_finite_comparisons_preserve_errors_and_tolerance(self):
        for name in LEGACY_MODULES:
            compare = importlib.import_module(name)._compare
            with self.subTest(module=name):
                result = compare("value", 10.0, 10.5, abs_tol=0.51, rel_tol=0.0)
                self.assertTrue(result.passed)
                self.assertEqual(result.abs_err, 0.5)
                self.assertEqual(result.rel_err, 0.5 / 10.5)
                self.assertFalse(compare("value", 10.0, 10.6, abs_tol=0.5, rel_tol=0.0).passed)
                self.assertTrue(compare("zero", 0.0, 0.0, abs_tol=0.0, rel_tol=0.0).passed)
                self.assertFalse(compare("tiny", 0.0, 1e-15, abs_tol=0.0, rel_tol=0.01).passed)
                self.assertFalse(compare("overflow", -1e308, 1e308, abs_tol=0.0, rel_tol=1.0).passed)

    def test_upper_bound_rejects_nonfinite_values_and_invalid_tolerances(self):
        for invalid in NONFINITE:
            for bound, value in ((1.0, invalid), (invalid, 1.0), (invalid, invalid)):
                with self.subTest(bound=bound, value=value):
                    self.assertFalse(compare_upper_bound("bound", bound=bound, value=value,
                                                         abs_tol=0.0, rel_tol=0.1).passed)
        for invalid in INVALID_TOLERANCES:
            for abs_tol, rel_tol in ((invalid, 0.0), (0.0, invalid)):
                with self.subTest(abs_tol=abs_tol, rel_tol=rel_tol):
                    with self.assertRaises(ValueError):
                        compare_upper_bound("bound", bound=1.0, value=0.0,
                                            abs_tol=abs_tol, rel_tol=rel_tol)
        self.assertTrue(compare_upper_bound("bound", bound=1.0, value=0.5,
                                            abs_tol=0.0, rel_tol=0.0).passed)
        self.assertFalse(compare_upper_bound("bound", bound=1.0, value=1.5,
                                             abs_tol=0.0, rel_tol=0.0).passed)


class ChargingValidationTests(unittest.TestCase):
    def test_parameters_must_be_finite_and_positive(self):
        for parameter in ("mass", "resistance", "max_step"):
            for invalid in (*NONFINITE, 0.0, -1.0):
                with self.subTest(parameter=parameter, value=invalid):
                    with self.assertRaises(ValueError):
                        charging_trajectory(lambda temperature: 100.0, [0.0], **{parameter: invalid})

    def test_temperatures_must_be_finite_and_nonnegative(self):
        for parameter in ("initial_temperature", "reservoir_temperature"):
            for invalid in (*NONFINITE, -1.0):
                with self.subTest(parameter=parameter, value=invalid):
                    with self.assertRaises(ValueError):
                        charging_trajectory(lambda temperature: 100.0, [0.0], **{parameter: invalid})

    def test_times_must_be_nonempty_finite_nonnegative_and_ordered(self):
        for times in ([], [math.nan], [math.inf], [-math.inf], [-1.0], [1.0, 0.0]):
            with self.subTest(times=times):
                with self.assertRaises(ValueError):
                    charging_trajectory(lambda temperature: 100.0, times)

    def test_specific_heat_must_be_finite_and_positive(self):
        for invalid in (*NONFINITE, 0.0, -1.0):
            with self.subTest(capacity=invalid):
                with self.assertRaises(ValueError):
                    charging_trajectory(lambda temperature: invalid, [0.0])

    def test_zero_temperature_and_repeated_times_are_valid(self):
        self.assertEqual(charging_trajectory(lambda temperature: 100.0, (0.0, 0.0),
                                             initial_temperature=0.0, reservoir_temperature=0.0),
                         [0.0, 0.0])

    def test_valid_trajectory_matches_exact_constant_capacity_solution(self):
        times = [0.0, 1.0, 2.0]
        actual = charging_trajectory(lambda temperature: 100.0, times)
        for time, temperature in zip(times, actual):
            self.assertAlmostEqual(temperature, 300.0 - 230.0 * math.exp(-time / 100), places=10)


if __name__ == "__main__":
    unittest.main()
