// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model G10_Supports_Test
  "Checks G10_Supports against its nodal warp-conductor implementation"

  import Modelica.Units.SI;

  parameter SI.Length length(displayUnit = "mm") = 0.05 "Support length (mm)";
  parameter SI.Length width(displayUnit = "mm") = 0.01 "Support width (mm)";
  parameter SI.Length thickness(displayUnit = "mm") = 0.002 "Support thickness (mm)";
  parameter Integer n = 10 "Number of nodal sections";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature (K)";

  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  CryogenicHeatExchange.G10_Supports cond(
    length = length,
    width = width,
    thickness = thickness,
    n = n,
    initial_Temperature = initial_temperature)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  CryogenicHeatExchange.G10_Conductor_Nodal_Warp reference(
    length = length,
    area = width * thickness,
    n = n,
    initial_temperature = initial_temperature)
    annotation(Placement(transformation(extent = {{-10, -40}, {10, -20}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  output SI.HeatFlowRate Q_sim = cond.Q_flow "G10_Supports heat flow (W)";
  output SI.HeatFlowRate Q_reference_sim = reference.port_a.Q_flow
    "Direct nodal warp-conductor heat flow (W)";

equation
  connect(hotSide.port, cond.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));
  connect(hotSide.port, reference.port_a);
  connect(reference.port_b, coldSide.port);

  assert(noEvent(Q_sim > 0),
    "G10_supports_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );

  for i in 1:n loop
    assert(noEvent(abs(cond.T_node[i] - reference.T_node[i]) < 1e-9),
      "G10_Supports_Test: Wrapper nodal temperature differs from direct nodal model.");
  end for;

  assert(noEvent(abs(Q_sim - Q_reference_sim) < 1e-9),
    "G10_Supports_Test: Wrapper heat flow differs from direct nodal model.");

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.G10_Supports</code>.
        The test compares the support wrapper's nodal temperatures and heat flow against a
        directly instantiated <code>G10_Conductor_Nodal_Warp</code> with matching parameters.
      </p>
    </html>"));

end G10_Supports_Test;
