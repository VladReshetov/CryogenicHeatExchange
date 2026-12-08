// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model G10_Conductor_Normal_Test
  "Sanity-check test for G10_Conductor_Normal: geometry scaling and k(T)"

  import Modelica.Units.SI;

  parameter SI.Length length(displayUnit = "mm") = 0.10 "Conductor length (mm)";
  parameter SI.Area A(displayUnit = "mm2") = 1e-4 "Conductor cross-sectional area (mm2)";
  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  CryogenicHeatExchange.G10_Conductor_Normal cond(
    length = length,
    A = A)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  output SI.Temperature T_mean_sim = cond.T_avg "Mean temperature used in the model (K)";
  output SI.ThermalConductivity k_sim = cond.k_G10_normal "Model thermal conductivity (W/(m.K))";
  output SI.ThermalConductance G_sim = cond.G "Model thermal conductance (W/K)";
  output SI.HeatFlowRate Q_sim = cond.Q_flow "Model heat flow (W)";

equation
  connect(hotSide.port, cond.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "G10_Conductor_Normal_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.G10_Conductor_Normal</code>. The conductor is placed
        between two fixed-temperature reservoirs with <code>T_hot &gt; T_cold</code> so a steady
        conductive heat flow is established.
      </p>
    </html>"));

end G10_Conductor_Normal_Test;
