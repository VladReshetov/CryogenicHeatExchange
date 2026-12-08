within CryogenicHeatExchange.tests;

model Cryomech_AL230_Test "Regression of AL230 frequency curves, warm extension, and enable command"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter SI.Temperature T_test = 200 "Test temperature";
  parameter SI.Temperature sampleTemperatures[:] = {10, 16.999999, 17, 17.5, 18, 18.5, 19, 19.5, 20, 22.5, 25, 27.5, 30, 32.5, 35, 37.5, 40, 42.5, 45, 47.25, 49.499999, 49.5, 49.500001, 60, 80, 100, 150, 200, 250, 300, 310};
  final parameter Integer n = size(sampleTemperatures, 1);
  CryogenicHeatExchange.Cryomech_AL230 cooler annotation(
    Placement(transformation(extent = {{-10, -10}, {10, 10}})));
  CryogenicHeatExchange.Cryomech_AL230 cooler_50Hz(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_AL230 samples_60Hz[n](each driveFrequency = 60);
  CryogenicHeatExchange.Cryomech_AL230 samples_50Hz[n](each driveFrequency = 50);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature sampleBaths_60Hz[n](T = sampleTemperatures);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature sampleBaths_50Hz[n](T = sampleTemperatures);
  Modelica.Blocks.Sources.BooleanConstant enabled(k = true);
  Modelica.Blocks.Sources.BooleanConstant off(k = false);
  CryogenicHeatExchange.Cryomech_AL230 disabled_60Hz;
  CryogenicHeatExchange.Cryomech_AL230 disabled_50Hz(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_AL230 capped[2](driveFrequency = {60, 50}, each T_max_supported = 100);
  CryogenicHeatExchange.Cryomech_AL230 modifiedRatio[2](driveFrequency = {60, 50}, each warmPlateauRatio = 3);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature cappedBath[2](each T = 310);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath(T = T_test) annotation(
    Placement(transformation(origin = {-56, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Sources.BooleanStep on_cmd(startTime = 0.5, startValue = false) annotation(
    Placement(transformation(origin = {-60, 40}, extent = {{-10, -10}, {10, 10}})));
  output SI.HeatFlowRate Q_sim = cooler.port.Q_flow "Cooler applied heat flow (W)";
  output SI.HeatFlowRate Q_60Hz_sim = cooler.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_sim = cooler_50Hz.port.Q_flow;
  output SI.HeatFlowRate Q_capacity_60Hz = cooler.Q_capacity;
  output SI.HeatFlowRate Q_capacity_50Hz = cooler_50Hz.Q_capacity;
  output SI.HeatFlowRate Q_rating_60Hz_30K = samples_60Hz[13].Q_capacity;
  output SI.HeatFlowRate Q_rating_50Hz_30K = samples_50Hz[13].Q_capacity;
  output SI.HeatFlowRate Q_samples_60Hz[n] = samples_60Hz.port.Q_flow;
  output SI.HeatFlowRate Q_samples_50Hz[n] = samples_50Hz.port.Q_flow;
  output SI.HeatFlowRate Q_sample_capacity_60Hz[n] = samples_60Hz.Q_capacity;
  output SI.HeatFlowRate Q_sample_capacity_50Hz[n] = samples_50Hz.Q_capacity;
  output SI.HeatFlowRate Q_off_60Hz = disabled_60Hz.port.Q_flow;
  output SI.HeatFlowRate Q_off_50Hz = disabled_50Hz.port.Q_flow;
  output SI.HeatFlowRate Q_off_capacity_60Hz = disabled_60Hz.Q_capacity;
  output SI.HeatFlowRate Q_off_capacity_50Hz = disabled_50Hz.Q_capacity;
  output SI.HeatFlowRate Q_capped[2] = capped.port.Q_flow;
  output SI.HeatFlowRate Q_capped_capacity[2] = capped.Q_capacity;
  output SI.HeatFlowRate Q_ratio[2] = modifiedRatio.port.Q_flow;
  output SI.HeatFlowRate Q_ratio_capacity[2] = modifiedRatio.Q_capacity;
equation
  for i in 1:n loop
    connect(sampleBaths_60Hz[i].port, samples_60Hz[i].port);
    connect(sampleBaths_50Hz[i].port, samples_50Hz[i].port);
    connect(enabled.y, samples_60Hz[i].On_Off);
    connect(enabled.y, samples_50Hz[i].On_Off);
    assert(noEvent(Q_samples_60Hz[i] >= 0 and Q_samples_50Hz[i] >= 0), "AL230 sample heat flows must be nonnegative.");
  end for;
  for i in 1:2 loop
    connect(cappedBath[i].port, capped[i].port);
    connect(enabled.y, capped[i].On_Off);
    connect(bath.port, modifiedRatio[i].port);
    connect(enabled.y, modifiedRatio[i].On_Off);
  end for;
  connect(bath.port, cooler_50Hz.port);
  connect(on_cmd.y, cooler_50Hz.On_Off);
  connect(bath.port, disabled_60Hz.port);
  connect(bath.port, disabled_50Hz.port);
  connect(off.y, disabled_60Hz.On_Off);
  connect(off.y, disabled_50Hz.On_Off);
  connect(bath.port, cooler.port) annotation(
    Line(points = {{-46, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(on_cmd.y, cooler.On_Off) annotation(
    Line(points = {{-49, 40}, {-20, 40}, {-20, 0}, {-10, 0}}, color = {255, 0, 255}));
  assert(noEvent(time >= 0.5 or (abs(Q_sim) < 1e-9 and abs(Q_50Hz_sim) < 1e-9)), "AL230 heat flows must be zero before enabling at both frequencies.");
  assert(noEvent(not on_cmd.y or (abs(Q_sim - Q_capacity_60Hz) < 1e-9 and abs(Q_50Hz_sim - Q_capacity_50Hz) < 1e-9)), "AL230 enabled heat flows must equal available capacity at both frequencies.");
  assert(noEvent(abs(Q_off_60Hz) < 1e-9 and abs(Q_off_50Hz) < 1e-9), "AL230 disabled heat flows must remain zero.");
  assert(noEvent(abs(Q_off_capacity_60Hz - Q_capacity_60Hz) < 1e-9 and abs(Q_off_capacity_50Hz - Q_capacity_50Hz) < 1e-9), "AL230 available capacity must not depend on the enable command.");
  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-8),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Cryomech_AL230</code>. The enable signal is stepped
         at 0.5 s for both frequencies. The Python reference checks manufacturer knots, PCHIP interior
         probes, the slope-matched exponential join and warm extension, upper holding, disabled
         heat flow and available capacity, a reduced upper limit, and a modified plateau ratio.
      </p>
    </html>"));
end Cryomech_AL230_Test;
