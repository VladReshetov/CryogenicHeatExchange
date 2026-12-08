// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Rad_Parall_Plates_Test
  "Sanity-check test for Rad_Parall_Plates (parallel plate radiation)"

  import Modelica.Units.SI;

  parameter SI.Area A(displayUnit = "mm2") = 1.5 "Plate area (mm2)";
  parameter Real ea(min = 0, max = 1) = 0.10 "Emissivity of plate a";
  parameter Real eb(min = 0, max = 1) = 0.30 "Emissivity of plate b";
  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  CryogenicHeatExchange.Rad_Parall_Plates rad(
    Surface_Area = A,
    Emmisivity_a = ea,
    Emmisivity_b = eb)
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

  assert(noEvent(Gr_sim > 0), "Rad_Parall_Plates_Test: Expected Gr_sim > 0.");
  assert(noEvent(Q_sim > 0), "Rad_Parall_Plates_Test: Expected Q_sim > 0 (hot to cold).");

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Rad_Parall_Plates</code>.
        The element is connected between two fixed temperatures.
      </p>
      <p>
        Python computes an independent analytic reference using
        \\(Gr = A/(1/e_a + 1/e_b - 1)\\) and \\(Q = Gr\\,\\sigma\\,(T_a^4 - T_b^4)\\).
      </p>
    </html>")
  );

end Rad_Parall_Plates_Test;
