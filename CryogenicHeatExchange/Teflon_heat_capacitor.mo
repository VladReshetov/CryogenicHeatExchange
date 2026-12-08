within CryogenicHeatExchange;

model Teflon_heat_capacitor "Lumped Teflon thermal mass with temperature-dependent Cp(T)"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  // Parameters
  parameter SI.Mass mass = 1.0 "Mass of the Teflon component (kg)";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature (K)";
  parameter Boolean initializeTemperature = true "Set T = initial_temperature during initialization; false leaves initialization to the surrounding system";
  // NIST page: data range 4–300 K, equation range 4–300 K.
  final parameter SI.Temperature T_min_valid = 4.0 "Minimum valid temperature for the Teflon Cp(T) correlation (K)";
  final parameter SI.Temperature T_max_valid = 300.0 "Maximum valid temperature for the Teflon Cp(T) correlation (K)";
  // Public variables
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer) "Temperature of the component";
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port annotation(
    Placement(visible = true, transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90), iconTransformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));
  SI.SpecificHeatCapacity Cp "Calculated specific heat capacity Cp(T)";
protected
  // NIST fit coefficients for:
  //   log10(Cp) = a + b*log10(T) + c*log10(T)^2 + ... + i*log10(T)^8
  final parameter Real a = 31.88256;
  final parameter Real b = -166.51949;
  final parameter Real c = 352.01879;
  final parameter Real d = -393.44232;
  final parameter Real e = 259.98072;
  final parameter Real f = -104.61429;
  final parameter Real g = 24.99276;
  final parameter Real h = -3.20792;
  final parameter Real i = 0.16503;
  SI.Temperature T_eval "Evaluation temperature clamped to [T_min_valid, T_max_valid]";
  Real log10_T "log10(T_eval)";
  Real log10_Cp "Polynomial value for log10(Cp)";
initial equation
  if initializeTemperature then
    T = initial_temperature;
  end if;
equation
  T = port.T;
  assert(noEvent(mass > 0), "Teflon_heat_capacitor: parameter mass must be > 0 kg.");
  assert(initial_temperature > 0, "Teflon_heat_capacitor: initial_temperature must be > 0 K.");
  assert(noEvent(T >= T_min_valid and T <= T_max_valid), "Teflon_heat_capacitor: temperature T (" + String(T) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for Cp(T). " + "The temperature is clamped to the valid range for evaluation.", AssertionLevel.warning);
  T_eval = noEvent(if T < T_min_valid then T_min_valid else if T > T_max_valid then T_max_valid else T);
  log10_T = log10(T_eval);
  log10_Cp = a + b*log10_T + c*log10_T^2 + d*log10_T^3 + e*log10_T^4 + f*log10_T^5 + g*log10_T^6 + h*log10_T^7 + i*log10_T^8;
  Cp = 10^log10_Cp;
  assert(noEvent(Cp > 0), "Teflon_heat_capacitor: computed Cp must be positive. Cp=" + String(Cp));
// Energy balance for a lumped thermal mass.
  mass*Cp*der(T) = port.Q_flow;
  annotation(
    experiment(StartTime = 0.0, StopTime = 7200, Tolerance = 1e-006),
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-8, -14}, textColor = {0, 102, 102}, extent = {{-129, 121}, {131, 70}}, textString = "%name"), Text(origin = {-8, -62}, textColor = {0, 102, 102}, extent = {{-69, 7}, {71, -24}}, textString = "m=%mass"), Ellipse(origin = {0, -40}, lineColor = {0, 102, 102}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Ellipse(origin = {0, 38}, lineColor = {0, 102, 102}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Line(origin = {30.9, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {0, 102, 102}, thickness = 3), Line(origin = {-57.1, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {0, 102, 102}, thickness = 3), Rectangle(lineColor = {0, 102, 102}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Ellipse(origin = {0, -9}, fillColor = {193, 232, 232}, pattern = LinePattern.None, fillPattern = FillPattern.Solid, extent = {{-28, 27}, {28, -27}})}),
    Documentation(info = "<html><head></head><body><p>
        Lumped Teflon heat capacitor with temperature-dependent <code>Cp(T)</code> from the archived
        NIST cryogenic materials page.
      </p>
      <p><b>Energy balance:</b> <code>m * Cp(T) * der(T) = Q_flow</code></p>
      <p>
        The specific heat capacity correlation has the form
        <code>log10(Cp) = a + b*log10(T) + c*log10(T)^2 + ... + i*log10(T)^8</code>.
        The evaluation temperature is clamped to 4–300 K.
      </p>
      <p>
        <b>Validity range:</b> 4–300 K.</p>
      <h4>References</h4>
      <ul>
        <li>NIST Cryogenics Technologies Group — Material Properties: Teflon (specific heat).</li>
      </ul>
    </body></html>"));
end Teflon_heat_capacitor;
