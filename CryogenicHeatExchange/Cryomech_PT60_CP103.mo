within CryogenicHeatExchange;

model Cryomech_PT60_CP103
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces;
  import Modelica.Blocks;
  parameter SI.Temperature initial_temperature = 293.15 "Initial cold-head temperature";
  parameter SI.Frequency driveFrequency = 60 "Supported compressor frequency: 50 or 60 Hz";
  Blocks.Interfaces.BooleanInput On_Off(start = true) "On/off command for cooler" annotation(
    Placement(visible = true, transformation(origin = {-120, 0}, extent = {{-20, -20}, {20, 20}}, rotation = 0), iconTransformation(origin = {-120, 0}, extent = {{-20, -20}, {20, 20}}, rotation = 0)));
  SI.Temperature T(start = initial_temperature, displayUnit = "K") "Cold-head temperature";
  SI.HeatFlowRate Q_capacity "Available cooling capacity";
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

  final parameter Real capacityTable[:, 2] = if driveFrequency > 55 then [33, 0; 40, 14; 50, 34; 55, 40; 60, 44; 65, 48.65; 70, 53; 75, 56.57; 80, 60] else [33, 0; 40, 10; 50, 24; 55, 29.6; 60, 34; 65, 38.13; 70, 42; 75, 46.02; 80, 50];
  final parameter SI.HeatFlowRate Q_at_80 = if driveFrequency > 55 then 60 else 50;
  final parameter SI.HeatFlowRate Q_PT90_at_80 = 90;
  final parameter SI.Temperature T_PT90_high = 320;
  final parameter Real pt90CapacityTable[:, 2] = [32.0001, 0; 50, 48; 60, 65; 70, 77; 80, 90; 150, 104; 200, 106; 250, 107; 293.15, 109; 320, 110];
  Blocks.Tables.CombiTable1Ds pt90CapacityCurve(table = pt90CapacityTable, columns = {2}, smoothness = Blocks.Types.Smoothness.MonotoneContinuousDerivative1, extrapolation = Blocks.Types.Extrapolation.HoldLastPoint);
  SI.HeatFlowRate Q_vendor;
  SI.HeatFlowRate Q_PT90;
equation
  assert(noEvent(abs(driveFrequency - 50) < 1e-6 or abs(driveFrequency - 60) < 1e-6), "Cryomech_PT60_CP103 supports only 50 Hz or 60 Hz operation.");
  T = port.T;
  Q_vendor = interpolateCapacity(noEvent(min(max(T, 33), 80)), capacityTable);
  pt90CapacityCurve.u = noEvent(min(max(T, 80), T_PT90_high));
  Q_PT90 = pt90CapacityCurve.y[1];
  Q_capacity = noEvent(if T <= 33 then 0 else if T <= 80 then max(0, Q_vendor) else Q_at_80*Q_PT90/Q_PT90_at_80);
  port.Q_flow = if On_Off then Q_capacity else 0;
  annotation(
    Documentation(info = "<html><head></head><body><p>Temperature-dependent cooling-capacity model for the Cryomech PT60 pulse-tube cold head with CP103 compressor.</p>
      <p>The 33 K to 80 K curves are represented as piecewise-linear 50 Hz and 60 Hz capacity tables.&nbsp;</p>
      <p>Below 33 K the available capacity is zero. Above 80 K, where the PT60 document provides no data, the Cryomech PT90 monotone cubic Hermite table from <code>references/Cryomech PT90 capacity curve.pdf</code> is used as an estimate and scaled to the selected PT60 table value at 80 K:</p>
      <p><code>Q_PT60(T) = Q_PT60(80 K) * Q_PT90(T) / Q_PT90(80 K)</code>.</p>
      <p>The extrapolated region is an engineering estimate rather than manufacturer-certified PT60 performance. Positive <code>port.Q_flow</code> is heat absorbed by the enabled cooler.<br><br><b style=\"font-family: 'MS Shell Dlg 2'; font-size: 12px;\">Reference:</b><span style=\"font-family: 'MS Shell Dlg 2'; font-size: 12px;\">&nbsp;Bluefors Cryocooler Technologies Inc., \"</span><font face=\"MS Shell Dlg 2\">JULY 28, 2025 | PT60 WITH CP103 CRYOCOOLER CAPACITY CURVE&nbsp;</font><span style=\"font-family: 'MS Shell Dlg 2'; font-size: 12px;\">,\" Syracuse, NY, USA, Tech. Datasheet, Jul. 28, 2025. [Online]. Available:&nbsp;</span><code style=\"font-size: 12px;\">https://bluefors.com</code><span style=\"font-family: 'MS Shell Dlg 2'; font-size: 12px;\">.&nbsp;</span></p>
    </body></html>"),
    Diagram(coordinateSystem(preserveAspectRatio = true, extent = {{-100, -100}, {100, 100}}), graphics = {Rectangle(extent = {{-100, 100}, {100, -100}}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, radius = 20), Line(points = {{-52, 0}, {56, 0}}, color = {191, 0, 0}, thickness = 0.5), Polygon(points = {{52, -20}, {52, 20}, {90, 0}, {52, -20}}, lineColor = {191, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid)}),
    Icon(coordinateSystem(extent = {{-100, -100}, {100, 100}}, preserveAspectRatio = true, initialScale = 0.1, grid = {2, 2}), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Text(textColor = {52, 152, 219}, extent = {{-121, 162}, {119, 102}}, textString = "%name"), Text(origin = {52, -28}, textColor = {52, 152, 219}, extent = {{0, 0}, {-100, -100}}, textString = "PT60"), Line(points = {{0, -60}, {0, 60}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, -30}, {52, 30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, 30}, {52, -30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4)}),
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-8, Interval = 0.002));
end Cryomech_PT60_CP103;
