// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Rad_Two_Surfaces_Test
  "Sanity-check test for Rad_Two_Surfaces (radiation between two surfaces)"

  import Modelica.Units.SI;

  // Test parameters (mirrored by the Python analytic script)
  parameter SI.Area A1(displayUnit = "mm2") = 1.0 "Surface area 1 (mm2)";
  parameter SI.Area A2(displayUnit = "mm2") = 1.0 "Surface area 2 (mm2)";
  parameter Real e1(min = 0, max = 1) = 0.10 "Emissivity of surface 1";
  parameter Real e2(min = 0, max = 1) = 0.30 "Emissivity of surface 2";
  parameter Real F12(min = 0, max = 1) = 0.75 "View factor from 1 to 2";

  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  CryogenicHeatExchange.Rad_Two_Surfaces rad(
    Surface_Area_1 = A1,
    Surface_Area_2 = A2,
    Emmisivity_1 = e1,
    Emmisivity_2 = e2,
    View_Factor_12 = F12)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  // Exposed outputs for Python-based analytic comparison
  output Real sigma_sim = Modelica.Constants.sigma "Stefan-Boltzmann constant used by MSL";
  output SI.Area Gr_sim = rad.Gr "Model effective radiation conductance area (m2)";
  output SI.HeatFlowRate Q_sim = rad.Q_flow "Model heat flow (W)";

equation
  connect(hotSide.port, rad.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(rad.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "Rad_Two_Surfaces_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );
  assert(noEvent(Gr_sim > 0),
    "Rad_Two_Surfaces_Test: Expected Gr_sim > 0." );

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Rad_Two_Surfaces</code>. Two fixed-temperature
        reservoirs are connected to the radiation element.
      </p>
      <p>
        The companion Python script computes an independent analytic reference using
        \\(Q = Gr\\,\\sigma\\,(T_1^4 - T_2^4)\\) and compares against OpenModelica results.
      </p>
    </html>")
  );

end Rad_Two_Surfaces_Test;
