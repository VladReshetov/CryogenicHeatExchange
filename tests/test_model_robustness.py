from __future__ import annotations

import math
import os
import shutil
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))

from modelica_reviewer import config, omc
from modelica_reviewer.result_csv import parse_final_values


CAPACITORS = (
    "Al_Heat_Capacitor_1100",
    "Al_Heat_Capacitor_6061",
    "Cu_Heat_Capacitor",
    "G10_Heat_Capacitor",
    "SS304_Heat_Capacitor",
    "Teflon_heat_capacitor",
    "Ti6Al4V_Heat_Capacitor",
    "Zerodur_Heat_Capacitor",
    "ZnSe_Heat_Capacitor",
    "NodeHeatCapacitor",
)


@unittest.skipUnless(omc.OMC_PATH, "OpenModelica is unavailable")
class ModelRobustnessTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.directory = tempfile.TemporaryDirectory(prefix="modelica-robustness-")
        cls.workspace = Path(cls.directory.name)
        cls.package = cls.workspace / "CryogenicHeatExchange"
        shutil.copytree(ROOT / "CryogenicHeatExchange", cls.package, ignore=shutil.ignore_patterns("reports"))

    @classmethod
    def tearDownClass(cls) -> None:
        cls.directory.cleanup()

    def simulate(self, declarations: str, equations: str, outputs: list[str]) -> dict[str, float]:
        wrapper = self.workspace / "RobustnessCase.mo"
        wrapper.write_text(
            "model RobustnessCase\n" + declarations + "\nequation\n" + equations
            + "\nannotation(experiment(StopTime=0.01, Interval=0.01, Tolerance=1e-8));\nend RobustnessCase;\n",
            encoding="utf-8",
        )
        with patch.dict(os.environ, {"MODEL_REVIEWER_MODELICA_DIR": str(self.package)}), patch.object(
            config, "MODELICA_DIR", str(self.package)
        ):
            with omc.simulate_modelica_model_by_name_csv(
                "RobustnessCase", extra_load_files=[str(wrapper)], file_name_prefix="robustness"
            ) as execution:
                return parse_final_values(execution.csv_path, outputs).values

    def assert_rejected(self, declarations: str, diagnostic: str, equations: str = "") -> None:
        with self.assertRaises(omc.OmcExecutionError) as caught:
            self.simulate(declarations, equations, [])
        process = caught.exception.process
        self.assertIsNotNone(process)
        self.assertRegex(process.output, diagnostic)

    def test_free_and_boundary_constrained_capacitors(self) -> None:
        declarations = []
        equations = []
        outputs = []
        for i, model in enumerate(CAPACITORS):
            extra = ", cp=500" if model == "NodeHeatCapacitor" else ""
            declarations += [
                f"CryogenicHeatExchange.{model} free{i}(mass=1, initial_temperature=100{extra});",
                f"CryogenicHeatExchange.{model} constrained{i}(mass=1, initial_temperature=100, initializeTemperature=false{extra});",
                f"Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath{i}(T=200);",
                f"output Real freeT{i}=free{i}.T;",
                f"output Real constrainedT{i}=constrained{i}.T;",
            ]
            equations.append(f"connect(constrained{i}.port, bath{i}.port);")
            outputs += [f"freeT{i}", f"constrainedT{i}"]
        values = self.simulate("\n".join(declarations), "\n".join(equations), outputs)
        for i, model in enumerate(CAPACITORS):
            with self.subTest(model=model):
                self.assertAlmostEqual(values[f"freeT{i}"], 100, places=8)
                self.assertAlmostEqual(values[f"constrainedT{i}"], 200, places=8)

    def test_nodal_initial_temperature_forwarding(self) -> None:
        declarations = """
CryogenicHeatExchange.Al_Conductor_Nodal_1100_Apiezon aluminum(width=0.01, length=0.1, thickness=0.001, n=2, initial_temperature=200);
CryogenicHeatExchange.Zerodur_Conductor_Nodal zerodur(length=0.1, area=0.0001, n=2, initial_temperature=200);
CryogenicHeatExchange.Cu_Straps_Nodal copper(width=0.01, length=0.1, thickness=0.001, n=2, initial_temperature=200, useApiezonN=false);
CryogenicHeatExchange.Al_Conductor_Nodal_6061_Apiezon alloy(width=0.01, length=0.1, thickness=0.001, n=2, initial_temperature=200);
output Real temperatures[8]={aluminum.port_a.T, aluminum.port_b.T, zerodur.port_a.T, zerodur.port_b.T, copper.port_a.T, copper.port_b.T, alloy.port_a.T, alloy.port_b.T};
"""
        values = self.simulate(declarations, "", [f"temperatures[{i}]" for i in range(1, 9)])
        for temperature in values.values():
            self.assertAlmostEqual(temperature, 200, places=7)

    def test_invalid_structural_n(self) -> None:
        models = {
            "Cu_Straps_Nodal": "width=0.01, length=0.1, thickness=0.001",
            "SS304_Conductor_Nodal": "length=0.1, area=0.0001",
            "Zerodur_Conductor_Nodal": "length=0.1, area=0.0001",
            "Al_Foil_MLI": "SurfaceArea=1",
            "Heat_Conductor_Nodal": "cross_section_area=0.0001, length=0.1, k=10, Cp=500, rho=2700",
            "Al_Conductor_Nodal_6061_Apiezon": "width=0.01, length=0.1, thickness=0.001",
        }
        for model, parameters in models.items():
            with self.subTest(model=model):
                self.assert_rejected(
                    f"CryogenicHeatExchange.{model} component(n=1, {parameters});",
                    r"(?i)(n must|n.*>=\s*2|out of bounds|index.*bounds|at least one internal)",
                )

    def test_invalid_mass(self) -> None:
        for model in CAPACITORS:
            extra = ", cp=500" if model == "NodeHeatCapacitor" else ""
            with self.subTest(model=model):
                self.assert_rejected(
                    f"CryogenicHeatExchange.{model} component(mass=0, initializeTemperature=false{extra});\nModelica.Thermal.HeatTransfer.Sources.FixedTemperature bath(T=293.15);",
                    r"(?i)mass.*>\s*0", "connect(bath.port, component.port);"
                )
        self.assert_rejected(
            "CryogenicHeatExchange.Al_Heat_Capacitor_1100 component(mass=-1, initializeTemperature=false);\nModelica.Thermal.HeatTransfer.Sources.FixedTemperature bath(T=293.15);",
            r"(?i)mass.*>\s*0", "connect(bath.port, component.port);"
        )

    def test_invalid_property_bounds(self) -> None:
        self.assert_rejected(
            "CryogenicHeatExchange.Ti6Al4V_Conductor component(length=0.1, A=0.0001, T_min_valid=0);\nModelica.Thermal.HeatTransfer.Sources.FixedTemperature bath(T=293.15);",
            r"4 <= T_min_valid",
            "connect(bath.port, component.port_a); connect(bath.port, component.port_b);",
        )
        self.assert_rejected(
            "CryogenicHeatExchange.Cryomech_AL600 component(T_min_supported=80, T_max_supported=80);\nModelica.Blocks.Sources.BooleanConstant on(k=true);\nModelica.Thermal.HeatTransfer.Sources.FixedTemperature bath(T=100);",
            r"24 K <= T_min_supported < T_max_supported",
            "connect(on.y, component.On_Off); connect(bath.port, component.port);",
        )

    def test_titanium_finite_endpoint_properties(self) -> None:
        declarations = """
parameter Real temperatures[4]={1, 4, 811, 1000};
CryogenicHeatExchange.Ti6Al4V_Conductor conductors[4](each length=0.1, each A=0.0001);
Modelica.Thermal.HeatTransfer.Sources.FixedTemperature baths[4](T=temperatures);
CryogenicHeatExchange.Ti6Al4V_Heat_Capacitor capacitors[4](each initializeTemperature=false);
Modelica.Thermal.HeatTransfer.Sources.FixedTemperature cpBaths[4](T={1, 21, 1900, 2000});
output Real conductivity[4]=conductors.k_Ti6Al4V;
output Real capacity[4]=capacitors.Cp;
"""
        equations = """
for i in 1:4 loop
  connect(baths[i].port, conductors[i].port_a);
  connect(baths[i].port, conductors[i].port_b);
  connect(cpBaths[i].port, capacitors[i].port);
end for;
"""
        values = self.simulate(declarations, equations, [f"{name}[{i}]" for name in ("conductivity", "capacity") for i in range(1, 5)])
        for value in values.values():
            self.assertTrue(math.isfinite(value) and 0 < value < 10000)
        for name in ("conductivity", "capacity"):
            self.assertAlmostEqual(values[f"{name}[1]"], values[f"{name}[2]"], places=9)
            self.assertAlmostEqual(values[f"{name}[3]"], values[f"{name}[4]"], places=9)

    def test_reciprocal_mli_and_nonnegative_cooling(self) -> None:
        declarations = """
CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical forward;
CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical reverse;
Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hot(T=300);
Modelica.Thermal.HeatTransfer.Sources.FixedTemperature cold(T=80);
CryogenicHeatExchange.Cryomech_AL600 low;
CryogenicHeatExchange.Cryomech_AL600 nominal;
CryogenicHeatExchange.Cryomech_AL600 warm;
Modelica.Thermal.HeatTransfer.Sources.FixedTemperature baths[3](T={20, 50, 100});
Modelica.Blocks.Sources.BooleanConstant on(k=true);
output Real qForward=forward.Q_flow;
output Real qReverse=reverse.Q_flow;
output Real fluxForward=forward.q_flux;
output Real fluxReverse=reverse.q_flux;
output Real cooling[3]={low.port.Q_flow, nominal.port.Q_flow, warm.port.Q_flow};
"""
        equations = """
connect(hot.port, forward.port_a);
connect(cold.port, forward.port_b);
connect(hot.port, reverse.port_b);
connect(cold.port, reverse.port_a);
connect(baths[1].port, low.port);
connect(baths[2].port, nominal.port);
connect(baths[3].port, warm.port);
connect(on.y, low.On_Off);
connect(on.y, nominal.On_Off);
connect(on.y, warm.On_Off);
"""
        values = self.simulate(declarations, equations, ["qForward", "qReverse", "fluxForward", "fluxReverse", *[f"cooling[{i}]" for i in range(1, 4)]])
        self.assertGreater(values["qForward"], 0)
        self.assertAlmostEqual(values["qForward"], -values["qReverse"], places=10)
        self.assertGreater(values["fluxForward"], 0)
        self.assertAlmostEqual(values["fluxForward"], values["fluxReverse"], places=10)
        self.assertEqual(values["cooling[1]"], 0)
        self.assertGreater(values["cooling[2]"], 0)
        self.assertGreater(values["cooling[3]"], 0)


if __name__ == "__main__":
    unittest.main()
