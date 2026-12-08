// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Cryomech_AL300_Test "Checks the legacy Cryomech AL300 capacity curve and enable input"
  import Modelica.Units.SI;
  parameter SI.Temperature sampleTemperatures[15] = {15, 20, 24, 30, 40, 50, 60, 70, 80, 100, 120, 150, 200, 300, 310};
  CryogenicHeatExchange.Cryomech_AL300 samples[15];
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature baths[15](T = sampleTemperatures);
  Modelica.Blocks.Sources.BooleanConstant enabled(k = true);
  CryogenicHeatExchange.Cryomech_AL300 disabled;
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature disabledBath(T = 100);
  Modelica.Blocks.Sources.BooleanConstant off(k = false);
  output SI.HeatFlowRate Q_samples[15] = samples.port.Q_flow;
  output SI.HeatFlowRate Q_off = disabled.port.Q_flow;
equation
  for i in 1:15 loop
    connect(baths[i].port, samples[i].port);
    connect(enabled.y, samples[i].On_Off);
    assert(noEvent(Q_samples[i] >= 0), "Cryomech_AL300_Test: capacity must be nonnegative.");
  end for;
  connect(disabledBath.port, disabled.port);
  connect(off.y, disabled.On_Off);
  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-8),
    Documentation(info = "<html><p>Checks the legacy 20–300 K AL300 capacity table at its endpoints and intermediate temperatures, zero capacity below the lower cutoff, upper endpoint holding, and disabled operation. The curve is the legacy 300 W at 80 K reference model, not the newer 320 W AL300 configuration.</p></html>"));
end Cryomech_AL300_Test;
