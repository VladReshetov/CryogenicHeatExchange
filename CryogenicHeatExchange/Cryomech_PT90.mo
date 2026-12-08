within CryogenicHeatExchange;

class Cryomech_PT90
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces;
  import Modelica.Blocks;
  // Parameters
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature used to start the port temperature state";
  parameter SI.Frequency driveFrequency = 60 "Supported compressor frequency: 50 or 60 Hz";
  parameter SI.Temperature T_low = 32.0001 "Lower curve threshold (K)";
  parameter SI.Temperature T_high = 320 "Upper curve threshold (K)";
  // Inputs
  //
  // Boolean command input:
  //   true  -> cooler is enabled and applies cooling power according to the curve fit
  //   false -> cooler is disabled (zero heat flow)
  Blocks.Interfaces.BooleanInput On_Off(start = true) "On/off command for cooler" annotation(
    Placement(visible = true, transformation(origin = {-120, 0}, extent = {{-20, -20}, {20, 20}}, rotation = 0), iconTransformation(origin = {-120, 0}, extent = {{-20, -20}, {20, 20}}, rotation = 0)));
  // Public Variables (accessible for initialization)
  //
  // Expose the cold head temperature for initialization and plotting.
  // This model constrains T to equal the connected heat port temperature.
  SI.Temperature T(start = initial_temperature, displayUnit = "K") "Cold head temperature (equal to port.T)";
  SI.HeatFlowRate Q_capacity "Available cooling capacity";
  // Ports
  //
  // HeatPort_b convention: positive Q_flow flows INTO the component.
  // This model assigns port.Q_flow directly from an empirical capacity curve.
  Interfaces.HeatPort_b port annotation(
    Placement(visible = true, transformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}}, rotation = 0), iconTransformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
protected
  function interpolateCapacity
    input Real x;
    input Real table[:, 2];
    output Real y;
  algorithm
    y := table[1, 2];
    for i in 1:size(table, 1) - 1 loop
      if x >= table[i, 1] and x <= table[i + 1, 1] then
        y := table[i, 2] + (x - table[i, 1])*(table[i + 1, 2] - table[i, 2])/(table[i + 1, 1] - table[i, 1]);
      end if;
    end for;
  end interpolateCapacity;

  final parameter Real capacityTable50Hz[:, 2] = [30, 0; 33, 0; 35, 5; 40, 19; 45, 32.5; 50, 45; 55, 52.5; 60, 58; 65, 65; 70, 72; 75, 76; 80, 80];
  final parameter Real capacityTable[:, 2] = [32.0001, 0; 50, 48; 60, 65; 70, 77; 80, 90; 150, 104; 200, 106; 250, 107; 293.15, 109; 320, 110];
  final parameter SI.HeatFlowRate Q_50Hz_at_80 = 80;
  final parameter SI.HeatFlowRate Q_60Hz_at_80 = 90;
  Blocks.Tables.CombiTable1Ds capacityCurve(table = capacityTable, columns = {2}, smoothness = Blocks.Types.Smoothness.MonotoneContinuousDerivative1, extrapolation = Blocks.Types.Extrapolation.HoldLastPoint);
  SI.HeatFlowRate Q_50Hz;
  SI.HeatFlowRate Q_60Hz;
equation
  assert(noEvent(abs(driveFrequency - 50) < 1e-6 or abs(driveFrequency - 60) < 1e-6), "Cryomech_PT90 supports only 50 Hz or 60 Hz operation.");
// Port temperature defines the model temperature (algebraic coupling).
  T = port.T;
  capacityCurve.u = noEvent(min(max(T, T_low), T_high));
  Q_50Hz = interpolateCapacity(noEvent(min(max(T, 30), 80)), capacityTable50Hz);
  Q_60Hz = capacityCurve.y[1];
  Q_capacity = noEvent(if driveFrequency < 55 then if T <= 33 then 0 else if T <= 80 then max(0, Q_50Hz) else Q_50Hz_at_80*Q_60Hz/Q_60Hz_at_80 else if T <= T_low then 0 else Q_60Hz);
