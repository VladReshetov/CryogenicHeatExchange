within CryogenicHeatExchange;

model SS304_Conductor "Temperature-dependent 1D heat conductor for Stainless Steel 304"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;
  extends Element1D;
  // ---------------------------------------------------------------------------
  // Parameters (user-facing)
  // ---------------------------------------------------------------------------
  parameter SI.Length length(min = 0, displayUnit = "mm") "Conductor length (distance between port_a and port_b)";
  parameter SI.Area A(min = 0, displayUnit = "mm2") "Conductor cross-sectional area";
  // Correlation validity bounds (used for clamping and optional validity assertions)
  parameter SI.Temperature T_min_valid = 1 "Minimum valid temperature for the SS304 conductivity fit (K)";
  parameter SI.Temperature T_max_valid = 300 "Maximum valid temperature for the SS304 conductivity fit (K)";
  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------
  SI.Temperature T_avg(start = 293.15, min = 0.01, max = 2000) "Average temperature between ports used to evaluate k(T)";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.ThermalConductivity k_ss304 "Thermal conductivity of SS304 evaluated at T_eval (W/(m.K))";
  SI.ThermalConductance G "Effective thermal conductance k(T)*A/length (W/K)";
protected
  // ---------------------------------------------------------------------------
  // Internal coefficients (hidden from Parameters window)
  // ---------------------------------------------------------------------------
  final parameter Real a = -1.4087;
  final parameter Real b = 1.3982;
  final parameter Real c = 0.2543;
  final parameter Real d = -0.6260;
  final parameter Real e = 0.2334;
  final parameter Real f = 0.4256;
  final parameter Real g = -0.4658;
  final parameter Real h = 0.1650;
  final parameter Real i = -0.0199;
  SI.Temperature T_eval "Evaluation temperature clamped to [T_min_valid, T_max_valid]";
  Real log10_T;
equation
  deltaT = port_a.T - port_b.T;
  T_avg = (port_a.T + port_b.T)/2;
// Geometry sanity checks
  assert(noEvent(length > 0), "SS304_Conductor: parameter length must be > 0. Given length=" + String(length) + " m.");
  assert(noEvent(A > 0), "SS304_Conductor: parameter A must be > 0. Given A=" + String(A) + " m2.");
// Warn and clamp if used outside the intended correlation range.
  assert(noEvent(T_avg >= T_min_valid and T_avg <= T_max_valid), "SS304_Conductor: average temperature T_avg (" + String(T_avg) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the conductivity fit. " + "The temperature is clamped to the valid range for evaluation.", AssertionLevel.warning);
  T_eval = noEvent(if T_avg < T_min_valid then T_min_valid else if T_avg > T_max_valid then T_max_valid else T_avg);
// SS304 conductivity fit evaluated at T_eval.
  log10_T = noEvent(log10(T_eval));
  k_ss304 = noEvent(10^(a + log10_T*(b + log10_T*(c + log10_T*(d + log10_T*(e + log10_T*(f + log10_T*(g + log10_T*(h + log10_T*i)))))))));
  assert(noEvent(k_ss304 > 0), "SS304_Conductor: computed k_ss304 must be positive. k_ss304=" + String(k_ss304));
  G = k_ss304*A/length;
  Q_flow = G*deltaT;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-1, 42}, textColor = {11, 76, 124}, extent = {{-96, 55}, {98, 32}}, textString = "%name"), Text(origin = {-3, -59}, textColor = {11, 76, 124}, extent = {{-76, 8}, {78, -25}}, textString = "A=%A\nL=%length"), // Conduction direction arrows (light grey)
    Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Rectangle(lineColor = {11, 76, 124}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6)}),
    Documentation(info = "<html><head></head><body><p>
        One-dimensional heat conductor model for Stainless Steel 304 (SS304). Thermal conductivity
        follows the NIST eighth-degree polynomial in <code>log10(T)</code>:
      </p>
      <p>
        <code>log10(k) = a + b*x + c*x^2 + d*x^3 + e*x^4 + f*x^5 + g*x^6 + h*x^7 + i*x^8</code>,
        where <code>x = log10(T)</code>, <code>T</code> is in kelvin, and <code>k</code> is in W/(m.K).
        The coefficients are <code>a=-1.4087</code>, <code>b=1.3982</code>, <code>c=0.2543</code>,
        <code>d=-0.6260</code>, <code>e=0.2334</code>, <code>f=0.4256</code>, <code>g=-0.4658</code>,
        <code>h=0.1650</code>, and <code>i=-0.0199</code>.
      </p>
      <p>
        The source equation range is 1–300 K; the data range is 4–300 K, with a stated curve-fit
        error of 2% relative to the data. By default, conductivity is evaluated over 1–300 K.
        Temperatures outside the configured validity bounds issue a warning and are clamped to
        those bounds.
      </p>
      <p>
        Conductivity is evaluated at the average boundary temperature
        <code>T_avg = (port_a.T + port_b.T)/2</code>. Heat flow follows the lumped Fourier law:
        <code>Q_flow = (k(T_avg) * A / length) * (port_a.T - port_b.T)</code>.
      </p>
      <p><b>Reference:</b> NIST Cryogenics Technologies Group, <i>Material Properties: 304 Stainless (UNS S30400)</i>, thermal conductivity. <a href=\"https://trc.nist.gov/cryogenics/materials/304Stainless/304Stainless_rev.htm\">NIST source page</a>.</p>
    </body></html>"));
end SS304_Conductor;
