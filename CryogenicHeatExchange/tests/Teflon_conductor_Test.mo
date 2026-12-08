// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Teflon_conductor_Test
  "Sanity-check test for Teflon_conductor: geometry scaling and k(T)"

  import Modelica.Units.SI;

  parameter SI.Length length(displayUnit = "mm") = 0.10
    "Conductor length";
  parameter SI.Area A(displayUnit = "mm2") = 1e-4
    "Conductor cross-sectional area";
  parameter SI.Temperature T_hot = 300
    "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100
    "Temperature at port_b (K)";

  CryogenicHeatExchange.Teflon_conductor cond(
    length = length,
    A = A)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  output SI.Temperature T_mean_sim = cond.T_mean
    "Mean temperature used in the model (K)";
  output SI.ThermalConductivity k_sim = cond.k_Teflon
    "Model thermal conductivity (W/(m.K))";
  output SI.ThermalConductance G_sim = cond.G
    "Model thermal conductance (W/K)";
  output SI.HeatFlowRate Q_sim = cond.Q_flow
    "Model heat flow (W)";

equation
  connect(hotSide.port, cond.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "Teflon_conductor_Test: Expected positive heat flow from hot to cold side (Q_sim > 0).");

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Teflon_conductor</code>. The conductor is placed
        between two fixed-temperature reservoirs with <code>T_hot &gt; T_cold</code> to establish a
        steady conductive heat flow.
      </p>
    </html>"));

end Teflon_conductor_Test;
