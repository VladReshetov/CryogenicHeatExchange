within CryogenicHeatExchange;

model Teflon_conductor "Temperature-dependent 1D heat conductor for Teflon"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;
  extends Element1D;
  // Parameters (user-facing)
  parameter SI.Area A(min = 0, displayUnit = "mm2") "Conductor cross-sectional area";
  parameter SI.Length length(min = 0, displayUnit = "mm") "Conductor length (distance between port_a and port_b)";
  // NIST page: data range 4–300 K, equation range 4–300 K.
  final parameter SI.Temperature T_min_valid = 4.0 "Minimum valid temperature for the Teflon conductivity fit (K)";
  final parameter SI.Temperature T_max_valid = 300.0 "Maximum valid temperature for the Teflon conductivity fit (K)";
  // Public diagnostics
  SI.Temperature T_mean(start = 293.15, min = 0.01, max = 2000) "Average temperature between ports used to evaluate k(T)";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.ThermalConductivity k_Teflon "Thermal conductivity of Teflon evaluated at T_eval (W/(m.K))";
  SI.ThermalConductance G "Effective thermal conductance k(T)*A/length (W/K)";
protected
  // NIST fit coefficients for:
  //   log10(k) = a + b*log10(T) + c*log10(T)^2 + ... + i*log10(T)^8
  final parameter Real a = 2.7380;
  final parameter Real b = -30.677;
  final parameter Real c = 89.430;
  final parameter Real d = -136.99;
  final parameter Real e = 124.69;
  final parameter Real f = -69.556;
  final parameter Real g = 23.320;
  final parameter Real h = -4.3135;
  final parameter Real i = 0.33829;
  SI.Temperature T_eval "Evaluation temperature clamped to [T_min_valid, T_max_valid]";
  Real log10_T "log10(T_eval)";
  Real log10_k "Polynomial value for log10(k)";
equation
  deltaT = port_a.T - port_b.T;
  T_mean = (port_a.T + port_b.T)/2;
  assert(noEvent(length > 0), "Teflon_conductor: parameter length must be > 0. Given length=" + String(length) + " m.");
  assert(noEvent(A > 0), "Teflon_conductor: parameter A must be > 0. Given A=" + String(A) + " m2.");
  assert(noEvent(T_mean >= T_min_valid and T_mean <= T_max_valid), "Teflon_conductor: average temperature T_mean (" + String(T_mean) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the Teflon conductivity fit. " + "The temperature is clamped to the valid range for evaluation.", AssertionLevel.warning);
  T_eval = noEvent(if T_mean < T_min_valid then T_min_valid else if T_mean > T_max_valid then T_max_valid else T_mean);
  log10_T = log10(T_eval);
  log10_k = a + b*log10_T + c*log10_T^2 + d*log10_T^3 + e*log10_T^4 + f*log10_T^5 + g*log10_T^6 + h*log10_T^7 + i*log10_T^8;
  k_Teflon = 10^log10_k;
  assert(noEvent(k_Teflon > 0), "Teflon_conductor: computed k_Teflon must be positive. k_Teflon=" + String(k_Teflon));
  G = k_Teflon*A/length;
  Q_flow = G*deltaT;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(lineColor = {0, 102, 102}, fillColor = {228, 245, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {210, 210, 210}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {210, 210, 210}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {210, 210, 210}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Text(origin = {-1, 42}, textColor = {0, 102, 102}, extent = {{-96, 55}, {98, 32}}, textString = "%name"), Text(origin = {-3, -59}, textColor = {0, 102, 102}, extent = {{-76, 8}, {78, -25}}, textString = "A=%A\nL=%length")}),
    Documentation(info = "<html><head></head><body><p>
        One-dimensional heat conductor model for Teflon using the archived NIST cryogenic materials
        log-polynomial fit for thermal conductivity.
      </p>
      <p>
        The thermal conductivity is evaluated at the average temperature
        <code>T_mean = (port_a.T + port_b.T)/2</code>, clamped to the correlation validity range, and
        heat flow is computed using Fourier's law:
      </p>
      <p style=\"margin-left: 20px;\">
        <code>Q_flow = (k(T_mean) * A / length) * (port_a.T - port_b.T)</code>
      </p>
      <p>
        The NIST fit has the form
        <code>log10(k) = a + b*log10(T) + c*log10(T)^2 + ... + i*log10(T)^8</code>.
      </p>
      <p>
        <b>Validity range:</b> 4–300 K (data range and equation range reported on the archived NIST page).
      </p>
      <h4>References</h4>
      <ul>
        <li>NIST Cryogenics Technologies Group — Material Properties: Teflon (thermal conductivity).</li>
      </ul>
    </body></html>"));
end Teflon_conductor;
