// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Indium_Conductor_Test
  "Check Indium_Conductor tabulated conductivity and lumped heat-flow behavior"

  import Modelica.Units.SI;

  parameter SI.Length length(displayUnit = "mm") = 0.10 "Conductor length (m)";
  parameter SI.Area A(displayUnit = "mm2") = 1e-4 "Conductor cross-sectional area (m2)";
  parameter SI.Temperature T_hot = 200 "Hot boundary temperature of the reference conductor (K)";
  parameter SI.Temperature T_cold = 100 "Cold boundary temperature of the reference conductor (K)";

  CryogenicHeatExchange.Indium_Conductor cond_main(length = length, A = A)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));
  CryogenicHeatExchange.Indium_Conductor cond_mid(length = length, A = A);
  CryogenicHeatExchange.Indium_Conductor cond_cryo(length = length, A = A);
  CryogenicHeatExchange.Indium_Conductor cond_peak(length = length, A = A);
  CryogenicHeatExchange.Indium_Conductor cond_hot(length = length, A = A);
  CryogenicHeatExchange.Indium_Conductor cond_rev(length = length, A = A);

  CryogenicHeatExchange.Indium_Conductor k_probe_2(length = length, A = A);
  CryogenicHeatExchange.Indium_Conductor k_probe_75(length = length, A = A);
  CryogenicHeatExchange.Indium_Conductor k_probe_130(length = length, A = A);
  CryogenicHeatExchange.Indium_Conductor k_probe_364(length = length, A = A);

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature midHot(T = 145);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature midCold(T = 5);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature cryoHot(T = 20);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature cryoCold(T = 10);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature peakHot(T = 3);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature peakCold(T = 1);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotHigh(T = 429.784);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotLow(T = 300);

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath_2(T = 2);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath_75(T = 75);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath_130(T = 130);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath_364(T = 364.892);

equation
  connect(hotSide.port, cond_main.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond_main.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));
  connect(midHot.port, cond_mid.port_a);
  connect(cond_mid.port_b, midCold.port);
  connect(cryoHot.port, cond_cryo.port_a);
  connect(cond_cryo.port_b, cryoCold.port);
  connect(peakHot.port, cond_peak.port_a);
  connect(cond_peak.port_b, peakCold.port);
  connect(hotHigh.port, cond_hot.port_a);
  connect(cond_hot.port_b, hotLow.port);
  connect(coldSide.port, cond_rev.port_a);
  connect(cond_rev.port_b, hotSide.port);
  connect(bath_2.port, k_probe_2.port_a);
  connect(k_probe_2.port_b, bath_2.port);
  connect(bath_75.port, k_probe_75.port_a);
  connect(k_probe_75.port_b, bath_75.port);
  connect(bath_130.port, k_probe_130.port_a);
  connect(k_probe_130.port_b, bath_130.port);
  connect(bath_364.port, k_probe_364.port_a);
  connect(k_probe_364.port_b, bath_364.port);

  assert(noEvent(cond_main.Q_flow > 0), "Indium_Conductor_Test: Expected positive heat flow from hot to cold side (cond_main.Q_flow > 0).");
  assert(noEvent(cond_rev.Q_flow < 0), "Indium_Conductor_Test: Expected negative heat flow with reversed port temperatures (cond_rev.Q_flow < 0).");

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>Test model for <code>CryogenicHeatExchange.Indium_Conductor</code>. Each conductor is held between two fixed-temperature sources, so every case is steady state and the tabulated conductivity is evaluated at the exact port average temperature.</p>
      <p>Scenarios cover the peak region (3 K and 1 K), a cryogenic step (20 K and 10 K), the reference span (200 K and 100 K), a wide mid-range span (145 K and 5 K), and the high-end solid range (429.784 K and 300 K). Four isothermal probes hold both ports at 2 K, 75 K, 130 K, and 364.892 K so that their conductance checks interpolation between table nodes, and a sixth conductor joins the reference baths in reverse order to check the heat-flow sign convention.</p>
      <p>The companion Python script recomputes <code>k(T)</code> from the same published table with independent piecewise-linear interpolation, then compares <code>T_avg</code>, <code>G</code>, and <code>Q_flow</code> for each instance (conductivity is gated through <code>G = k*A/L</code>), and reports the error of the mean-temperature approximation against the exact integral <code>Q = (A/L)*integral(k dT)</code>.</p>
    </html>")
  );

end Indium_Conductor_Test;
