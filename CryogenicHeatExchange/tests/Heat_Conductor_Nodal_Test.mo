// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Heat_Conductor_Nodal_Test
  "Sanity-check test for Heat_Conductor_Nodal (constant-k nodal chain)"

  import Modelica.Units.SI;

  // Geometry / discretization
  parameter SI.Area cross_section_area(displayUnit = "mm2") = 2e-5 "Cross-sectional area (mm2)";
  parameter SI.Length length(displayUnit = "mm") = 0.01 "Total length (mm)";
  parameter Integer n = 10 "Number of nodal sections";

  // Material
  parameter SI.ThermalConductivity k = 10 "Thermal conductivity (W/(m.K))";
  parameter SI.SpecificHeatCapacity Cp = 100 "Specific heat (J/(kg.K))";
  parameter SI.Density rho = 1000 "Density (kg/m3)";

  // Boundary temperatures
  parameter SI.Temperature T_hot = 300 "Hot side temperature (K)";
  parameter SI.Temperature T_cold = 100 "Cold side temperature (K)";

  CryogenicHeatExchange.Heat_Conductor_Nodal cond(
    cross_section_area = cross_section_area,
    length = length,
    n = n,
    k = k,
    Cp = Cp,
    rho = rho,
    initial_temperature = (T_hot + T_cold)/2)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  // Outputs for Python CSV reading
  output SI.HeatFlowRate Q_sim = cond.port_a.Q_flow "Heat flow into the model at port_a (W)";

equation
  connect(hotSide.port, cond.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "Heat_Conductor_Nodal_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-8),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Heat_Conductor_Nodal</code>.
        The Python test script checks that the steady-state heat flow is consistent with
        Q = (k*A/L) * (T_hot - T_cold).
      </p>
    </html>"));

end Heat_Conductor_Nodal_Test;
