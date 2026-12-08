within CryogenicHeatExchange;

model Invar36_Conductor "Temperature-dependent 1D heat conductor for Invar 36"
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
  parameter SI.Temperature T_min_valid = 4 "Minimum valid temperature for the Invar36 conductivity fit (K)";
  parameter SI.Temperature T_max_valid = 813 "Maximum valid temperature for the Invar36 conductivity fit (K)";
  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------
  SI.Temperature T_avg(start = 293.15, min = 0.01, max = 2000) "Average temperature between ports used to evaluate k(T)";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.ThermalConductivity k_inv36 "Thermal conductivity of Invar36 evaluated at T_eval (W/(m.K))";
  SI.ThermalConductance G "Effective thermal conductance k(T)*A/length (W/K)";
protected
  // ---------------------------------------------------------------------------
  // Internal coefficients (hidden from Parameters window)
  // 6th-order polynomial fit: k = a6*T^6 + a5*T^5 + ... + a0
  // Source: Watson & Robinson (1961), NIST Cryogenics Technologies Group
  // ---------------------------------------------------------------------------
  final parameter Real a6 = 2.622104954e-16;
  final parameter Real a5 = -3.908545025e-13;
  final parameter Real a4 = -9.478202780e-11;
  final parameter Real a3 = 4.728236224e-07;
  final parameter Real a2 = -3.253143376e-04;
  final parameter Real a1 = 1.083168293e-01;
  final parameter Real a0 = -3.750912035e-01;
  SI.Temperature T_eval "Evaluation temperature clamped to [T_min_valid, T_max_valid]";
equation
  deltaT = port_a.T - port_b.T;
  T_avg = (port_a.T + port_b.T)/2;
// Geometry sanity checks
  assert(noEvent(length > 0), "Invar36_Conductor: parameter length must be > 0. Given length=" + String(length) + " m.");
  assert(noEvent(A > 0), "Invar36_Conductor: parameter A must be > 0. Given A=" + String(A) + " m2.");
// Warn and clamp if used outside the intended correlation range.
  assert(noEvent(T_avg >= T_min_valid and T_avg <= T_max_valid), "Invar36_Conductor: average temperature T_avg (" + String(T_avg) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the conductivity fit. " + "The temperature is clamped to the valid range for evaluation.", AssertionLevel.warning);
  T_eval = noEvent(if T_avg < T_min_valid then T_min_valid else if T_avg > T_max_valid then T_max_valid else T_avg);
  k_inv36 = a6*T_eval^6 + a5*T_eval^5 + a4*T_eval^4 + a3*T_eval^3 + a2*T_eval^2 + a1*T_eval + a0;
  assert(noEvent(k_inv36 > 0), "Invar36_Conductor: computed k_inv36 must be positive. k_inv36=" + String(k_inv36));
  G = k_inv36*A/length;
  Q_flow = G*deltaT;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-1, 42}, textColor = {120, 40, 0}, extent = {{-96, 55}, {98, 32}}, textString = "%name"), Text(origin = {-3, -59}, textColor = {120, 40, 0}, extent = {{-76, 8}, {78, -25}}, textString = "A=%A\nL=%length"), // Conduction direction arrows (light grey)
    Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Rectangle(lineColor = {120, 40, 0}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6)}),
    Documentation(info = "<html><head></head><body><p>
        One-dimensional heat conductor model for Invar 36. The thermal conductivity
        <code>k(T)</code> is represented by a 6th-order polynomial fit.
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
        temperature is clamped to avoid extrapolation.
      </p>
      <p><b>References:</b></p>
      <ul>
        <li>Watson, T.W. and Robinson, H.E., <i>Thermal Conductivity of Some Commercial Iron-Nickel Alloys</i>, <i>Journal of Heat Transfer</i>, 83(4), 403-407 (1961). DOI: <a href=\"https://doi.org/10.1115/1.3683651\">10.1115/1.3683651</a></li>
        <li>NIST Cryogenics Technologies Group, <a href=\"https://trc.nist.gov/cryogenics/\">https://trc.nist.gov/cryogenics/</a> (redirected from http://cryogenics.nist.gov/)</li>
      </ul>
    </body></html>"));
end Invar36_Conductor;
