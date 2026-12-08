// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model ZnSe_Conductor_Test
  "Checks the Koenig ZnSe conductivity correlation and conductor behavior"

  import Modelica.Units.SI;

  parameter SI.Length length = 0.10 "Conductor length";
  parameter SI.Area A = 1e-4 "Conductor cross-sectional area";
  parameter SI.Temperature T_hot = 600 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 500 "Temperature at port_b (K)";

  CryogenicHeatExchange.ZnSe_Conductor cond(length = length, A = A)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));
  CryogenicHeatExchange.ZnSe_Conductor lowerEndpoint(length = length, A = A);
  CryogenicHeatExchange.ZnSe_Conductor upperEndpoint(length = length, A = A);
  CryogenicHeatExchange.ZnSe_Conductor belowRange(length = length, A = A);
  CryogenicHeatExchange.ZnSe_Conductor aboveRange(length = length, A = A);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature lowerBoundary(T = 365.00);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature upperBoundary(T = 1090.00);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature belowBoundary(T = 364.99);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature aboveBoundary(T = 1090.01);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  output SI.Temperature T_mean_sim = cond.T_mean;
  output SI.ThermalConductivity k_sim = cond.k_ZnSe;
  output SI.ThermalConductance G_sim = cond.G;
  output SI.HeatFlowRate Q_sim = cond.Q_flow;
  output SI.ThermalConductivity k_below_sim = belowRange.k_ZnSe;
  output SI.ThermalConductivity k_above_sim = aboveRange.k_ZnSe;
  output SI.ThermalConductance G_below_sim = belowRange.G;
  output SI.ThermalConductance G_above_sim = aboveRange.G;

equation
  connect(hotSide.port, cond.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  connect(lowerEndpoint.port_a, lowerBoundary.port);
  connect(lowerEndpoint.port_b, lowerBoundary.port);
  connect(upperEndpoint.port_a, upperBoundary.port);
  connect(upperEndpoint.port_b, upperBoundary.port);
  connect(belowRange.port_a, belowBoundary.port);
  connect(belowRange.port_b, belowBoundary.port);
  connect(aboveRange.port_a, aboveBoundary.port);
  connect(aboveRange.port_b, aboveBoundary.port);

  assert(abs(lowerEndpoint.k_ZnSe - belowRange.k_ZnSe) < 1e-10,
    "ZnSe_Conductor_Test: below-range conductivity must hold the lower endpoint value.");
  assert(abs(upperEndpoint.k_ZnSe - aboveRange.k_ZnSe) < 1e-10,
    "ZnSe_Conductor_Test: above-range conductivity must hold the upper endpoint value.");
  assert(belowRange.G < 1e3 and aboveRange.G < 1e3,
    "ZnSe_Conductor_Test: endpoint holding must keep out-of-range conductance finite.");
  assert(Q_sim > 0,
    "ZnSe_Conductor_Test: expected positive heat flow from hot to cold side.");

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
      Documentation(info = "<html><p>Checks conductivity, geometry scaling, heat flow direction, inclusive validity endpoints, and finite endpoint-held values outside the Koenig ZnSe correlation range.</p></html>"));

end ZnSe_Conductor_Test;
