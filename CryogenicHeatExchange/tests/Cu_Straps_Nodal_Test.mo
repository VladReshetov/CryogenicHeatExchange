// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Cu_Straps_Nodal_Test
  "Sanity-check test for Cu_Straps_Nodal (nodal strap with ApiezonN interfaces)"

  import Modelica.Units.SI;

  parameter SI.Length width(displayUnit = "mm") = 0.01 "Strap width (mm)";
  parameter SI.Length length(displayUnit = "mm") = 0.10 "Total strap length (mm)";
  parameter SI.Length thickness(displayUnit = "mm") = 0.002 "Strap thickness (mm)";
  parameter Integer n = 10 "Number of nodal thermal nodes";

  parameter SI.Area contact_area(displayUnit = "mm2") = width * thickness "Greased contact area at each end (mm2)";
  parameter SI.Length interface_layer_thickness(displayUnit = "mm") = 7e-6 "Grease layer thickness (mm)";

  parameter SI.Temperature T_hot = 300 "Temperature at port_b (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_a (K)";

  CryogenicHeatExchange.Cu_Straps_Nodal cond(
    width = width,
    length = length,
    thickness = thickness,
    n = n,
    RRR = 100,
    contact_area_port_A = contact_area,
    contact_area_port_B = contact_area,
    interface_layer_thickness = interface_layer_thickness,
    initial_temperature = (T_hot + T_cold)/2)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  // Output for Python CSV parsing
  output SI.HeatFlowRate Q_sim = cond.port_b.Q_flow "Heat flow into model at hot port (W)";

equation
  connect(hotSide.port, cond.port_b)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_a, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  assert(noEvent(Q_sim > 0),
    "Cu_Straps_Nodal_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );

  annotation(
    experiment(StartTime = 0, StopTime = 1000, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Cu_Straps_Nodal</code>. A nodal copper strap
        (RRR=100 correlation) is placed between two fixed temperatures with Apiezon N interface
        layers at both ends.
      </p>
      <p>
        The companion Python script solves an equivalent 1D series network (grease layers +
        copper segments) using the same per-segment law Q = (k(T_avg) * A / L) * dT.
      </p>
    </html>"));

end Cu_Straps_Nodal_Test;
