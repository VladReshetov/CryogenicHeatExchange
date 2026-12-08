// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model G10_Heat_Capacitor
  "Lumped G-10CR thermal mass with temperature-dependent Cp(T) (NIST)"

  import Modelica.Units.SI;

  // Parameters
  parameter SI.Mass mass = 1.0 "Mass of the G-10CR component (kg)";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature (K)";
  parameter Boolean initializeTemperature = true "Set T = initial_temperature during initialization; false leaves initialization to the surrounding system";

  // NIST: Cp equation range 4–300 K.
  final parameter SI.Temperature T_min_valid = 4.0 "Minimum valid temperature for Cp(T) correlation (K)";
  final parameter SI.Temperature T_max_valid = 300.0 "Maximum valid temperature for Cp(T) correlation (K)";

  // Public variables
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer)
    "Temperature of the component";

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port annotation(
    Placement(visible = true,
      transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90),
      iconTransformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));

  SI.SpecificHeatCapacity Cp "Calculated specific heat capacity Cp(T)";

protected
  // NIST coefficients: log10(Cp) = a + b*x + c*x^2 + ... + i*x^8,
  // where x = log10(T).
  final parameter Real a = -2.4083;
  final parameter Real b = 7.6006;
  final parameter Real c = -8.2982;
  final parameter Real d = 7.3301;
  final parameter Real e = -4.2386;
  final parameter Real f = 1.4294;
  final parameter Real g = -0.24396;
  final parameter Real h = 0.015236;
  final parameter Real i = 0.0;

  SI.Temperature T_eval "Evaluation temperature clamped to [T_min_valid, T_max_valid]";
  Real x "log10(T_eval)";

initial equation
  if initializeTemperature then
    T = initial_temperature;
  end if;

equation
  // Lumped thermal mass assumption:
  T = port.T;

  assert(noEvent(mass > 0), "G10_Heat_Capacitor: parameter mass must be > 0 kg.");
  assert(initial_temperature > 0, "G10_Heat_Capacitor: initial_temperature must be > 0 K.");

  assert(noEvent(T >= T_min_valid and T <= T_max_valid),
    "G10_Heat_Capacitor: Temperature T (" + String(T) + " K) is outside the valid range [" +
    String(T_min_valid) + ", " + String(T_max_valid) + "] K for Cp(T). The temperature is clamped for evaluation.",
    AssertionLevel.warning);

  T_eval = noEvent(
    if T < T_min_valid then
      T_min_valid
    else if T > T_max_valid then
      T_max_valid
    else
      T);

  x = log10(T_eval);
  Cp = 10^(a + b*x + c*x^2 + d*x^3 + e*x^4 + f*x^5 + g*x^6 + h*x^7 + i*x^8);

  assert(noEvent(Cp > 0), "G10_Heat_Capacitor: computed Cp must be positive. Cp=" + String(Cp));

  // Energy balance
  mass * Cp * der(T) = port.Q_flow;

  annotation(
    experiment(StartTime = 0.0, StopTime = 7200, Tolerance = 1e-006),
    Icon(coordinateSystem(initialScale = 0.1), graphics = {
      Text(origin = {-8, -14}, textColor = {0, 0, 255}, extent = {{-129, 121}, {131, 70}}, textString = "%name"),
      Text(origin = {-8, -62}, textColor = {0, 0, 255}, extent = {{-69, 7}, {71, -24}}, textString = "m=%mass"),
      Ellipse(origin = {0, -40}, lineColor = {0, 0, 255}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}),
      Ellipse(origin = {0, 38}, lineColor = {0, 0, 255}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}),
      Line(origin = {30.9, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {0, 0, 255}, thickness = 3),
      Line(origin = {-57.1, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {0, 0, 255}, thickness = 3),
      Rectangle(lineColor = {0, 0, 255}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20),
      Ellipse(origin = {0, -9}, fillColor = {180, 180, 255}, pattern = LinePattern.None, fillPattern = FillPattern.Solid, extent = {{-28, 27}, {28, -27}})
    }),
    Documentation(info = "<html>
      <p>
        Lumped G-10CR heat capacitor with temperature-dependent <code>Cp(T)</code> from the NIST cryogenic
        materials database.
      </p>
      <p><b>Energy balance:</b> (m * Cp(T) * der(T) = Q_flow)</p>
      <p>
        The correlation is of the form log10(Cp) = a + b*x + c*x^2 + ..., with x = log10(T).
        The evaluation temperature is clamped to 4–300 K.
      </p>
      <h4>References</h4>
      <ul>
        <li><i>Thermal Properties Database for Materials at Cryogenic Temperatures</i>, Ed. Holly M. Veres, p. 4.503.</li>
        <li>J.C. Hust, <i>Thermal Conductivity Of Glass Fiber/Epoxy Composite Support Bands For Cryogenic Dewars</i>, Phase II NBS, Boulder (1984).</li>
        <li>G. Child, L.J. Erics, R.L. Powell, <i>Thermal Conductivity of Solids at Room Temperature and Below</i>, NBS Monograph 131 (1973).</li>
      </ul>
    </html>")
  );

end G10_Heat_Capacitor;
