within CryogenicHeatExchange;

model Cryomech_AL600 "Temperature-dependent capacity model for a Cryomech AL600 stage"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature for the local temperature variable and thermal port" annotation(
    Dialog(group = "Initialization"));
  parameter SI.Frequency driveFrequency = 60 "Compressor supply frequency, either 50 Hz or 60 Hz" annotation(
    Dialog(group = "Component"));
  parameter SI.Temperature T_min_supported = 24 "Lower temperature cutoff below which capacity is zero" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  parameter SI.Temperature T_max_supported = 300 "Upper temperature limit for the capacity curve" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.never) "Cold-head temperature from the thermal port";
  SI.HeatFlowRate Q_capacity "Available cooling capacity for the selected frequency";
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

  final parameter Real capacityTable[:, 2] = if driveFrequency > 55 then [24, 0; 30, 85; 40, 220; 50, 340; 60, 445; 70, 530; 80, 600; 90, 645; 100, 685; 120, 735; 150, 775; 200, 795; 250, 800; 300, 805] else [24, 0; 30, 82; 40, 213; 50, 329; 60, 430; 70, 512; 80, 580; 90, 624; 100, 662; 120, 710; 150, 749; 200, 768; 250, 773; 300, 778];
  final parameter Real capacitySlopes[size(capacityTable, 1)] = pchipSlopes(capacityTable);
  SI.Temperature T_eval;
  SI.HeatFlowRate Q_tabulated;
equation
  assert(noEvent(abs(driveFrequency - 50) < 1e-6 or abs(driveFrequency - 60) < 1e-6), "Cryomech_AL600 supports only 50 Hz or 60 Hz operation.");
  assert(T_min_supported >= 24 and T_min_supported < T_max_supported, "Cryomech_AL600 requires 24 K <= T_min_supported < T_max_supported.");
  assert(T_max_supported <= 300, "Cryomech_AL600 requires T_max_supported <= 300 K.");
  assert(noEvent(T <= T_max_supported), "Cryomech_AL600 capacity is held at its upper limit outside the supported temperature range.", AssertionLevel.warning);
  T = port.T;
  T_eval = noEvent(min(max(T, T_min_supported), T_max_supported));
  Q_tabulated = interpolatePchip(T_eval, capacityTable, capacitySlopes);
  Q_capacity = noEvent(if T < T_min_supported then 0 else max(0, Q_tabulated));
  port.Q_flow = if On_Off then Q_capacity else 0;
  annotation(
    Documentation(info = "<html><head></head><body><p>This model represents estimated 50 Hz and 60 Hz cooling-capacity curves for a Cryomech AL600 cryocooler with a CPA1114 compressor. Select the electrical supply frequency with <code>driveFrequency</code> and connect the heat port to the thermal node whose heat load is to be removed.</p>
      <h4>Model</h4>
      <p>The port temperature selects the tabulated capacity. Separate 50 Hz and 60 Hz data sets from approximately 24 K to 300 K are interpolated with shape-preserving piecewise cubic Hermite interpolation. Points through 80 K represent the published AL600 load curve; points above 80 K are estimates from the supplied normalized GM saturation profile. When disabled, the port heat flow is zero. When enabled, positive <code>port.Q_flow</code> flows into the component and represents heat removed from the connected node. The model does not store thermal energy.</p>
      <h4>Connectors and key parameters</h4>
      <p><code>driveFrequency</code> selects the 50 Hz or 60 Hz curve, <code>On_Off</code> enables the cooler, and <code>port</code> carries the prescribed heat flow.</p>
      <h4>Validity range</h4>
      <p>The approximation covers 24 K to 300 K. Capacity is zero below <code>T_min_supported</code>, which defaults to 24 K. Above <code>T_max_supported</code>, which defaults to 300 K, the capacity is held at its upper-limit value and a warning is issued.</p>
      <h4>Accuracy</h4>
      <p>Interpolation reproduces the supplied table points; this does not remove uncertainty in the digitization or estimates. The approximation report gives an expected uncertainty of 5% to 8% above 80 K. High-temperature points are estimates, not manufacturer ratings.</p>
      <h4>References</h4>
      <ul>
        <li>Reference: Bluefors / Cryomech, <i>Cryocooler Capacity Curve: AL600 with CPA1114</i> (2024), manufacturer load curve and 80 K ratings; <a href=\"https://cdn.bluefors.com/wp-content/uploads/2024/10/30085605/AL600-CPA1114-Cryocooler-Capacity-Curve.pdf\">datasheet</a>.</li>
        <li>Radebaugh, R., O'Gallagher, A., and Gary, J. (2007), Proposed Rapid Cooldown Technique for Pulse Tube Cryocoolers, <i>Cryocoolers 14</i>, 231-240; AL300 full-range benchmark.</li>
        <li>Oerlikon Leybold Vacuum (2010), <i>Cryogenics &amp; Cryopumps Catalog</i>, section C12; COOLPOWER 140 T capacity-curve benchmark.</li>
      </ul>
    </body></html>"),
    Diagram(coordinateSystem(preserveAspectRatio = true, extent = {{-100, -100}, {100, 100}}), graphics = {Rectangle(extent = {{-100, 100}, {100, -101}}, lineColor = {0, 0, 0}, pattern = LinePattern.None, fillColor = {159, 159, 223}, fillPattern = FillPattern.Backward), Line(points = {{-52, 0}, {56, 0}}, color = {191, 0, 0}, thickness = 0.5), Text(extent = {{0, 0}, {-100, -100}}, lineColor = {0, 0, 0}, textString = "K"), Polygon(points = {{52, -20}, {52, 20}, {90, 0}, {52, -20}}, lineColor = {191, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid)}),
    Icon(coordinateSystem(extent = {{-100, -100}, {100, 100}}, preserveAspectRatio = true, initialScale = 0.1, grid = {2, 2}), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Text(textColor = {52, 152, 219}, extent = {{-121, 162}, {119, 102}}, textString = "%name"), Text(origin = {54, -28}, textColor = {52, 152, 219}, extent = {{0, 0}, {-100, -100}}, textString = "AL600"), Line(points = {{0, -60}, {0, 60}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, -30}, {52, 30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, 30}, {52, -30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4)}));
end Cryomech_AL600;
