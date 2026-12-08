// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model MLI_Gap_RadCond_Test
  "Direct fixed-temperature test for MLI_Gap_RadCond"

  import Modelica.Units.SI;

  parameter SI.Area SurfaceArea = 1.0 "Gap surface area";
  parameter Integer n_layers = 10 "Total MLI layer count used for spacer scaling";
  parameter SI.Temperature T_hot = 300.0 "Hot boundary temperature";
  parameter SI.Temperature T_cold = 77.0 "Cold boundary temperature";

  CryogenicHeatExchange.MLI_Gap_RadCond gap(
    SurfaceArea = SurfaceArea,
    n_layers = n_layers)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  output SI.Temperature T_mean_sim = 0.5 * (gap.port_a.T + gap.port_b.T);
  output SI.HeatFlowRate Q_sim = gap.Q_flow;

equation
  connect(hotSide.port, gap.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(gap.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "MLI_Gap_RadCond_Test: expected positive heat flow from hot to cold side.");

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-8),
    Documentation(info = "<html>
      <p>
        Direct verification model for <code>MLI_Gap_RadCond</code>. A single gap is
        held between fixed hot and cold boundary temperatures so the combined
        spacer-conduction and radiation equation can be compared to an independent
        Python reference calculation.
      </p>
    </html>"));

end MLI_Gap_RadCond_Test;
