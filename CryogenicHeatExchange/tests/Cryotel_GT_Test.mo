// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Cryotel_GT_Test
  "Sanity-check test for Cryotel_GT (cooling curve + enable)"

  import Modelica.Units.SI;

  parameter SI.Temperature T_test = 150 "Test temperature (K)";

  CryogenicHeatExchange.Cryotel_GT cooler
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath(T = T_test)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.BooleanStep on_cmd(startTime = 0.5, startValue = false)
    annotation(Placement(transformation(origin = {-60, 40}, extent = {{-10, -10}, {10, 10}})));

  output SI.HeatFlowRate Q_sim = cooler.port.Q_flow "Cooler applied heat flow (W)";

equation
  connect(bath.port, cooler.port)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(on_cmd.y, cooler.onOff)
    annotation(Line(points = {{-49, 40}, {-20, 40}, {-20, 0}, {-10, 0}}, color = {255, 0, 255}));

  // Before enable: Q must be 0.
  assert(noEvent(time >= 0.5 or abs(Q_sim) < 1e-9),
    "Cryotel_GT_Test: Expected Q_sim = 0 before enabling.");

  // After enable: cooling must be non-negative.
  assert(noEvent(time < 0.5 or Q_sim >= 0),
    "Cryotel_GT_Test: Expected Q_sim >= 0 after enabling.");

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-8),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Cryotel_GT</code>. The port temperature is held
        at <code>T_test</code> using a fixed-temperature bath. The enable signal is stepped from false to
        true at 0.5 s. The Python script compares the final heat flow to the polynomial reference.
      </p>
    </html>"));

end Cryotel_GT_Test;
