within CryogenicHeatExchange.tests;

// SPDX-License-Identifier: BSD-3-Clause

model Cryomech_PT60_CP103_Test
  import Modelica.Units.SI;

  CryogenicHeatExchange.Cryomech_PT60_CP103 cooler60_40(driveFrequency = 60);
  CryogenicHeatExchange.Cryomech_PT60_CP103 cooler60_50(driveFrequency = 60);
  CryogenicHeatExchange.Cryomech_PT60_CP103 cooler60_75(driveFrequency = 60);
  CryogenicHeatExchange.Cryomech_PT60_CP103 cooler60_80(driveFrequency = 60);
  CryogenicHeatExchange.Cryomech_PT60_CP103 cooler60_100(driveFrequency = 60);
  CryogenicHeatExchange.Cryomech_PT60_CP103 cooler50_40(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT60_CP103 cooler50_50(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT60_CP103 cooler50_75(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT60_CP103 cooler50_80(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT60_CP103 cooler50_100(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT60_CP103 coolerOff(driveFrequency = 60);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath60_40(T = 40);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath60_50(T = 50);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath60_75(T = 75);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath60_80(T = 80);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath60_100(T = 100);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50_40(T = 40);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50_50(T = 50);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50_75(T = 75);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50_80(T = 80);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50_100(T = 100);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bathOff(T = 80);
  Modelica.Blocks.Sources.BooleanConstant enabled(k = true);
  Modelica.Blocks.Sources.BooleanConstant disabled(k = false);
  output SI.HeatFlowRate Q60_40 = cooler60_40.port.Q_flow;
  output SI.HeatFlowRate Q60_50 = cooler60_50.port.Q_flow;
  output SI.HeatFlowRate Q60_75 = cooler60_75.port.Q_flow;
  output SI.HeatFlowRate Q60_80 = cooler60_80.port.Q_flow;
  output SI.HeatFlowRate Q60_100 = cooler60_100.port.Q_flow;
  output SI.HeatFlowRate Q50_40 = cooler50_40.port.Q_flow;
  output SI.HeatFlowRate Q50_50 = cooler50_50.port.Q_flow;
  output SI.HeatFlowRate Q50_75 = cooler50_75.port.Q_flow;
  output SI.HeatFlowRate Q50_80 = cooler50_80.port.Q_flow;
  output SI.HeatFlowRate Q50_100 = cooler50_100.port.Q_flow;
  output SI.HeatFlowRate Q_off = coolerOff.port.Q_flow;

equation
  connect(bath60_40.port, cooler60_40.port);
  connect(bath60_50.port, cooler60_50.port);
  connect(bath60_75.port, cooler60_75.port);
  connect(bath60_80.port, cooler60_80.port);
  connect(bath60_100.port, cooler60_100.port);
  connect(bath50_40.port, cooler50_40.port);
  connect(bath50_50.port, cooler50_50.port);
  connect(bath50_75.port, cooler50_75.port);
  connect(bath50_80.port, cooler50_80.port);
  connect(bath50_100.port, cooler50_100.port);
  connect(bathOff.port, coolerOff.port);
  connect(enabled.y, cooler60_40.On_Off);
  connect(enabled.y, cooler60_50.On_Off);
  connect(enabled.y, cooler60_75.On_Off);
  connect(enabled.y, cooler60_80.On_Off);
  connect(enabled.y, cooler60_100.On_Off);
  connect(enabled.y, cooler50_40.On_Off);
  connect(enabled.y, cooler50_50.On_Off);
  connect(enabled.y, cooler50_75.On_Off);
  connect(enabled.y, cooler50_80.On_Off);
  connect(enabled.y, cooler50_100.On_Off);
  connect(disabled.y, coolerOff.On_Off);

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-8),
    Documentation(info = "<html><p>Samples both manufacturer PT60/CP103 frequency curves and the PT90-scaled extrapolation above 80 K.</p></html>"));
end Cryomech_PT60_CP103_Test;
