from __future__ import annotations

import math
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.path.insert(0, str(ROOT / "tools" / "component_tests"))

from modelica_reviewer.thermal_reference import charging_trajectory, clamp_reference, coolcat_flux, pt90_settled
from test_Cu_Heat_Capacitor import cp_cu
from test_Ti6Al4V_Heat_Capacitor import cp_ti6al4v, _int_cp_analytic
from test_Coolcat_2_NW_MLI_Empirical import flow_comparisons
from component_test_utils import compare


class PhysicalOracleTests(unittest.TestCase):
    def test_rk4_matches_constant_capacity_exact_solution(self):
        times = [0.0, 100.0, 1000.0]
        actual = charging_trajectory(lambda temperature: 100.0, times, max_step=0.5)
        for time, temperature in zip(times, actual):
            self.assertAlmostEqual(temperature, 300.0 - 230.0 * math.exp(-time / 100), places=8)

    def test_charging_reference_rejects_stalled_wrong_mass_and_wrong_initial(self):
        for cp in (cp_cu, cp_ti6al4v):
            expected = charging_trajectory(cp, [100.0, 500.0, 1000.0])
            doubled = charging_trajectory(cp, [100.0, 500.0, 1000.0], mass=2.0)
            wrong_initial = charging_trajectory(cp, [100.0, 500.0, 1000.0], initial_temperature=80.0)
            for actual in ([70.0] * 3, doubled, wrong_initial):
                self.assertFalse(all(compare("trajectory", a, b, abs_tol=0.003, rel_tol=0.0).passed
                                     for a, b in zip(expected, actual)))
            refined = charging_trajectory(cp, [100.0, 500.0, 1000.0], max_step=0.025)
            self.assertLess(max(abs(a - b) for a, b in zip(expected, refined)), 0.001)

    def test_titanium_endpoint_clamp_and_energy(self):
        self.assertEqual(cp_ti6al4v(1.0), cp_ti6al4v(21.0))
        self.assertEqual(cp_ti6al4v(2000.0), cp_ti6al4v(1900.0))
        self.assertAlmostEqual(_int_cp_analytic(1.0, 21.0), 20 * cp_ti6al4v(21.0))
        self.assertAlmostEqual(_int_cp_analytic(1900.0, 2000.0), 100 * cp_ti6al4v(1900.0))
        self.assertAlmostEqual(_int_cp_analytic(2000.0, 1.0), -_int_cp_analytic(1.0, 2000.0))

    def test_coolcat_negative_acceptance(self):
        q = 0.37 * coolcat_flux(20, 300.0, 77.0)
        valid = {"q_flux_sim": q / 0.37, "Q_sim": q, "Q_a": q, "Q_b": -q}
        self.assertTrue(all(c.passed for c in flow_comparisons("valid", valid, 20, 300.0, 77.0, 0.37)))
        for name in ("Q_sim", "Q_a", "Q_b"):
            wrong = dict(valid, **{name: -valid[name]})
            self.assertFalse(all(c.passed for c in flow_comparisons("wrong", wrong, 20, 300.0, 77.0, 0.37)))
        self.assertEqual(coolcat_flux(20, 100.0, 100.0), 0.0)
        self.assertEqual(coolcat_flux(20, 77.0, 300.0), -coolcat_flux(20, 300.0, 77.0))

    def test_clamp_equality_and_tiny_off_flow_reject_zero(self):
        self.assertEqual(clamp_reference(100.0, 100.0), (1e6, 0.0))
        resistance, flow = clamp_reference(100.1, 100.0)
        self.assertEqual(resistance, 1e6)
        for wrong in (0.0, -flow, flow * 2):
            self.assertFalse(compare("off flow", flow, wrong, abs_tol=1e-13, rel_tol=1e-9).passed)
        self.assertEqual(clamp_reference(100.1, 100.2)[0], 1e-6)

    def test_pt90_stall_and_terminal_only_settling_rejected(self):
        initial = {"time": 0.0, "T_load": 293.15, "T_coldHead": 292.0,
                   "Q_cooler": 109.0, "abs_dTdt_load_K_per_min": 2.0}
        window = [{"time": float(t), "T_load": 80.9, "T_coldHead": 80.0,
                   "Q_cooler": 90.0, "abs_dTdt_load_K_per_min": 0.0} for t in range(18000, 20001, 40)]
        self.assertTrue(pt90_settled([initial] + window))
        stalled = [dict(row, T_load=293.15, T_coldHead=293.15) for row in [initial] + window]
        self.assertFalse(pt90_settled(stalled))
        drift = [initial] + [dict(row) for row in window]
        drift[1]["abs_dTdt_load_K_per_min"] = 1.0
        self.assertFalse(pt90_settled(drift))
        self.assertFalse(pt90_settled([initial, window[-1]]))


if __name__ == "__main__":
    unittest.main()
