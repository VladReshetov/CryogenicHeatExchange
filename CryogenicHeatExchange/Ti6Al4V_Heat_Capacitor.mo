// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model Ti6Al4V_Heat_Capacitor
  "Lumped Ti-6Al-4V thermal mass with temperature-dependent Cp(T)"

  import Modelica.Units.SI;

  // Parameters
  parameter SI.Mass mass = 1.0 "Mass of the Ti-6Al-4V component (kg)";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature (K)";
  parameter Boolean initializeTemperature = true "Set T = initial_temperature during initialization; false leaves initialization to the surrounding system";

  // Correlation validity bounds.
  final parameter SI.Temperature T_min_valid = 21.0
    "Minimum valid temperature for Ti-6Al-4V Cp correlation (K)";
  final parameter SI.Temperature T_max_valid = 1900.0
    "Maximum valid temperature for Ti-6Al-4V Cp correlation (K)";

  // Public Variables
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer)
    "Temperature of the component";

  // Port
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port annotation(
      Placement(visible = true, transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90),
      iconTransformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));

  // Outputs
  SI.SpecificHeatCapacity Cp "Calculated specific heat capacity Cp(T)";

protected
  SI.Temperature T_eval "Evaluation temperature clamped to the supported fit interval";

initial equation
  if initializeTemperature then
    T = initial_temperature;
  end if;

equation
  // Lumped thermal mass assumption:
  // The component temperature is equal to the connected heat port temperature.
  T = port.T;

  // Parameter sanity checks
  assert(noEvent(mass > 0), "Ti6Al4V_Heat_Capacitor: parameter mass must be > 0 kg.");
  assert(initial_temperature > 0, "Ti6Al4V_Heat_Capacitor: initial_temperature must be > 0 K.");
  T_eval = noEvent(min(T_max_valid, max(T_min_valid, T)));

  // Cp(T) correlation (J/(kg.K))
  // Reference: specific heat data for Ti-6Al-4V
  // - W.T. Ziegler and J.C. Mullins, Investigation of Fundamental Properties of Elements and Their Compounds Including the Rare Earths at Very Low Temperatures with Particular Emphasis upon Superconductivity, Georgia Institute of Technology, Final Report, Project No. A-504, pp. 1-54, AD0033651 (1961).
  // - A. Cezairliyan, J.L. McClure, and R. Taylor, Thermophysical Measurements on 90Ti-6Al-4V Alloy Above 1450 K Using a Transient (Subsecond) Technique, Journal of Research of the National Bureau of Standards A, 81A(2/3), p. 251 (1977), DOI 10.6028/jres.081a.014.
  // Material condition: bal. Ti, 6 Al, 4 V (wt%), solution heat-treated at 927 C for 20 min, oil quenched, aged at 482 C for 4 h, and air cooled; 2% error; interpolation between 649 C and 1177 C; UNS R56400.
  Cp = noEvent(
    if T_eval < 95.0 then
      (-5.764250776000e-004)*T_eval^3 + (1.090673404800e-001)*T_eval^2 + (-2.331676256000e+000)*T_eval + (1.563498458400e+001)
    else if T_eval < 303.0 then
      (2.956257081600e-005)*T_eval^3 + (-2.352377432800e-002)*T_eval^2 + (6.754298144000e+000)*T_eval + (-1.704564323366e+002)
    else
      (1.635172470400e-007)*T_eval^3 + (-5.352340160000e-004)*T_eval^2 + (6.708818064000e-001)*T_eval + (3.800904263138e+002));
  assert(noEvent(Cp > 0), "Ti6Al4V_Heat_Capacitor: computed Cp must be > 0 J/(kg.K).");

  // Energy balance for a lumped thermal mass:
  //   port.Q_flow = m * Cp(T) * dT/dt
  mass * Cp * der(T) = port.Q_flow;

  // Validity warning (does not change the dynamics).
  assert(
    noEvent(T >= T_min_valid and T <= T_max_valid),
    "Ti6Al4V_Heat_Capacitor: Temperature T (" + String(T) + " K) is outside the valid range [" +
    String(T_min_valid) + ", " + String(T_max_valid) + "] K for the Ti-6Al-4V Cp(T) correlation. " +
    "Evaluation is clamped to finite endpoint values for numerical robustness only; this is not a valid extension of the correlation.",
    AssertionLevel.warning);

  annotation(
    experiment(StartTime = 0.0, StopTime = 7200, Tolerance = 1e-006),
    Icon(coordinateSystem(initialScale = 0.1), graphics = {
        Text(origin = {-8, -14}, textColor = {86, 34, 147}, extent = {{-129, 121}, {131, 70}}, textString = "%name"),
        Text(origin = {-8, -62}, textColor = {86, 34, 147}, extent = {{-69, 7}, {71, -24}}, textString = "m=%mass"),
        Ellipse(origin = {0, -40}, lineColor = {86, 34, 147}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}),
        Ellipse(origin = {0, 38}, lineColor = {86, 34, 147}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}),
        Line(origin = {30.9, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {86, 34, 147}, thickness = 3),
        Line(origin = {-57.1, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {86, 34, 147}, thickness = 3),
        Rectangle(lineColor = {86, 34, 147}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20),
        Ellipse(origin = {0, -9}, fillColor = {171, 120, 217}, pattern = LinePattern.None, fillPattern = FillPattern.Solid, extent = {{-28, 27}, {28, -27}})}),
    Documentation(info = "<html>
      <p>
        Lumped Ti-6Al-4V heat capacitor with temperature-dependent <code>Cp(T)</code>.
      </p>
      <p><b>Energy balance:</b> (m * Cp(T) * der(T) = Q_flow)</p>
      <p>
        The <code>Cp(T)</code> correlation is piecewise polynomial in <code>T</code> (Kelvin), and
        holds finite endpoint values outside the valid range for numerical robustness only, with a warning. This is not a valid extension of the material correlation.
      </p>
      <p><b>Valid temperature range (for the correlation):</b> [21 K, 1900 K]</p>
      <p><b>Reference:</b> Specific heat of Ti-6Al-4V</p>
      <ul>
        <li>W.T. Ziegler and J.C. Mullins, <i>Investigation of Fundamental Properties of Elements and Their Compounds Including the Rare Earths at Very Low Temperatures with Particular Emphasis upon Superconductivity</i>, Georgia Institute of Technology, Final Report, Project No. A-504, pp. 1-54, AD0033651 (1961). <a href='https://apps.dtic.mil/sti/tr/pdf/AD0033651.pdf'>Report PDF</a>.</li>
        <li>A. Cezairliyan, J.L. McClure, and R. Taylor, <i>Thermophysical Measurements on 90Ti-6Al-4V Alloy Above 1450 K Using a Transient (Subsecond) Technique</i>, <i>Journal of Research of the National Bureau of Standards</i> A, 81A(2/3), p. 251 (1977), <a href='https://doi.org/10.6028/jres.081a.014'>doi:10.6028/jres.081a.014</a>.</li>
      </ul>
      <p>
        Material condition: balance Ti, 6 Al, 4 V (wt%), solution heat-treated at 927 C for 20 min, oil quenched, aged at 482 C for 4 h, and air cooled. The reported fit has 2% error and is interpolated between 649 C and 1177 C; UNS R56400.
      </p>
    </html>"));

end Ti6Al4V_Heat_Capacitor;
