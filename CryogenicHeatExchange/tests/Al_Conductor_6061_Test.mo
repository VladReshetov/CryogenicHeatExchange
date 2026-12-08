// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Al_Conductor_6061_Test
  "Sanity-check test for Al_Conductor_6061: geometry scaling and k(T)"

  import Modelica.Units.SI;

  // Test parameters (kept explicit so the Python analytic script can mirror them)
  parameter SI.Length length(displayUnit = "mm") = 0.10 "Conductor length (mm)";
  parameter SI.Area A(displayUnit = "mm2") = 1e-4 "Conductor cross-sectional area (mm2)";
  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  // Device under test
  CryogenicHeatExchange.Al_Conductor_6061 cond(
    length = length,
    A = A)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  // Boundary sources
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  // Exposed outputs for Python-based comparison against the OMC result CSV.
  output SI.Temperature T_mean_sim = cond.T_mean "Mean temperature used in the model (K)";
  output SI.ThermalConductivity k_sim = cond.k_Al6061 "Model thermal conductivity (W/(m.K))";
  output SI.ThermalConductance G_sim = cond.thermalConductance "Model thermal conductance (W/K)";
  output SI.HeatFlowRate Q_sim = cond.Q_flow "Model heat flow (W)";

equation
  connect(hotSide.port, cond.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  // Basic sign sanity: with T_hot > T_cold, heat must flow from port_a to port_b.
  assert(noEvent(Q_sim > 0),
    "Al_Conductor_6061_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Al_Conductor_6061</code>. The conductor
        is placed between two fixed-temperature reservoirs with <code>T_hot &gt; T_cold</code>
        so a steady conductive heat flow is established.
      </p>
      <p>
        The Python test script computes an independent analytical reference using
        Q = (k(T_mean) * A / L) * (T_hot - T_cold) and compares against the OpenModelica
        simulation results.
      </p>
    </html>"));

end Al_Conductor_6061_Test;
