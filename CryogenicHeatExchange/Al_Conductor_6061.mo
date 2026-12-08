within CryogenicHeatExchange;

model Al_Conductor_6061
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  // Use the standard 1D heat-transfer interface (provides port_a, port_b, dT, Q_flow)
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;
  extends Element1D;
  // Parameters
  parameter SI.Length length(displayUnit = "mm") "Conductor length (distance between port_a and port_b)";
  parameter SI.Area A(displayUnit = "mm2") "Conductor cross-sectional area";
  // Validity range for the material property fit used below.
  //
  // Source: NIST Cryogenics Technologies Group (Material Properties: 6061-T6 Aluminum)
  // https://trc.nist.gov/cryogenics/materials/materialproperties.htm
  //
  // NIST page indicates:
  //   - data range: 4–300 K
  //   - equation range: 1–300 K
  //
  // This model clamps evaluation to the equation range.
  parameter SI.Temperature T_min_valid = 1 "Minimum valid temperature for the Al6061 conductivity fit (K)";
  parameter SI.Temperature T_max_valid = 300 "Maximum valid temperature for the Al6061 conductivity fit (K)";
  // Public Variables (accessible for initialization / inspection)
  //
  // Note: k(T) is evaluated at an average temperature as a common engineering approximation
  //       for temperature-dependent conductivity in a 2-port lumped conductor model.
  SI.Temperature T_mean(start = 293.15, min = 1, max = 1200) "Average temperature between ports (used to evaluate k(T))";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.ThermalConductivity k_Al6061 "Thermal conductivity of Al6061-T6 evaluated at T_mean (W/(m.K))";
  SI.ThermalConductance thermalConductance "Effective thermal conductance between ports (W/K)";
protected
  // NIST curve fit coefficients (hidden from Parameters window)
  //
  // Curve fit equation of the form:
  //   log10(k) = a + b*log10(T) + c*log10(T)^2 + ... + i*log10(T)^8
  //   k = 10^(log10(k))
  //
  // Coefficients (W/(m.K)) from the NIST material properties page.
  // Internal alias for readability (kept protected to preserve the public interface expected by tests).
  final parameter SI.Area crossArea = A "Conductor cross-sectional area (internal alias)";
  // Coefficients a..i in the NIST expression.
  final parameter Real coeff0 = 0.07918;
  final parameter Real coeff1 = 1.0957;
  final parameter Real coeff2 = -0.07277;
  final parameter Real coeff3 = 0.08084;
  final parameter Real coeff4 = 0.02803;
  final parameter Real coeff5 = -0.09464;
  final parameter Real coeff6 = 0.04179;
  final parameter Real coeff7 = -0.00571;
  final parameter Real coeff8 = 0.0;
  SI.Temperature T_mean_clamped "T_mean clamped to the fit validity range to prevent extrapolation";
  // Polynomial evaluation helper variables
  Real log10_T "log10(T_mean_clamped)";
  Real log10_k "Polynomial value: log10(k)";
equation
// Mean and difference temperatures used for the linear conduction law.
// Using the mean temperature is a common approximation for temperature-dependent k(T).
  deltaT = port_a.T - port_b.T;
  T_mean = (port_a.T + port_b.T)/2;
// Basic parameter validity checks (fail fast on non-physical geometry).
  assert(noEvent(length > 0), "Parameter length must be > 0. Given length=" + String(length) + " m.");
  assert(noEvent(A > 0), "Parameter A must be > 0. Given A=" + String(A) + " m2.");
// Guard against using the polynomial outside its intended range.
// Warn (instead of stopping) and clamp to maintain robustness in larger system models.
  assert(noEvent(T_mean >= T_min_valid and T_mean <= T_max_valid), "Average temperature T_mean (" + String(T_mean) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the Al6061 conductivity fit. " + "The temperature is clamped to the valid range for evaluation.", AssertionLevel.warning);
// Clamp evaluation temperature without event generation.
  T_mean_clamped = noEvent(if T_mean < T_min_valid then T_min_valid else if T_mean > T_max_valid then T_max_valid else T_mean);
// NIST log-polynomial approximation for thermal conductivity k(T).
// Evaluate without events to avoid spurious state events.
  log10_T = log10(T_mean_clamped);
  log10_k = coeff0 + coeff1*log10_T + coeff2*log10_T^2 + coeff3*log10_T^3 + coeff4*log10_T^4 + coeff5*log10_T^5 + coeff6*log10_T^6 + coeff7*log10_T^7 + coeff8*log10_T^8;
  k_Al6061 = 10^log10_k;
// Geometry scaling: G = k*A/length.
  thermalConductance = k_Al6061*crossArea/length;
// Heat flow from port_a to port_b using the standard two-port linear conduction law:
//   Q_flow = G * (port_a.T - port_b.T)
  Q_flow = thermalConductance*deltaT;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-1, 42}, textColor = {180, 130, 20}, extent = {{-96, 55}, {98, 32}}, textString = "%name"), Text(origin = {-3, -59}, textColor = {180, 130, 20}, extent = {{-76, 8}, {78, -25}}, textString = "A=%A\nL=%length"), // Conduction direction arrows (light grey)
    Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Rectangle(lineColor = {180, 130, 20}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6)}),
    Documentation(info = "<html><head></head><body><p>
          Heat conduction model for Aluminum 6061-T6 (UNS A96061) using the NIST Cryogenics
          log-polynomial fit for thermal conductivity as a function of temperature.
        </p>
        <p>
          The thermal conductivity <code>k(T)</code> is evaluated at the average temperature
          <code>T_mean = (port_a.T + port_b.T)/2</code>, and the heat flow is computed using
          the linear conduction law:
        </p>
        <p style=\"margin-left: 20px;\">
          <code>Q_flow = (k(T_mean)*A/length) * (port_a.T - port_b.T)</code>
        </p>
        <p>
          The polynomial fit is valid in the range <b>[1 K, 300 K]</b>. If <code>T_mean</code>
          leaves this range, a warning is issued and the temperature is clamped to avoid
          extrapolation.
        </p>
        <p><b>Sources:</b></p><p>NIST Cryogenics Technologies Group — Material Properties: 6061-T6 Aluminum (Thermal Conductivity)</p>
      </body></html>"));
end Al_Conductor_6061;
