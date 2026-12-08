// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model G10_Conductor_Nodal_Normal_Test
  "Sanity-check test for G10_Conductor_Nodal_Normal (nodal chain)"

  import Modelica.Units.SI;

  parameter SI.Length length(displayUnit = "mm") = 0.10 "Total length (mm)";
  parameter SI.Area area(displayUnit = "mm2") = 1e-4 "Cross-sectional area (mm2)";
  parameter Integer n = 10 "Number of sections";
  parameter SI.Temperature initial_temperature = 200 "Initial temperature (K)";

  parameter SI.Temperature T_hot = 300 "Temperature at port_b (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_a (K)";

  CryogenicHeatExchange.G10_Conductor_Nodal_Normal cond(
    length = length,
    area = area,
    n = n,
    initial_temperature = initial_temperature)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  output SI.HeatFlowRate Q_sim = cond.port_b.Q_flow "Heat flow into the model at port_b (W)";

equation
  connect(hotSide.port, cond.port_b)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_a, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "G10_Conductor_Nodal_Normal_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );

  annotation(
    experiment(StartTime = 0, StopTime = 10000, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.G10_Conductor_Nodal_Normal</code>. The Python script compares
        the nodal chain against an equivalent single <code>G10_Conductor_Normal</code> evaluated at the mean temperature.
      </p>
    </html>"));

end G10_Conductor_Nodal_Normal_Test;
