// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model ApiezonN_Heat_Conductor_Test
  "Sanity-check test for ApiezonN_Heat_Conductor: geometry scaling and k(T)"

  import Modelica.Units.SI;

  parameter SI.Length thickness(displayUnit = "mm") = 7e-6 "Grease thickness (mm)";
  parameter SI.Area area(displayUnit = "mm2") = 0.01 "Contact area (mm2)";
  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  CryogenicHeatExchange.ApiezonN_Heat_Conductor cond(
    thickness = thickness,
    area = area)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  output SI.Temperature T_mean_sim = cond.T_avg "Mean temperature used in the model (K)";
  output SI.ThermalConductivity k_sim = cond.k_apiezonN "Model thermal conductivity (W/(m.K))";
  output SI.ThermalConductance G_sim = cond.G "Model thermal conductance (W/K)";
  output SI.HeatFlowRate Q_sim = cond.Q_flow "Model heat flow (W)";

equation
  connect(hotSide.port, cond.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "ApiezonN_Heat_Conductor_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.ApiezonN_Heat_Conductor</code>. The grease
        layer is placed between two fixed temperatures.
      </p>
      <p>
        The companion Python script computes an independent analytical reference using
        \\(Q = \\frac{k(T_{mean})\\,area}{thickness} (T_{hot}-T_{cold})\\) with the datasheet-based linear interpolation.
      </p>
    </html>")
  );

end ApiezonN_Heat_Conductor_Test;
