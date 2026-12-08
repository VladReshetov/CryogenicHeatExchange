within CryogenicHeatExchange;

model Cryomech_AL230 "AL230 with CPA2850 capacity curves and estimated warm-end refrigeration"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter SI.Temperature T_start(displayUnit = "K") = 293.15 "Start value for the algebraic port temperature" annotation(Dialog(group = "Initialization"));
  parameter SI.Frequency driveFrequency = 60 "Compressor supply frequency, either 50 Hz or 60 Hz" annotation(Dialog(group = "Component"));
  parameter SI.Temperature T_max_supported(displayUnit = "K") = 300 "Upper evaluation limit of the engineering estimate" annotation(Dialog(tab = "Advanced", group = "Validity range"));
  parameter Real warmPlateauRatio(min = 1) = 400/192.5 "Assumed asymptotic capacity divided by the capacity at 49.5 K" annotation(Dialog(tab = "Advanced", group = "Correlation coefficients"));
  SI.Temperature T(start = T_start, displayUnit = "K", stateSelect = StateSelect.never) "Cold-head temperature imposed by the connected thermal network";
  SI.HeatFlowRate Q_capacity "Available cooling capacity independent of the enable command";
  Modelica.Blocks.Interfaces.BooleanInput On_Off(start = true) "Command input: true = cooler enabled, false = cooler disabled" annotation(
    Placement(transformation(extent = {{-140, -20}, {-100, 20}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port "Thermal port providing temperature input (port.T) and heat flow output (port.Q_flow)" annotation(
    Placement(transformation(extent = {{90, -10}, {110, 10}}, rotation = 0)));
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

  final parameter Real capacityTable[:, 2] = if driveFrequency > 55 then [17, 0; 18, 11; 19, 19.5; 20, 25; 25, 43.4; 30, 60; 35, 75.4; 40, 89.5; 45, 102.5; 49.5, 113.8] else [17, 0; 18, 8.5; 19, 15.5; 20, 19.9; 25, 36.2; 30, 50; 35, 61; 40, 70.2; 45, 77.7; 49.5, 84.3];
  final parameter Real capacitySlopes[size(capacityTable, 1)] = pchipSlopes(capacityTable);
  final parameter SI.Temperature temperatureUnit = 1 "Temperature scale for the numerical table coordinates";
  final parameter SI.HeatFlowRate heatFlowUnit = 1 "Heat-flow scale for the numerical table ordinates";
  final parameter SI.Temperature T_base = capacityTable[1, 1]*temperatureUnit;
  final parameter SI.Temperature T_join = capacityTable[size(capacityTable, 1), 1]*temperatureUnit;
  final parameter SI.HeatFlowRate Q_join = capacityTable[size(capacityTable, 1), 2]*heatFlowUnit;
  final parameter SI.ThermalConductance slope_join = capacitySlopes[size(capacityTable, 1)]*heatFlowUnit/temperatureUnit;
  final parameter SI.HeatFlowRate Q_infinity = warmPlateauRatio*Q_join;
  final parameter SI.TemperatureDifference tau = (Q_infinity - Q_join)/slope_join;
  SI.Temperature T_eval;
equation
  assert(abs(driveFrequency - 50) < 1e-6 or abs(driveFrequency - 60) < 1e-6, "Cryomech_AL230 supports only 50 Hz or 60 Hz operation.");
  assert(T_max_supported >= T_join and T_max_supported <= 300, "Cryomech_AL230 requires 49.5 K <= T_max_supported <= 300 K.");
  assert(warmPlateauRatio > 1, "Cryomech_AL230 requires warmPlateauRatio > 1.");
  T = port.T;
  assert(noEvent(T > 0), "Cryomech_AL230: port.T must be > 0 K.");
  assert(noEvent(not On_Off or T <= T_max_supported), "Cryomech_AL230 capacity is held at its upper evaluation limit.", AssertionLevel.warning);
  T_eval = noEvent(min(max(T, T_base), T_max_supported));
  Q_capacity = noEvent(if T <= T_base then 0 else if T_eval <= T_join then max(0, interpolatePchip(T_eval/temperatureUnit, capacityTable, capacitySlopes))*heatFlowUnit else Q_join + (Q_infinity - Q_join)*(1 - exp(-(T_eval - T_join)/tau)));
  port.Q_flow = if On_Off then Q_capacity else 0;
  annotation(
    Documentation(info = "<html>
      <p>This model represents a single-stage Cryomech AL230 Gifford-McMahon cryocooler with the CPA2850 compressor. Separate 50 Hz and 60 Hz capacity curves represent the supplied manufacturer plots near 17-49.5 K. A bounded engineering estimate extends the curves to 300 K for preliminary transient cooldown calculations.</p>
      <h4>Model</h4>
      <p>Shape-preserving piecewise cubic Hermite interpolation (PCHIP) reproduces the digitized points below the 49.5 K join. The graph origin near 17 K is treated as an approximate zero-capacity anchor, not an exact certified base temperature. The manufacturer-marked ratings are 60 W at 30 K for 60 Hz and 50 W at 30 K for 50 Hz.</p>
      <table><tr><th>T (K)</th><th>60 Hz (W)</th><th>50 Hz (W)</th></tr>
        <tr><td>17</td><td>0</td><td>0</td></tr><tr><td>18</td><td>11</td><td>8.5</td></tr>
        <tr><td>19</td><td>19.5</td><td>15.5</td></tr><tr><td>20</td><td>25</td><td>19.9</td></tr>
        <tr><td>25</td><td>43.4</td><td>36.2</td></tr><tr><td>30</td><td>60</td><td>50</td></tr>
        <tr><td>35</td><td>75.4</td><td>61</td></tr><tr><td>40</td><td>89.5</td><td>70.2</td></tr>
        <tr><td>45</td><td>102.5</td><td>77.7</td></tr><tr><td>49.5</td><td>113.8</td><td>84.3</td></tr></table>
      <p>For T &gt; T<sub>j</sub> = 49.5 K, the capacity is</p>
      <pre>Q(T) = Qj + (Qinf - Qj) * (1 - exp(-(T - Tj)/tau))
Qinf = warmPlateauRatio * Qj
tau = (Qinf - Qj) / sj</pre>
      <p>The endpoint slope s<sub>j</sub> comes from the PCHIP fit: 2.46901 W/K at 60 Hz and 1.45088 W/K at 50 Hz. The default plateau ratio is 400/192.5 = 2.07792, transferred from the legacy AL300 benchmark tabulated in the AL600 approximation report: 400 W near 300 K divided by 192.5 W at 49.5 K, estimated by backward continuation of its 50-60 K secant. This yields asymptotes of 236.47 W and 175.17 W, with temperature scales of 49.68 K and 62.63 K respectively. Capacity and its first temperature derivative are continuous at the join; the extension increases monotonically and approaches a finite plateau.</p>
      <table><tr><th>Estimated T (K)</th><th>60 Hz (W)</th><th>50 Hz (W)</th></tr>
        <tr><td>60</td><td>137.17</td><td>98.33</td></tr><tr><td>80</td><td>170.07</td><td>119.33</td></tr>
        <tr><td>100</td><td>192.08</td><td>134.60</td></tr><tr><td>150</td><td>220.24</td><td>156.91</td></tr>
        <tr><td>200</td><td>230.54</td><td>166.95</td></tr><tr><td>300</td><td>235.67</td><td>173.50</td></tr></table>
      <p>Positive <code>port.Q_flow</code> flows into this component and removes heat from the connected network. When <code>On_Off</code> is false, the applied heat flow is zero. <code>Q_capacity</code> remains the available capacity diagnostic. There is no thermal energy storage, compressor dynamics, electrical-power calculation, contact resistance, parasitic load, or startup pressure regulation in this component.</p>
      <h4>Connectors and key parameters</h4>
      <ul><li><code>port</code> supplies the temperature and receives the prescribed cooling heat flow; connect it to a thermal mass or network.</li>
        <li><code>On_Off</code> is a required enable input. Its start value does not supply an unconnected command.</li>
        <li><code>driveFrequency</code> selects 50 Hz or 60 Hz; neither the 50/60 supply ratio nor the 50/60 rating ratio is applied to the entire curve.</li>
        <li><code>T_start</code> is an algebraic start guess, not a prescribed thermal initial condition.</li>
        <li><code>warmPlateauRatio</code> controls the assumed plateau and the slope-matched saturation scale; it must exceed one.</li>
        <li><code>T_max_supported</code> defaults to 300 K and can be reduced to any value from 49.5 K through 300 K.</li></ul>
      <h4>Validity range</h4>
      <p>Manufacturer-derived graph points cover approximately 17-49.5 K. Every value above 49.5 K, including 50-60 K, is estimated. Capacity is zero at and below 17 K. Above <code>T_max_supported</code>, capacity is held at that limit and a warning is issued when enabled. Endpoint holding and the lower cutoff are numerical policies, not validated refrigeration outside the graph range. Nonpositive port temperatures are rejected.</p>
      <h4>Accuracy</h4>
      <p>Manual graph reading is approximately +/-0.2 K and +/-1 W away from the labeled rating points; these are reading tolerances, not measured equipment uncertainty. Exact reproduction of the table only establishes interpolation agreement. Transferring the AL300 normalized plateau to AL230 is an engineering assumption. No AL230-specific confidence interval is established above 49.5 K, and the AL600 report's 5-8 percent estimate does not apply automatically. Warm compressor bypass regulation or different operating conditions can change the plateau and cooldown time.</p>
      <h4>References</h4>
      <ul><li>Reference: Bluefors / Cryomech, <i>Cryocooler Capacity Curves: AL230 with CPA2850</i>, user-supplied 60 Hz and 50 Hz graph images, manufacturer curve shapes and labeled 30 K ratings.</li>
        <li><i>AL230 CPA2850 Full-Range Capacity Curve Approximation</i>, local report in references/AL230 CPA2850 Full-Range Capacity Curve Approximation.md, 2026-12-08; digitization, equations, assumptions, and sensitivity calculations.</li>
        <li><i>AL600 Cryocooler Capacity Curve Approximation</i>, local report in references/AL600 Cryocooler Capacity Curve Approximation.md; normalized GM plateau methodology and legacy AL300 comparison table.</li>
        <li>Radebaugh, R., O'Gallagher, A., and Gary, J. (2007), <i>Proposed Rapid Cooldown Technique for Pulse Tube Cryocoolers</i>, Cryocoolers 14, 231-240; AL300 benchmark as attributed by the local AL600 report.</li>
        <li>Oerlikon Leybold Vacuum (2010), <i>Cryogenics &amp; Cryopumps Catalog</i>, section C12; qualitative COOLPOWER 140 T saturation analogy in the AL600 report.</li></ul>
      <h4>See also</h4>
      <p><a href='modelica://CryogenicHeatExchange.Cryomech_AL600'>Cryomech_AL600</a> and <a href='modelica://CryogenicHeatExchange.Cryomech_AL300'>Cryomech_AL300</a>.</p>
      </html>"),
    Diagram(coordinateSystem(preserveAspectRatio = true, extent = {{-100, -100}, {100, 100}}), graphics = {Rectangle(extent = {{-100, 100}, {100, -101}}, lineColor = {0, 0, 0}, pattern = LinePattern.None, fillColor = {159, 159, 223}, fillPattern = FillPattern.Backward), Line(points = {{-52, 0}, {56, 0}}, color = {191, 0, 0}, thickness = 0.5), Text(extent = {{0, 0}, {-100, -100}}, lineColor = {0, 0, 0}, textString = "K"), Polygon(points = {{52, -20}, {52, 20}, {90, 0}, {52, -20}}, lineColor = {191, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid)}),
    Icon(coordinateSystem(extent = {{-100, -100}, {100, 100}}, preserveAspectRatio = true, initialScale = 0.1, grid = {2, 2}), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Text(textColor = {52, 152, 219}, extent = {{-121, 162}, {119, 102}}, textString = "%name"), Text(origin = {54, -28}, textColor = {52, 152, 219}, extent = {{0, 0}, {-100, -100}}, textString = "AL230"), Line(points = {{0, -60}, {0, 60}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, -30}, {52, 30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, 30}, {52, -30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4)}));
end Cryomech_AL230;