// Positive port.Q_flow enters the cooler and represents absorbed heat.
  port.Q_flow = if On_Off then Q_capacity else 0;
  annotation(
    Documentation(info = "<html><head></head><body><p>
This model represents 50 Hz and 60 Hz cooling-capacity curves for the Cryomech PT90 single-stage pulse-tube cryocooler. Select the compressor frequency with <code>driveFrequency</code>. The heat flow <code>port.Q_flow</code> is assigned from the cold-head temperature <code>T</code> (which is constrained to <code>port.T</code>).
</p>

<p>
<b>Model behavior:</b>
</p>
<ul>
  <li>If <code>On_Off = false</code>: <code>port.Q_flow = 0</code>.</li>
  <li>At 60 Hz, <code>On_Off = true</code> uses the monotone cubic Hermite curve through the ten 60 Hz reference points.</li>
  <li>At 50 Hz, <code>On_Off = true</code> uses piecewise-linear interpolation of the supplied manufacturer points from 30 K/0 W to 80 K/80 W, with zero capacity at and below 33 K.</li>
  <li>Above 80 K, the 50 Hz curve scales the 60 Hz curve by its 80 K capacity ratio: <code>Q(T) = 80 W * Q_60Hz(T) / 90 W</code>.</li>
  <li>The 60 Hz curve uses these bounds:
    <ul>
      <li>For <code>T &gt; 320 K</code>: the 320 K capacity of 110 W is held constant.</li>
      <li>For <code>32.0001 K ≤ T ≤ 320 K</code>: monotone cubic Hermite interpolation is applied to the ten reference points.</li>
      <li>For <code>T &lt; 32.0001 K</code>: <code>0</code>.</li>
    </ul>
  </li>
</ul>

<p>
The 50 Hz points up to 80 K are the supplied manufacturer values. The 60 Hz curve used for interpolation above 80 K. The 50 Hz curve above 80K is based on scaling of 150–320 K points obtained from HAA NRC, Canada measurements.</p>

<p>
<b>Reference:</b> Bluefors Cryocooler Technologies Inc., \"Cryomech Cryocooler Capacity Curve: PT90 with CPA2850,\" Syracuse, NY, USA, Tech. Datasheet, Jul. 28, 2025. [Online]. Available: <code>https://bluefors.com</code>.&nbsp;</p>

<p>
The Fritsch-Butland monotone cubic Hermite interpolation passes through all ten source points exactly, preserves the nondecreasing capacity trend, and has a continuous first derivative between table points. Temperatures outside the table range use the nearest endpoint capacity.
</p>

    </body></html>"),
    Diagram(coordinateSystem(preserveAspectRatio = true, extent = {{-100, -100}, {100, 100}}), graphics = {Rectangle(extent = {{-100, 100}, {100, -101}}, lineColor = {0, 0, 0}, pattern = LinePattern.None, fillColor = {159, 159, 223}, fillPattern = FillPattern.Backward), Line(points = {{-52, 0}, {56, 0}}, color = {191, 0, 0}, thickness = 0.5), Text(extent = {{0, 0}, {-100, -100}}, lineColor = {0, 0, 0}, textString = "K"), Polygon(points = {{52, -20}, {52, 20}, {90, 0}, {52, -20}}, lineColor = {191, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid)}),
    Icon(coordinateSystem(extent = {{-100, -100}, {100, 100}}, preserveAspectRatio = true, initialScale = 0.1, grid = {2, 2}), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Text(textColor = {52, 152, 219}, extent = {{-121, 162}, {119, 102}}, textString = "%name"), Text(origin = {52, -28}, textColor = {52, 152, 219}, extent = {{0, 0}, {-100, -100}}, textString = "PT90"), Line(points = {{0, -60}, {0, 60}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, -30}, {52, 30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, 30}, {52, -30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4)}),
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6, Interval = 0.002));
end Cryomech_PT90;
