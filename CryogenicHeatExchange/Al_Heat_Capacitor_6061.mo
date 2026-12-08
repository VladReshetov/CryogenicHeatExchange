within CryogenicHeatExchange;

model Al_Heat_Capacitor_6061
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  // Parameters
  parameter SI.Mass mass = 1.0 "Mass of the Aluminum 6061-T6 component";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature (K)";
  parameter Boolean initializeTemperature = true "Set T = initial_temperature during initialization; false leaves initialization to the surrounding system";
  // Correlation validity bounds (used for clamping and optional validity assertions)
  //
  // Source: NIST Cryogenics Technologies Group (Material Properties: 6061-T6 Aluminum)
  // https://trc.nist.gov/cryogenics/materials/materialproperties.htm
  //
  // NIST page indicates:
  //   - data range: 4–300 K
  //   - equation range: 4–300 K
  parameter SI.Temperature T_min_valid = 4 "Minimum valid temperature for Al 6061-T6 Cp fit (K)";
  parameter SI.Temperature T_max_valid = 300 "Maximum valid temperature for Al 6061-T6 Cp fit (K)";
  // Polynomial coefficients for log10(Cp) as a function of log10(T)
  //
  // The specific heat capacity is calculated from:
  //   log10(Cp) = sum_{i=0..8} coeff[i] * (log10(T))^i
  //   Cp = 10^(log10(Cp))
  //
  // Reference: NIST Cryogenics Technologies Group (see docs HTML in this repository).
  parameter Real coeff0 = 46.6467;
  parameter Real coeff1 = -314.292;
  parameter Real coeff2 = 866.662;
  parameter Real coeff3 = -1298.3;
  parameter Real coeff4 = 1162.27;
  parameter Real coeff5 = -637.795;
  parameter Real coeff6 = 210.351;
  parameter Real coeff7 = -38.3094;
  parameter Real coeff8 = 2.96344;
  // Public Variables (accessible for initialization)
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer) "Temperature of the component";
  // Ports
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port annotation(
    Placement(visible = true, transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90), iconTransformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));
  // Outputs
  SI.SpecificHeatCapacity Cp "Calculated specific heat capacity Cp(T)";
protected
  // Internal variables
  //
  // The Cp correlation is not intended to be extrapolated outside [T_min_valid, T_max_valid].
  // For robustness, Cp is evaluated at a clamped temperature:
  //   T_eval = clamp(T, T_min_valid, T_max_valid)
  SI.Temperature T_eval "Temperature used for evaluating Cp (clamped to validity bounds)";
  // Polynomial evaluation helper variables
  Real log10_T_eval "log10(T_eval)";
  Real log10_Cp "Polynomial value: log10(Cp) at T_eval";
initial equation
  if initializeTemperature then
    T = initial_temperature;
  end if;
equation
// Lumped thermal mass assumption:
// The component temperature is equal to the connected heat port temperature.
  T = port.T;
// Parameter sanity checks (kept in the equation section to be tool-visible)
  assert(mass > 0, "Parameter mass must be > 0 kg.");
  assert(initial_temperature > 0, "Al_Heat_Capacitor_6061: initial_temperature must be > 0 K.");
  assert(T_min_valid > 0, "Parameter T_min_valid must be > 0 K (log10 requires positive input).");
  assert(T_max_valid > T_min_valid, "Parameter T_max_valid must be greater than T_min_valid.");
// Clamp evaluation temperature to the fit validity bounds.
// noEvent(...) avoids event generation when crossing the clamp thresholds.
  T_eval = noEvent(if T < T_min_valid then T_min_valid else if T > T_max_valid then T_max_valid else T);
// Evaluate the polynomial correlation for Cp(T_eval)
  log10_T_eval = log10(T_eval);
  log10_Cp = coeff0 + coeff1*log10_T_eval + coeff2*log10_T_eval^2 + coeff3*log10_T_eval^3 + coeff4*log10_T_eval^4 + coeff5*log10_T_eval^5 + coeff6*log10_T_eval^6 + coeff7*log10_T_eval^7 + coeff8*log10_T_eval^8;
  Cp = 10^log10_Cp;
  assert(noEvent(Cp > 0), "Al_Heat_Capacitor_6061: computed Cp must be > 0 J/(kg.K).");
// Energy balance for a lumped thermal mass:
//   port.Q_flow = m * Cp(T) * dT/dt
//
// Note:
// - This uses Cp(T_eval), where T_eval clamps the validity bounds for robustness.
// - This is a common approximation for temperature-dependent Cp over small time steps.
  mass*Cp*der(T) = port.Q_flow;
// Validity assertion for the correlation (does not change the dynamics).
// noEvent(...) avoids unnecessary events if the temperature touches the bounds.
  assert(noEvent(T >= T_min_valid and T <= T_max_valid), "Temperature T (" + String(T) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for Aluminum 6061-T6 (NIST Cp fit).", AssertionLevel.warning);
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-8, -14}, textColor = {11, 76, 124}, extent = {{-129, 121}, {131, 70}}, textString = "%name"), Text(origin = {-8, -62}, textColor = {11, 76, 124}, extent = {{-69, 7}, {71, -24}}, textString = "m=%mass"), Ellipse(origin = {0, -40}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Ellipse(origin = {0, 38}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Line(origin = {30.9, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3), Line(origin = {-57.1, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3), Rectangle(lineColor = {11, 76, 124}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Ellipse(origin = {0, -9}, fillColor = {240, 240, 240}, pattern = LinePattern.None, fillPattern = FillPattern.VerticalCylinder, extent = {{-28, 27}, {28, -27}})}),
    Diagram(coordinateSystem(initialScale = 0.1), graphics = {Ellipse(lineColor = {255, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid, extent = {{-6, -1}, {6, -12}}, endAngle = 360), Text(extent = {{11, 13}, {50, -25}}, textString = "T"), Line(points = {{0, -12}, {0, -96}}, color = {255, 0, 0}), Ellipse(origin = {-10, -12}, extent = {{-90, 112}, {110, -88}}, endAngle = 360)}),
    Documentation(info = "<html><head></head><body><p>
          This model represents the heat capacity of Aluminum 6061-T6 (UNS A96061). The specific heat
          capacity (Cp) is modeled as a function of temperature using the NIST Cryogenics curve fit.
        </p>
        <p><b>Curve fit equation (NIST):</b></p>
        <ul>
          <li><code>log10(Cp) = a + b*log10(T) + c*log10(T)^2 + ... + i*log10(T)^8</code></li>
          <li><code>Cp = 10^(log10(Cp))</code></li>
        </ul>
        <p>
          To avoid extrapolation, the evaluation temperature is clamped to the documented fit range.
        </p>
        <p><b>Valid temperature range (equation range):</b> [4 K, 300 K]</p>
        <p><b>Reference:</b></p>
        <ul>
          <li>NIST Cryogenics Technologies Group — Material Properties: 6061-T6 Aluminum (Specific Heat)</li>
        </ul>
        </body></html>"));
end Al_Heat_Capacitor_6061;
