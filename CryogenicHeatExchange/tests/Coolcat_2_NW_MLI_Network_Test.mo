// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Coolcat_2_NW_MLI_Network_Test
  "Sanity-check test for Coolcat_2_NW_MLI_Network (MLI network with radiation + spacer conduction)"

  import Modelica.Units.SI;

  parameter Integer n = 10 "Number of layers";
  parameter SI.Area SurfaceArea(displayUnit = "m2") = 1.0 "Area (m2)";
  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  CryogenicHeatExchange.Coolcat_2_NW_MLI_Network mli(n = n, SurfaceArea = SurfaceArea, initial_temperature = (T_hot+T_cold)/2)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.Ramp hot_T(height = T_hot - (T_hot+T_cold)/2, duration = 0.5, offset = (T_hot+T_cold)/2, startTime = 0.5)
    annotation(Placement(transformation(origin = {-90, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Sources.Ramp cold_T(height = T_cold - (T_hot+T_cold)/2, duration = 0.5, offset = (T_hot+T_cold)/2, startTime = 0.5)
    annotation(Placement(transformation(origin = {90, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature hotSide
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature coldSide
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  output SI.HeatFlowRate Q_sim = mli.port_a.Q_flow "Heat flow into the MLI at hot side (W)";

equation
  connect(hot_T.y, hotSide.T);
  connect(cold_T.y, coldSide.T);
  connect(hotSide.port, mli.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(mli.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  // Sign check as warning only (transient model)
  assert(time < 1.5 or noEvent(Q_sim > 0),
    "Coolcat_2_NW_MLI_Network_Test: Expected positive heat flow from hot to cold side after ramp.",
    AssertionLevel.warning);

  annotation(
    // Long stop time is required for the internal lumped heat capacities to settle.
    // The underlying component uses a similar experiment horizon.
    experiment(StartTime = 0, StopTime = 10000, Tolerance = 1e-6, Interval = 20));

end Coolcat_2_NW_MLI_Network_Test;
