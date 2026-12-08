// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Cu_Straps_Test
  "Sanity-check test for Cu_Straps: geometry scaling and k(T)"

  import Modelica.Units.SI;

  // Geometry and boundary conditions
  parameter SI.Length length(displayUnit = "mm") = 0.1 "Strap length (mm)";
  parameter SI.Length width(displayUnit = "mm") = 0.01 "Strap width (mm)";
  parameter SI.Length thickness(displayUnit = "mm") = 0.002 "Strap thickness (mm)";

  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  CryogenicHeatExchange.Cu_Straps cond(
    length = length,
    width = width,
    thickness = thickness,
    RRR = 300)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  // Exposed outputs for Python-based comparison against the OMC result CSV.
  output SI.Temperature T_mean_sim = cond.T_avg "Mean temperature used in the model (K)";
  output SI.ThermalConductivity k_sim = cond.k_cu "Model thermal conductivity (W/(m.K))";
  output SI.ThermalConductance G_sim = cond.thermalConductance "Model thermal conductance (W/K)";
  output SI.HeatFlowRate Q_sim = cond.Q_flow "Model heat flow (W)";

equation
  connect(hotSide.port, cond.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "Cu_Straps_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Cu_Straps</code>.
        The Python test script computes an independent analytical reference using
        Q = (k(T_mean) * A / L) * (T_hot - T_cold) and compares against the OpenModelica
        simulation results.
      </p>
    </html>"));

end Cu_Straps_Test;
