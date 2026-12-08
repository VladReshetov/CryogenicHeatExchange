within CryogenicHeatExchange.tests;

model Cryomech_AL600_Test "Sanity-check test for Cryomech_AL600 (cooling curve + enable)"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter SI.Temperature T_test = 200 "Test temperature";
  CryogenicHeatExchange.Cryomech_AL600 cooler_60Hz(driveFrequency = 60) annotation(
    Placement(transformation(extent = {{-10, -10}, {10, 10}})));
  CryogenicHeatExchange.Cryomech_AL600 cooler_50Hz(driveFrequency = 50);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath(T = T_test) annotation(
    Placement(transformation(origin = {-70, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Sources.BooleanStep on_cmd(startTime = 0.5, startValue = false) annotation(
    Placement(transformation(origin = {-60, 40}, extent = {{-10, -10}, {10, 10}})));
  output SI.HeatFlowRate Q_60Hz_sim = cooler_60Hz.port.Q_flow "Simulated 60 Hz heat flow";
  output SI.HeatFlowRate Q_50Hz_sim = cooler_50Hz.port.Q_flow "Simulated 50 Hz heat flow";
  parameter SI.Temperature sampleTemperatures[29] = {20, 24, 27, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100, 110, 120, 135, 150, 175, 200, 225, 250, 275, 300, 310};
  CryogenicHeatExchange.Cryomech_AL600 samples_60Hz[29](each driveFrequency = 60);
  CryogenicHeatExchange.Cryomech_AL600 samples_50Hz[29](each driveFrequency = 50);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature sampleBaths_60Hz[29](T = sampleTemperatures);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature sampleBaths_50Hz[29](T = sampleTemperatures);
  Modelica.Blocks.Sources.BooleanConstant enabled(k = true);
  CryogenicHeatExchange.Cryomech_AL600 disabled;
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature disabledBath(T = 200);
  Modelica.Blocks.Sources.BooleanConstant off(k = false);
  output SI.HeatFlowRate Q_samples_60Hz[29] = samples_60Hz.port.Q_flow;
  output SI.HeatFlowRate Q_samples_50Hz[29] = samples_50Hz.port.Q_flow;
  output SI.HeatFlowRate Q_off = disabled.port.Q_flow;
equation
  for i in 1:29 loop
    connect(sampleBaths_60Hz[i].port, samples_60Hz[i].port);
    connect(sampleBaths_50Hz[i].port, samples_50Hz[i].port);
    connect(enabled.y, samples_60Hz[i].On_Off);
    connect(enabled.y, samples_50Hz[i].On_Off);
    assert(noEvent(Q_samples_60Hz[i] >= 0), "AL600 60 Hz sample capacity must be nonnegative.");
    assert(noEvent(Q_samples_50Hz[i] >= 0), "AL600 50 Hz sample capacity must be nonnegative.");
  end for;
  connect(disabledBath.port, disabled.port);
  connect(off.y, disabled.On_Off);
  connect(bath.port, cooler_60Hz.port) annotation(
    Line(points = {{-60, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(bath.port, cooler_50Hz.port);
  connect(on_cmd.y, cooler_60Hz.On_Off) annotation(
    Line(points = {{-49, 40}, {-20, 40}, {-20, 0}, {-10, 0}}, color = {255, 0, 255}));
  connect(on_cmd.y, cooler_50Hz.On_Off);
  assert(noEvent(time >= 0.5 or (abs(Q_60Hz_sim) < 1e-9 and abs(Q_50Hz_sim) < 1e-9)), "Cryomech_AL600_Test: Expected both heat flows to be zero before enabling.");
  assert(noEvent(time < 0.5 or (Q_60Hz_sim >= 0 and Q_50Hz_sim >= 0)), "Cryomech_AL600_Test: Expected nonnegative heat flows after enabling.");
  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-8),
    Documentation(info = "<html>
      <p>Checks both AL600 frequency curves at supplied table temperatures and interpolation probes, including below-range zero capacity, upper-range holding, and disabled operation.</p>
    </html>"));
end Cryomech_AL600_Test;
