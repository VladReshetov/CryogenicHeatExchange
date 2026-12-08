// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Al_Conductor_Nodal_6061_Apiezon_Test
  "Sanity-check test for Al_Conductor_Nodal_6061_Apiezon (with interface layers)"

  import Modelica.Units.SI;

  parameter SI.Length width(displayUnit = "mm") = 0.01 "Conductor width (mm)";
  parameter SI.Length length(displayUnit = "mm") = 0.10 "Total length (mm)";
  parameter SI.Length thickness(displayUnit = "mm") = 0.002 "Conductor thickness (mm)";
  parameter Integer n = 10 "Number of nodes";
  parameter SI.Temperature initial_temperature = 200 "Initial temperature (K)";

  parameter SI.Length interface_layer_thickness(displayUnit = "mm") = 7e-6 "Interface layer thickness (mm)";
  parameter SI.ThermalConductivity k_interface = 0.2 "Interface effective k (W/(m.K))";
  parameter SI.ThermalConductivity k_al_const = 167 "Al effective k (W/(m.K))";

  parameter SI.Temperature T_hot = 300 "Temperature at port_b (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_a (K)";

  CryogenicHeatExchange.Al_Conductor_Nodal_6061_Apiezon cond(
    width = width,
    length = length,
    thickness = thickness,
    n = n,
    initial_temperature = initial_temperature,
    contact_area_port_A = width * thickness,
    contact_area_port_B = width * thickness,
    interface_layer_thickness = interface_layer_thickness,
    k_interface = k_interface,
    k_al_const = k_al_const)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  output SI.HeatFlowRate Q_sim = cond.port_b.Q_flow "Heat flow into model at hot port (W)";

equation
  connect(hotSide.port, cond.port_b)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_a, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "Al_Conductor_Nodal_6061_Apiezon_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );

  annotation(
    experiment(StartTime = 0, StopTime = 2000, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Al_Conductor_Nodal_6061_Apiezon</code>. The
        Python script compares the simulation to the equivalent series resistance
        \\(R = R_{Al} + R_{int,A} + R_{int,B}\\).
      </p>
    </html>"));

end Al_Conductor_Nodal_6061_Apiezon_Test;
