within CryogenicHeatExchange;

model Cryomech_AL300 "Temperature-dependent capacity model for a Cryomech AL300 stage"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature for the local temperature variable and thermal port" annotation(
    Dialog(group = "Initialization"));
  parameter SI.Temperature T_min_supported = 20 "Lower temperature cutoff below which capacity is zero" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  parameter SI.Temperature T_max_supported = 300 "Upper temperature limit for the capacity curve" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.never) "Cold-head temperature from the thermal port";
  SI.HeatFlowRate Q_capacity "Available cooling capacity";
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port(T(start = initial_temperature)) "Thermal port prescribing the fitted capacity heat flow" annotation(
    Placement(visible = true, transformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}}, rotation = 0), iconTransformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
  Modelica.Blocks.Interfaces.BooleanInput On_Off(start = false) "Enables the capacity correlation when true" annotation(
    Placement(visible = true, transformation(origin = {-120, 0}, extent = {{-20, -20}, {20, 20}}, rotation = 0), iconTransformation(origin = {-120, 0}, extent = {{-20, -20}, {20, 20}}, rotation = 0)));
protected
  function pchipSlopes
    input Real table[:, 2];
    output Real slopes[size(table, 1)];
  protected
    Integer n;
    Real h[size(table, 1) - 1];
    Real delta[size(table, 1) - 1];
    Real w1;
    Real w2;
  algorithm
    n := size(table, 1);
    for i in 1:n - 1 loop
      h[i] := table[i + 1, 1] - table[i, 1];
      delta[i] := (table[i + 1, 2] - table[i, 2])/h[i];
    end for;
    for i in 2:n - 1 loop
      if delta[i - 1]*delta[i] <= 0 then
        slopes[i] := 0;
      else
        w1 := 2*h[i] + h[i - 1];
        w2 := h[i] + 2*h[i - 1];
        slopes[i] := (w1 + w2)/(w1/delta[i - 1] + w2/delta[i]);
      end if;
    end for;
    slopes[1] := ((2*h[1] + h[2])*delta[1] - h[1]*delta[2])/(h[1] + h[2]);
    if slopes[1]*delta[1] <= 0 then
      slopes[1] := 0;
    elseif delta[1]*delta[2] < 0 and abs(slopes[1]) > 3*abs(delta[1]) then
      slopes[1] := 3*delta[1];
    end if;
    slopes[n] := ((2*h[n - 1] + h[n - 2])*delta[n - 1] - h[n - 1]*delta[n - 2])/(h[n - 1] + h[n - 2]);
    if slopes[n]*delta[n - 1] <= 0 then
      slopes[n] := 0;
    elseif delta[n - 1]*delta[n - 2] < 0 and abs(slopes[n]) > 3*abs(delta[n - 1]) then
      slopes[n] := 3*delta[n - 1];
    end if;
  end pchipSlopes;

  function interpolatePchip
    input Real x;
    input Real table[:, 2];
    input Real slopes[:];
    output Real y;
  protected
    Integer interval;
    Real h;
    Real u;
  algorithm
    interval := 1;
    for i in 1:size(table, 1) - 1 loop
      if x >= table[i, 1] and x <= table[i + 1, 1] then
        interval := i;
      end if;
    end for;
    h := table[interval + 1, 1] - table[interval, 1];
    u := (x - table[interval, 1])/h;
    y := (2*u^3 - 3*u^2 + 1)*table[interval, 2] + (u^3 - 2*u^2 + u)*h*slopes[interval] + (-2*u^3 + 3*u^2)*table[interval + 1, 2] + (u^3 - u^2)*h*slopes[interval + 1];
  end interpolatePchip;

  final parameter Real capacityTable[:, 2] = [20, 0; 24, 0; 30, 55; 40, 130; 50, 195; 60, 245; 70, 278; 80, 300; 100, 342; 120, 368; 150, 388; 200, 396; 300, 400];
  final parameter Real capacitySlopes[size(capacityTable, 1)] = pchipSlopes(capacityTable);
  SI.Temperature T_eval;
  SI.HeatFlowRate Q_tabulated;
