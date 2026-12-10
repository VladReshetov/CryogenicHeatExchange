// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model CaF2_Conductor_Test "Checks CaF2 conductivity interpolation, geometry, and operating limit"
  import Modelica.Units.SI;
  parameter SI.Length length = 0.10 "Conductor length";
  parameter SI.Area A = 1e-4 "Conductor cross-sectional area";
  CryogenicHeatExchange.CaF2_Conductor cond_main(length = length, A = A);
  CryogenicHeatExchange.CaF2_Conductor cond_cryo(length = length, A = A);
  CryogenicHeatExchange.CaF2_Conductor cond_mid(length = length, A = A);
  CryogenicHeatExchange.CaF2_Conductor cond_warm(length = length, A = A);
  CryogenicHeatExchange.CaF2_Conductor cond_reverse(length = length, A = A);
  CryogenicHeatExchange.CaF2_Conductor probe_30(length = length, A = A);
  CryogenicHeatExchange.CaF2_Conductor probe_77_5(length = length, A = A);
  CryogenicHeatExchange.CaF2_Conductor probe_88(length = length, A = A);
  CryogenicHeatExchange.CaF2_Conductor probe_200(length = length, A = A);
  CryogenicHeatExchange.CaF2_Conductor probe_320(length = length, A = A);
  CryogenicHeatExchange.CaF2_Conductor probe_350(length = length, A = A);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature mainHot(T = 300);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature mainCold(T = 100);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature cryoHot(T = 60);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature cryoCold(T = 30);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature midHot(T = 150);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature midCold(T = 100);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature warmHot(T = 350);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature warmCold(T = 300);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature reverseHot(T = 100);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature reverseCold(T = 300);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath30(T = 30);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath77_5(T = 77.5);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath88(T = 88);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath200(T = 200);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath320(T = 320);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath350(T = 350);
  output SI.Temperature T_mean_main = cond_main.T_mean;
  output SI.ThermalConductivity k_main = cond_main.k_CaF2;
  output SI.ThermalConductance G_main = cond_main.G;
  output SI.HeatFlowRate Q_main = cond_main.Q_flow;
  output SI.Temperature T_mean_cryo = cond_cryo.T_mean;
  output SI.ThermalConductivity k_cryo = cond_cryo.k_CaF2;
  output SI.ThermalConductance G_cryo = cond_cryo.G;
  output SI.HeatFlowRate Q_cryo = cond_cryo.Q_flow;
  output SI.Temperature T_mean_mid = cond_mid.T_mean;
  output SI.ThermalConductivity k_mid = cond_mid.k_CaF2;
  output SI.ThermalConductance G_mid = cond_mid.G;
  output SI.HeatFlowRate Q_mid = cond_mid.Q_flow;
  output SI.Temperature T_mean_warm = cond_warm.T_mean;
  output SI.ThermalConductivity k_warm = cond_warm.k_CaF2;
  output SI.ThermalConductance G_warm = cond_warm.G;
  output SI.HeatFlowRate Q_warm = cond_warm.Q_flow;
  output SI.ThermalConductance G_reverse = cond_reverse.G;
  output SI.HeatFlowRate Q_reverse = cond_reverse.Q_flow;
  output SI.ThermalConductivity k_probe_30 = probe_30.k_CaF2;
  output SI.ThermalConductivity k_probe_77_5 = probe_77_5.k_CaF2;
  output SI.ThermalConductivity k_probe_88 = probe_88.k_CaF2;
  output SI.ThermalConductivity k_probe_200 = probe_200.k_CaF2;
  output SI.ThermalConductivity k_probe_320 = probe_320.k_CaF2;
  output SI.ThermalConductivity k_probe_350 = probe_350.k_CaF2;
equation
  connect(mainHot.port, cond_main.port_a);
  connect(cond_main.port_b, mainCold.port);
  connect(cryoHot.port, cond_cryo.port_a);
  connect(cond_cryo.port_b, cryoCold.port);
  connect(midHot.port, cond_mid.port_a);
  connect(cond_mid.port_b, midCold.port);
  connect(warmHot.port, cond_warm.port_a);
  connect(cond_warm.port_b, warmCold.port);
  connect(reverseHot.port, cond_reverse.port_a);
  connect(cond_reverse.port_b, reverseCold.port);
  connect(probe_30.port_a, bath30.port);
  connect(probe_30.port_b, bath30.port);
  connect(probe_77_5.port_a, bath77_5.port);
  connect(probe_77_5.port_b, bath77_5.port);
  connect(probe_88.port_a, bath88.port);
  connect(probe_88.port_b, bath88.port);
  connect(probe_200.port_a, bath200.port);
  connect(probe_200.port_b, bath200.port);
  connect(probe_320.port_a, bath320.port);
  connect(probe_320.port_b, bath320.port);
  connect(probe_350.port_a, bath350.port);
  connect(probe_350.port_b, bath350.port);
  assert(Q_main > 0 and Q_reverse < 0, "CaF2_Conductor_Test: heat-flow polarity must follow port_a.T - port_b.T.");
  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html><p>Test model for <code>CaF2_Conductor</code>. Fixed-temperature boundaries cover a cryogenic span, intermediate and warm intervals, the exact 350 K maximum boundary, and reversed heat-flow polarity. Isothermal probes check tabulated conductivity values and linear interpolation within the supplied table.</p><p>The Python reference independently integrates the piecewise-linear conductivity table across each boundary-temperature span and checks the resulting heat flow and effective conductance.</p></html>"));
end CaF2_Conductor_Test;
