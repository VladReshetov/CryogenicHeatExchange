// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Leybold_140T_Test
  "Sanity-check test for Leybold_140T (cooling curve + enable)"

  import Modelica.Units.SI;

  parameter SI.Temperature T_test = 200 "Test temperature (K)";

  CryogenicHeatExchange.Leybold_140T cooler
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath(T = T_test)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.BooleanStep on_cmd(startTime = 0.5, startValue = false)
    annotation(Placement(transformation(origin = {-60, 40}, extent = {{-10, -10}, {10, 10}})));

  output SI.HeatFlowRate Q_sim = cooler.port.Q_flow "Cooler applied heat flow (W)";

equation
  connect(bath.port, cooler.port);
  connect(on_cmd.y, cooler.On_Off);

  assert(noEvent(time >= 0.5 or abs(Q_sim) < 1e-9),
    "Leybold_140T_Test: Expected Q_sim = 0 before enabling.");
  assert(noEvent(time < 0.5 or Q_sim >= 0),
    "Leybold_140T_Test: Expected Q_sim >= 0 after enabling.");

  annotation(experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-8));

end Leybold_140T_Test;
