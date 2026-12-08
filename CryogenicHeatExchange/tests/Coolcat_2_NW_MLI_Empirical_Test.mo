// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Coolcat_2_NW_MLI_Empirical_Test
  "Sanity-check test for Coolcat_2_NW_MLI_Empirical (MLI empirical heat-flux correlation)"

  import Modelica.Units.SI;

  parameter Integer n = 20 "Number of layers";
  parameter SI.Area SurfaceArea(displayUnit = "m2") = 0.37 "Area (m2)";
  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical mli(n = n, SurfaceArea = SurfaceArea)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  output SI.HeatFlowRate Q_sim = mli.Q_flow "Heat flow (W)";
  output SI.HeatFlux q_flux_sim = mli.q_flux "Heat flux (W/m2)";
  output SI.HeatFlowRate Q_a = mli.port_a.Q_flow;
  output SI.HeatFlowRate Q_b = mli.port_b.Q_flow;

equation
  connect(hotSide.port, mli.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(mli.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "Coolcat_2_NW_MLI_Empirical_Test: Expected positive heat flow from hot to cold side." );

  assert(noEvent(abs(Q_sim - q_flux_sim*SurfaceArea) < 1e-12),
    "Coolcat_2_NW_MLI_Empirical_Test: Expected Q_sim == q_flux_sim*SurfaceArea." );

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-8));

end Coolcat_2_NW_MLI_Empirical_Test;
