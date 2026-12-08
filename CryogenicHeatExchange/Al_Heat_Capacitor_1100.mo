// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;
model Al_Heat_Capacitor_1100
  import Modelica.Units.SI;

  // Parameters
  parameter SI.Mass mass = 1.0 "Mass of the Aluminum 1100 component";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature of the component (K)";
  parameter Boolean initializeTemperature = true "Set T = initial_temperature during initialization; false leaves initialization to the surrounding system";

  final parameter SI.Temperature T_min_valid = 10 "Minimum valid temperature for Al 1100 Cp correlation (K)";
  final parameter SI.Temperature T_max_valid = 400 "Maximum model temperature for Al 1100 Cp correlation (K)";

  parameter Real a_10_26[7] = {6.542348084480e-7, -6.454841188880e-5, 2.628928063208e-3, -5.481610530240e-2, 6.487584419760e-1, -3.907607729808, 1.001479173128e1};
  parameter Real a_26_108[7] = {-3.148755059864e-9, 1.363704324704e-6, -2.256783471880e-4, 1.723557851192e-2, -5.558166600800e-1, 9.715525148160, -7.183815199360e1};
  parameter Real a_108_300[7] = {-2.458886642208e-12, 4.156067862856e-9, -2.845637263736e-6, 1.033570243928e-3, -2.196890566248e-1, 2.802101308624e1, -8.922555100400e2};
  parameter Real a_300_933[4] = {1.042345229976e-6, -1.545492308968e-3, 1.177699487672, 6.631257540560e2};

  // Public Variables (accessible for initialization)
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer)
    "Temperature of the component (equal to port temperature)";

  // Ports
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port annotation(
      Placement(visible = true, transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90),
      iconTransformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));

  SI.SpecificHeatCapacity Cp "Calculated specific heat capacity Cp(T_eval)";

protected
  SI.Temperature T_eval "Temperature used to evaluate Cp after clamping to validity range";

initial equation
  // Deterministic initialization for tests and regression metrics
  if initializeTemperature then
    T = initial_temperature;
  end if;

