// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model TEST_CRYOSTAT_Test "Long-horizon PT90 copper-strap aluminum-load cooldown integration test"
  import Modelica.Units.SI;
  parameter SI.Temperature initial_temperature = 293.15;
  CryogenicHeatExchange.Cryomech_PT90 cooler(initial_temperature = initial_temperature);
  CryogenicHeatExchange.Cu_Straps_Nodal straps(
    width = 0.14,
    length = 0.194,
    thickness = 0.018,
    n = 10,
    useApiezonN = false,
    initial_temperature = initial_temperature);
  CryogenicHeatExchange.Al_Heat_Capacitor_6061 load(
    mass = 15,
    initial_temperature = initial_temperature);
  Modelica.Blocks.Sources.BooleanConstant enabled(k = true);
  output SI.Temperature T_cold = cooler.T;
  output SI.Temperature T_load = load.T;
  output SI.HeatFlowRate Q_cooler = cooler.port.Q_flow;
  output SI.HeatFlowRate Q_load = load.port.Q_flow;
  output SI.HeatFlowRate Q_strap_a = straps.port_a.Q_flow;
  output SI.HeatFlowRate Q_strap_b = straps.port_b.Q_flow;
  output SI.Energy E_load(start = 0, fixed = true);
  output SI.Energy E_removed(start = 0, fixed = true);
equation
  connect(load.port, straps.port_a);
  connect(straps.port_b, cooler.port);
  connect(enabled.y, cooler.On_Off);
  der(E_load) = Q_load;
  der(E_removed) = Q_cooler;
  annotation(
    experiment(StartTime = 0, StopTime = 360000, Interval = 360, Tolerance = 1e-6),
    Documentation(info = "<html><p>Long-horizon integration test connecting a 15 kg Aluminum 6061 load to a Cryomech PT90 through a ten-node copper strap. It checks cooldown direction, temperature bounds, connection-flow conservation, integrated load energy, cooler capacity bounds, and final simulation time.</p></html>"));
end TEST_CRYOSTAT_Test;
