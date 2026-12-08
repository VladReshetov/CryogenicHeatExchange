// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model G10_Conductor_Warp
  "Temperature-dependent 1D heat conductor for G-10CR (warp direction)"

  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;

  extends Element1D;

  // ---------------------------------------------------------------------------
  // Parameters (user-facing)
  // ---------------------------------------------------------------------------

  parameter SI.Area A(min = 0, displayUnit = "mm2")
    "Conductor cross-sectional area";

  parameter SI.Length length(min = 0, displayUnit = "mm")
    "Conductor length (distance between port_a and port_b)";

  // Correlation range for the NIST cryogenic materials database fit.
  // Data range: 4–300 K; equation range: 12–300 K.
  final parameter SI.Temperature T_min_valid = 12
    "Minimum valid temperature for k(T) correlation (warp direction)";
  final parameter SI.Temperature T_max_valid = 300
    "Maximum valid temperature for k(T) correlation (warp direction)";

  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------

  SI.Temperature T_avg(start = 293.15, min = 0.01, max = 2000)
    "Average temperature between ports used to evaluate k(T)";

  SI.TemperatureDifference deltaT
    "Temperature difference (port_a.T - port_b.T)";

  SI.ThermalConductivity k_G10_warp
    "Thermal conductivity of G-10CR (warp direction) evaluated at T_eval (W/(m.K))";

  SI.ThermalConductance G
    "Effective thermal conductance k(T)*A/length (W/K)";

protected
  // ---------------------------------------------------------------------------
  // Correlation coefficients (NIST cryogenic materials database)
  // NIST cryogenic materials database form for G-10CR warp direction:
  // log10(k) = a + b*x + c*x^2 + ... + i*x^8, where x = log10(T).
  // k = 10^(...)  (T in K, k in W/(m.K))
  // ---------------------------------------------------------------------------

  final parameter Real a = -2.64827;
  final parameter Real b = 8.80228;
  final parameter Real c = -24.8998;
  final parameter Real d = 41.1625;
  final parameter Real e = -39.8754;
  final parameter Real f = 23.1778;
  final parameter Real g = -7.95635;
  final parameter Real h = 1.48806;
  final parameter Real i = -0.11701;

  SI.Temperature T_eval "Evaluation temperature clamped to [T_min_valid, T_max_valid]";
  Real x "log10(T_eval)";

equation
  deltaT = port_a.T - port_b.T;
  T_avg = (port_a.T + port_b.T) / 2;

  // Geometry sanity checks
  assert(noEvent(length > 0),
    "G10_Conductor_Warp: parameter length must be > 0. Given length=" + String(length) + " m.");
  assert(noEvent(A > 0),
    "G10_Conductor_Warp: parameter A must be > 0. Given A=" + String(A) + " m2.");

  // Validity warning + clamp
  assert(noEvent(T_avg >= T_min_valid and T_avg <= T_max_valid),
    "G10_Conductor_Warp: average temperature T_avg (" + String(T_avg) + " K) is outside the valid range [" +
    String(T_min_valid) + ", " + String(T_max_valid) + "] K for the warp-direction conductivity fit. " +
    "The temperature is clamped to the valid range for evaluation.",
    AssertionLevel.warning);

  T_eval = noEvent(
    if T_avg < T_min_valid then
      T_min_valid
    else if T_avg > T_max_valid then
      T_max_valid
    else
      T_avg);

  x = log10(T_eval);

  // Note: property is for the composite warp direction.
  k_G10_warp = 10^(a + b*x + c*x^2 + d*x^3 + e*x^4 + f*x^5 + g*x^6 + h*x^7 + i*x^8);

  assert(noEvent(k_G10_warp > 0),
    "G10_Conductor_Warp: computed k_G10_warp must be positive. k_G10_warp=" + String(k_G10_warp));

  G = k_G10_warp * A / length;
  Q_flow = G * deltaT;

  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {
      Rectangle(
        lineColor = {60, 60, 60},
        fillColor = {200, 200, 200},
        fillPattern = FillPattern.Solid,
        lineThickness = 3,
        extent = {{-100, 100}, {100, -100}},
        radius = 20),
      Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}},
           color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
      Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}},
           color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
      Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}},
           color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
      Text(origin = {-1, 42}, textColor = {0, 0, 255}, extent = {{-96, 55}, {98, 32}}, textString = "%name"),
      Text(origin = {-3, -59}, textColor = {0, 0, 255}, extent = {{-76, 8}, {78, -25}}, textString = "A=%A\nL=%length")
    }),
    Documentation(info = "<html>
      <p>
        One-dimensional heat conductor model for G-10CR (fiberglass/epoxy composite), using the
        <b>warp direction</b> thermal conductivity correlation from the NIST cryogenic materials database.
      </p>
      <p>
        The conductivity is evaluated at <code>T_avg = (port_a.T + port_b.T)/2</code>, clamped to the
        correlation validity range, and heat flow is computed using Fourier's law:
      </p>
      <p style=\"margin-left: 20px;\">
        <code>Q_flow = (k(T_avg) * A / length) * (port_a.T - port_b.T)</code>
      </p>
      <p>
        <b>Validity range:</b> 12–300 K (equation range per NIST). Data range reported by NIST is 4–300 K.
      </p>
      <h4>References</h4>
      <ul>
        <li><i>Thermal Properties Database for Materials at Cryogenic Temperatures</i>, Ed. Holly M. Veres, p. 4.503.</li>
        <li>J.C. Hust, <i>Thermal Conductivity Of Glass Fiber/Epoxy Composite Support Bands For Cryogenic Dewars</i>, Phase II NBS, Boulder (1984).</li>
        <li>G. Child, L.J. Erics, R.L. Powell, <i>Thermal Conductivity of Solids at Room Temperature and Below</i>, NBS Monograph 131 (1973).</li>
      </ul>
    </html>")
  );

end G10_Conductor_Warp;