equation
  // Thermal state is the port temperature (single lumped node)
  T = port.T;
  assert(mass > 0, "Al_Heat_Capacitor_1100: mass must be > 0 kg.");
  assert(initial_temperature > 0, "Al_Heat_Capacitor_1100: initial_temperature must be > 0 K.");
  assert(T_min_valid > 0 and T_max_valid > T_min_valid,
    "Al_Heat_Capacitor_1100: require 0 < T_min_valid < T_max_valid.");
  // Correlation validity check (warning only).
  // noEvent() avoids creating state events when crossing the bounds.
  assert(noEvent(T >= T_min_valid and T <= T_max_valid),
    "Temperature T (" + String(T) + " K) is outside the valid range ["
     + String(T_min_valid) + " K, " + String(T_max_valid) + " K] "
     + "for the Aluminum 1100 specific heat capacity correlation. Results may be invalid outside this range.",
    AssertionLevel.warning);

  T_eval = noEvent(min(T_max_valid, max(T_min_valid, T)));

  Cp = noEvent(
    if T_eval < 26 then
      (((((a_10_26[1]*T_eval + a_10_26[2])*T_eval + a_10_26[3])*T_eval + a_10_26[4])*T_eval
        + a_10_26[5])*T_eval + a_10_26[6])*T_eval + a_10_26[7]
    else if T_eval < 108 then
      (((((a_26_108[1]*T_eval + a_26_108[2])*T_eval + a_26_108[3])*T_eval + a_26_108[4])*T_eval
        + a_26_108[5])*T_eval + a_26_108[6])*T_eval + a_26_108[7]
    else if T_eval < 300 then
      (((((a_108_300[1]*T_eval + a_108_300[2])*T_eval + a_108_300[3])*T_eval + a_108_300[4])*T_eval
        + a_108_300[5])*T_eval + a_108_300[6])*T_eval + a_108_300[7]
    else
      ((a_300_933[1]*T_eval + a_300_933[2])*T_eval + a_300_933[3])*T_eval + a_300_933[4]);
  assert(noEvent(Cp > 0), "Al_Heat_Capacitor_1100: computed Cp must be > 0 J/(kg.K).");

  // Energy balance (lumped thermal capacitance with temperature-dependent Cp).
  // Per Modelica sign convention, port.Q_flow > 0 adds heat into the component.
  Cp*mass*der(T) = port.Q_flow;

  annotation(
    experiment(StartTime = 0.0, StopTime = 7200, Tolerance = 1e-006),
    Icon(coordinateSystem(initialScale = 0.1), graphics = {
        Text(origin = {-8, -14}, textColor = {11, 76, 124}, extent = {{-129, 121}, {131, 70}}, textString = "%name"),
        Text(origin = {-8, -62}, textColor = {11, 76, 124}, extent = {{-69, 7}, {71, -24}}, textString = "m=%mass"),
        Ellipse(origin = {0, -40}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}),
        Ellipse(origin = {0, 38}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}),
        Line(origin = {30.9, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3),
        Line(origin = {-57.1, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3),
        Rectangle(lineColor = {11, 76, 124}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20),
        Ellipse(origin = {0, -9}, fillColor = {192, 192, 192}, pattern = LinePattern.None, fillPattern = FillPattern.Solid, extent = {{-28, 27}, {28, -27}})}),
    Diagram(coordinateSystem(preserveAspectRatio = true, extent = {{-100, -100}, {100, 100}}), graphics = {
      Polygon(points = {{0, 67}, {-20, 63}, {-40, 57}, {-52, 43}, {-58, 35}, {-68, 25}, {-72, 13}, {-76, -1}, {-78, -15}, {-76, -31}, {-76, -43}, {-76, -53}, {-70, -65}, {-64, -73}, {-48, -77}, {-30, -83}, {-18, -83}, {-2, -85}, {8, -89}, {22, -89}, {32, -87}, {42, -81}, {54, -75}, {56, -73}, {66, -61}, {68, -53}, {70, -51}, {72, -35}, {76, -21}, {78, -13}, {78, 3}, {74, 15}, {66, 25}, {54, 33}, {44, 41}, {36, 57}, {26, 65}, {0, 67}}, lineColor = {160, 160, 164}, fillColor = {192, 192, 192}, fillPattern = FillPattern.Solid),
      Polygon(points = {{-58, 35}, {-68, 25}, {-72, 13}, {-76, -1}, {-78, -15}, {-76, -31}, {-76, -43}, {-76, -53}, {-70, -65}, {-64, -73}, {-48, -77}, {-30, -83}, {-18, -83}, {-2, -85}, {8, -89}, {22, -89}, {32, -87}, {42, -81}, {54, -75}, {42, -77}, {40, -77}, {30, -79}, {20, -81}, {18, -81}, {10, -81}, {2, -77}, {-12, -73}, {-22, -73}, {-30, -71}, {-40, -65}, {-50, -55}, {-56, -43}, {-58, -35}, {-58, -25}, {-60, -13}, {-60, -5}, {-60, 7}, {-58, 17}, {-56, 19}, {-52, 27}, {-48, 35}, {-44, 45}, {-40, 57}, {-58, 35}}, lineColor = {0, 0, 0}, fillColor = {160, 160, 164}, fillPattern = FillPattern.Solid),
      Ellipse(extent = {{-6, -1}, {6, -12}}, lineColor = {255, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid),
      Text(extent = {{11, 13}, {50, -25}}, lineColor = {0, 0, 0}, textString = "T"),
      Line(points = {{0, -12}, {0, -96}}, color = {255, 0, 0})}),
    Documentation(info = "<html>
      <p>
      This model represents the heat capacity of an Aluminum 1100 body. The specific heat capacity
      (<code>Cp</code>) uses four piecewise polynomial correlations evaluated directly in J/(kg.K).
      </p>
      <p><b>Equation for Specific Heat Capacity (Cp) as a function of Temperature (T):</b></p>
      <ul>
        <li>Piecewise intervals are 10–26 K, 26–108 K, 108–300 K, and 300–933.16 K, with the upper bound of each interval assigned to the next branch.</li>
        <li>The model validity range is limited to 10–400 K. Evaluation is clamped to this range and a warning assertion flags temperatures outside it.</li>
        <li>The source correlations are in J/(kg.K); no unit conversion is applied.</li>
      </ul>
      <p><b>Model Valid Temperature Range:</b> [10 K, 400 K]</p>
      <p><b>Reference:</b> B.J. McBride, S. Gordon, and M.A. Reno, <i>Thermodynamic Data for Fifty Reference Elements</i>, NASA Technical Paper 3287 (1993), for balanced aluminum 1100 (UNS A91100; 0.95 (Fe+Si) max, 0.2 Cu, 0.1 Zn, 0.05 Mn wt%). <a href='https://ntrs.nasa.gov/archive/nasa/casi.ntrs.nasa.gov/20010021116.pdf'>NASA report</a>.</p>
      <p><b>Reference:</b> J.E. Jensen, W.A. Tuttle, R.B. Stewart, H. Brechna, and A.G. Prodell, <i>Brookhaven National Laboratory Selected Cryogenics Data Handbook</i>, volume 1, sections I–IX (1980). <a href='https://www.bnl.gov/magnets/Staff/Gupta/cryogenic-data-handbook/index.htm'>Handbook index</a>.</p>
    </html>"));
end Al_Heat_Capacitor_1100;
