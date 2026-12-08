// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model SegmentConductor_Test
  "Sanity-check test for SegmentConductor: constant k, geometry scaling"

  import Modelica.Units.SI;

  parameter SI.Length L(displayUnit = "mm") = 0.1 "Segment length (mm)";
  parameter SI.Area A(displayUnit = "mm2") = 1e-4 "Cross-sectional area (mm2)";
  parameter SI.ThermalConductivity k = 10 "Thermal conductivity (W/(m.K))";
  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  CryogenicHeatExchange.SegmentConductor seg(L = L, A = A, k = k)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  // Outputs for Python CSV reading
  output SI.ThermalConductance G_sim = seg.G "Model thermal conductance (W/K)";
  output SI.HeatFlowRate Q_sim = seg.Q_flow "Model heat flow (W)";

equation
  connect(hotSide.port, seg.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(seg.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "SegmentConductor_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.SegmentConductor</code>.
        The Python test script checks \\(G = kA/L\\) and \\(Q = G(T_{hot}-T_{cold})\\).
      </p>
    </html>"));

end SegmentConductor_Test;
