// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Rad_To_Enclosure_Test
  "Sanity-check test for Rad_To_Enclosure (surface to large enclosure)"

  import Modelica.Units.SI;

  parameter SI.Area A(displayUnit = "mm2") = 1.2 "Radiating area (mm2)";
  parameter Real e(min = 0, max = 1) = 0.15 "Emissivity";
  parameter SI.Temperature T_hot = 300 "Surface temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Enclosure temperature at port_b (K)";

  CryogenicHeatExchange.Rad_To_Enclosure rad(
    Surface_Area = A,
    Emmisivity = e)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  output Real sigma_sim = Modelica.Constants.sigma "Stefan-Boltzmann constant used by MSL";
  output SI.Area Gr_sim = rad.Gr "Model Gr (m2)";
  output SI.HeatFlowRate Q_sim = rad.Q_flow "Model heat flow (W)";

equation
  connect(hotSide.port, rad.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(rad.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Gr_sim > 0), "Rad_To_Enclosure_Test: Expected Gr_sim > 0.");
  assert(noEvent(Q_sim > 0), "Rad_To_Enclosure_Test: Expected Q_sim > 0 (hot to cold).");

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Rad_To_Enclosure</code>.
        The model is connected between two fixed temperatures.
      </p>
      <p>
        The companion Python script computes an independent analytic reference using
        \\(Q = eA\\,\\sigma\\,(T_1^4 - T_2^4)\\) and compares against OpenModelica results.
      </p>
    </html>")
  );

end Rad_To_Enclosure_Test;