equation
  assert(noEvent(T_min_supported >= 20 and T_min_supported < T_max_supported), "Cryomech_AL300 requires 20 K <= T_min_supported < T_max_supported.");
  assert(T_max_supported <= 300, "Cryomech_AL300 requires T_max_supported <= 300 K.");
  assert(noEvent(T <= T_max_supported), "Cryomech_AL300 capacity is held at its upper limit outside the supported temperature range.", AssertionLevel.warning);
  T = port.T;
  T_eval = noEvent(min(max(T, T_min_supported), T_max_supported));
  Q_tabulated = interpolatePchip(T_eval, capacityTable, capacitySlopes);
  Q_capacity = noEvent(if T < T_min_supported then 0 else max(0, Q_tabulated));
  port.Q_flow = if On_Off then Q_capacity else 0;
  annotation(
    Documentation(info = "<html><head></head><body><p>This model represents the legacy 300 W at 80 K Cryomech AL300 reference capacity curve and is suitable for estimating steady-state heat removal or cooldown performance over 20 K to 300 K. It does not represent the newer 320 W AL300 configuration.</p>
      <h4>Model</h4>
      <p>The port temperature selects tabulated capacity points interpolated with shape-preserving piecewise cubic Hermite interpolation. When disabled, the port heat flow is zero. When enabled, positive <code>port.Q_flow</code> flows into the component and represents heat removed from the connected node. The model does not store thermal energy.</p>
      <h4>Connectors and key parameters</h4>
      <p><code>On_Off</code> enables the cooler, and <code>port</code> carries the prescribed heat flow. This AL300 reference curve has no frequency selection parameter.</p>
      <h4>Validity range</h4>
      <p>The approximation covers 20 K to 300 K. Capacity is zero below <code>T_min_supported</code>, which defaults to 20 K. Above <code>T_max_supported</code>, which defaults to 300 K, capacity is held at its upper-limit value and a warning is issued.</p>
      <h4>Accuracy</h4>
      <p>Interpolation reproduces the rounded approximate points reported for the legacy AL300 curve. The approximation report does not provide an uncertainty range for these AL300 points, and intermediate temperatures are interpolated estimates.</p>
      <h4>References</h4>
      <ul>
        <li>Radebaugh, R., O'Gallagher, A., &amp; Gary, J. (2007). \"Proposed Rapid Cooldown Technique for Pulse Tube Cryocoolers.\" In Cryocoolers 14 (pp. 231–240). International Cryocooler Conference, Inc. (Source for full-range 20 K – 300 K Cryomech AL300 capacity curve, Fig. 2, and GM warm-end mass-flow saturation formulation, Eqs. 5–6).</li><li>Bluefors / Cryomech. AL300 Gifford–McMahon Cryocooler Specifications [Product Documentation]. Bluefors Oy. Available at: https://bluefors.com</li>
      </ul>
    </body></html>"),
    Diagram(coordinateSystem(preserveAspectRatio = true, extent = {{-100, -100}, {100, 100}}), graphics = {Rectangle(extent = {{-100, 100}, {100, -101}}, lineColor = {0, 0, 0}, pattern = LinePattern.None, fillColor = {159, 159, 223}, fillPattern = FillPattern.Backward), Line(points = {{-52, 0}, {56, 0}}, color = {191, 0, 0}, thickness = 0.5), Text(extent = {{0, 0}, {-100, -100}}, lineColor = {0, 0, 0}, textString = "K"), Polygon(points = {{52, -20}, {52, 20}, {90, 0}, {52, -20}}, lineColor = {191, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid)}),
    Icon(coordinateSystem(extent = {{-100, -100}, {100, 100}}, preserveAspectRatio = true, initialScale = 0.1, grid = {2, 2}), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Text(textColor = {52, 152, 219}, extent = {{-121, 162}, {119, 102}}, textString = "%name"), Text(origin = {54, -28}, textColor = {52, 152, 219}, extent = {{0, 0}, {-100, -100}}, textString = "AL300"), Line(points = {{0, -60}, {0, 60}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, -30}, {52, 30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, 30}, {52, -30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4)}));
end Cryomech_AL300;
