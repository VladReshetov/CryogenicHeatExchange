within CryogenicHeatExchange;

model Ti6Al4V_Conductor "Temperature-dependent 1D heat conductor for Ti-6Al-4V"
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
  parameter SI.Temperature T_min_valid = 4 "Minimum valid temperature for the Ti-6Al-4V conductivity fit (K)";
  parameter SI.Temperature T_max_valid = 811 "Maximum valid temperature for the Ti-6Al-4V conductivity fit (K)";
  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------
  SI.Temperature T_avg(start = 293.15, min = 0.01, max = 2000) "Average temperature between ports used to evaluate k(T)";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.ThermalConductivity k_Ti6Al4V "Thermal conductivity of Ti-6Al-4V evaluated at T_eval (W/(m.K))";
  SI.ThermalConductance G "Effective thermal conductance k(T)*A/length (W/K)";
protected
  // ---------------------------------------------------------------------------
  // Internal coefficients (hidden from Parameters window)
  // Sources: O. Umezawa and K. Ishikawa, Cryogenics, v32(10), p873 (1992)
  //          Deem, Wood and Lucks, Trans. Metall. Soc. AIME, v212, p520 (1958)
  // Material: bal. Ti, 6 Al, 4 V (wt%), mill-annealed, UNS R56400
  // ---------------------------------------------------------------------------
  // Range 1: 4 K <= T < 9 K  (2nd order)
  final parameter Real r1_a2 = -1.785714e-004;
  final parameter Real r1_a1 = 1.026071e-001;
  final parameter Real r1_a0 = -8.721429e-002;
  // Range 2: 9 K <= T < 311 K  (3rd order)
  final parameter Real r2_a3 = 3.681380e-007;
  final parameter Real r2_a2 = -2.883179e-004;
  final parameter Real r2_a1 = 7.648919e-002;
  final parameter Real r2_a0 = 1.560505e-001;
  // Range 3: 311 K <= T <= 811 K  (3rd order)
  final parameter Real r3_a3 = -2.273481e-008;
  final parameter Real r3_a2 = 4.468662e-005;
  final parameter Real r3_a1 = -1.485211e-002;
  final parameter Real r3_a0 = 8.114005e+000;
  SI.Temperature T_eval "Evaluation temperature clamped to the supported fit interval";
equation
  deltaT = port_a.T - port_b.T;
  T_avg = (port_a.T + port_b.T)/2;
// Geometry sanity checks
  assert(noEvent(length > 0), "Ti6Al4V_Conductor: parameter length must be > 0. Given length=" + String(length) + " m.");
  assert(noEvent(A > 0), "Ti6Al4V_Conductor: parameter A must be > 0. Given A=" + String(A) + " m2.");
  assert(T_min_valid >= 4 and T_max_valid <= 811 and T_max_valid > T_min_valid, "Ti6Al4V_Conductor: require 4 <= T_min_valid < T_max_valid <= 811 K.");
// Warn and clamp if used outside the intended correlation range.
  assert(noEvent(T_avg >= T_min_valid and T_avg <= T_max_valid), "Ti6Al4V_Conductor: average temperature T_avg (" + String(T_avg) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the conductivity fit. " + "Evaluation is clamped to finite endpoint values for numerical robustness only; this is not a valid extension of the correlation.", AssertionLevel.warning);
  T_eval = noEvent(min(T_max_valid, max(T_min_valid, T_avg)));
  k_Ti6Al4V = noEvent(if T_eval < 9.0 then r1_a2*T_eval^2 + r1_a1*T_eval + r1_a0 else if T_eval < 311.0 then r2_a3*T_eval^3 + r2_a2*T_eval^2 + r2_a1*T_eval + r2_a0 else r3_a3*T_eval^3 + r3_a2*T_eval^2 + r3_a1*T_eval + r3_a0);
  assert(noEvent(k_Ti6Al4V > 0), "Ti6Al4V_Conductor: computed k_Ti6Al4V must be positive. k_Ti6Al4V=" + String(k_Ti6Al4V));
  G = k_Ti6Al4V*A/length;
  Q_flow = G*deltaT;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-1, 42}, textColor = {80, 80, 80}, extent = {{-96, 55}, {98, 32}}, textString = "%name"), Text(origin = {-3, -59}, textColor = {80, 80, 80}, extent = {{-76, 8}, {78, -25}}, textString = "A=%A\nL=%length"), // Conduction direction arrows (light grey)
    Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Rectangle(lineColor = {80, 80, 80}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6)}),
    Documentation(info = "<html><head></head><body><p>
        One-dimensional heat conductor model for Ti-6Al-4V (UNS R56400, mill-annealed). The thermal
        conductivity <code>k(T)</code> is represented by piecewise polynomial fits.
      </p>
      <p>
        The conductivity is evaluated at the average temperature
        <code>T_avg = (port_a.T + port_b.T)/2</code> (clamped to the validity range).
        Heat flow is computed using the lumped Fourier law:
      </p>
      <p style=\"margin-left: 20px;\">
        <code>Q_flow = (k(T_avg) * A / length) * (port_a.T - port_b.T)</code>
      </p>
      <p>
        If <code>T_avg</code> leaves the validity range, a warning is issued and the evaluation
        temperature is clamped to finite endpoint values for numerical robustness only. This is not a valid extension of the material correlation.
      </p>
      <p>
        Three ranges are used: a 2nd-order fit from 4–9 K, and two 3rd-order fits covering
        9–311 K and 311–811 K respectively.
      </p>
      <p><b>References:</b></p>
      <ul>
        <li>O. Umezawa and K. Ishikawa, <i>Electrical and thermal conductivities and magnetization of some austenitic steels, titanium and titanium alloys at cryogenic temperatures</i>, <i>Cryogenics</i>, 32(10), 873-880 (1992). DOI: <a href=\"https://doi.org/10.1016/0011-2275(92)90353-C\">10.1016/0011-2275(92)90353-C</a></li>
        <li>H.W. Deem, W.D. Wood, and C.F. Lucks, <i>The Relationship Between Electrical and Thermal Conductivities of Titanium Alloys</i>, <i>Transactions of the Metallurgical Society of AIME</i>, 212, 520-523 (1958).</li>
      </ul>
    </body></html>"));
end Ti6Al4V_Conductor;
