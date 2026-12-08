// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Min_T_Clamp_Input_Test
  "Sanity-check test for Min_T_Clamp_Input (conditional minimum temperature clamp with input setpoint)"

  import Modelica.Units.SI;

  parameter SI.Temperature Setpoint_T = 100 "Conditional temperature setpoint (K)";
  parameter SI.Temperature T_high = 100.1 "External temperature before the step (K)";
  parameter SI.Temperature T_low = 99.9 "External temperature after the step (K)";
  parameter SI.Time t_step = 0.5 "Step time (s)";

  CryogenicHeatExchange.Min_T_Clamp_Input src
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.RealExpression setpoint(y = if time < 0.8 then Setpoint_T else Setpoint_T + 0.2)
    annotation(Placement(transformation(origin = {-90, 40}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature extTemp
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.RealExpression T_step(
    y = if time < 0.3 then T_high else if time < 0.5 then Setpoint_T else if time < 0.7 then T_low else T_high)
    annotation(Placement(transformation(origin = {-90, 0}, extent = {{-10, -10}, {10, 10}})));

  // Outputs for Python CSV parsing
  output SI.Temperature T_port_sim = src.port.T "External port temperature (K)";
  output Real Rc_sim = src.switch1.y "ConvectiveResistor Rc chosen by the switch (K/W)";
  output SI.HeatFlowRate Q_sim = src.port.Q_flow "Heat flow into src from the external port (W)";
  output SI.Temperature T_set = setpoint.y;

equation
  connect(setpoint.y, src.SETPOINT_T)
    annotation(Line(points = {{-79, 40}, {-60, 40}, {-60, 2}, {-122, 2}}, color = {0, 0, 127}));
  connect(T_step.y, extTemp.T)
    annotation(Line(points = {{-79, 0}, {-72, 0}}, color = {0, 0, 127}));
  connect(extTemp.port, src.port)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));

  annotation(
    experiment(StartTime = 0, StopTime = 1, Interval = 0.01, Tolerance = 1e-8),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Min_T_Clamp_Input</code>. The setpoint is provided
        via a constant block and the external port temperature is stepped across the setpoint.
      </p>
    </html>"));

end Min_T_Clamp_Input_Test;
