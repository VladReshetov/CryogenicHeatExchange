within CryogenicHeatExchange;

model Zerodur_Conductor "Temperature-dependent 1D heat conductor for Zerodur"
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
  parameter SI.Temperature T_min_valid = 2 "Minimum valid temperature for the Zerodur conductivity fit (K)";
  parameter SI.Temperature T_max_valid = 450 "Maximum valid temperature for the Zerodur conductivity fit (K)";
  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------
  SI.Temperature T_avg(start = 293.15, min = 0.01, max = 2000) "Average temperature between ports used to evaluate k(T)";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.ThermalConductivity k_zerodur "Thermal conductivity of Zerodur evaluated at T_eval (W/(m.K))";
  SI.ThermalConductance G "Effective thermal conductance k(T)*A/length (W/K)";
protected
  // ---------------------------------------------------------------------------
  // Internal coefficients (hidden from Parameters window)
  // Reference (from original model):
  //   R.B. Roberts, R.J. Tainsh and G.K. White, Cryogenics, p. 566 (Nov 1982)
  //   and SCHOTT Zerodur datasheet
  // ---------------------------------------------------------------------------
  // Range 1: 2 K – 30 K
  final parameter Real k1_a5 = 1.900294e-008;
  final parameter Real k1_a4 = -1.743635e-006;
  final parameter Real k1_a3 = 5.881934e-005;
  final parameter Real k1_a2 = -8.634612e-004;
  final parameter Real k1_a1 = 1.266769e-002;
  final parameter Real k1_a0 = -5.478644e-003;
  // Range 2: 30 K – 135 K
  final parameter Real k2_a4 = 3.003880e-009;
  final parameter Real k2_a3 = -1.070602e-006;
  final parameter Real k2_a2 = 1.136938e-004;
  final parameter Real k2_a1 = 5.428523e-003;
  final parameter Real k2_a0 = -3.246505e-003;
  // Range 3: 135 K – 250 K
  final parameter Real k3_a3 = 1.196004e-007;
  final parameter Real k3_a2 = -8.156724e-005;
  final parameter Real k3_a1 = 2.062530e-002;
  final parameter Real k3_a0 = -4.255264e-001;
  // Range 4: 250 K – 450 K
  final parameter Real k4_a2 = -4.615807e-007;
  final parameter Real k4_a1 = 1.602784e-003;
  final parameter Real k4_a0 = 1.127134;
  SI.Temperature T_eval "Evaluation temperature clamped to [T_min_valid, T_max_valid]";
equation
  deltaT = port_a.T - port_b.T;
  T_avg = (port_a.T + port_b.T)/2;
// Geometry sanity checks
  assert(noEvent(length > 0), "Zerodur_Conductor: parameter length must be > 0. Given length=" + String(length) + " m.");
  assert(noEvent(A > 0), "Zerodur_Conductor: parameter A must be > 0. Given A=" + String(A) + " m2.");
// Warn and clamp if used outside the intended correlation range.
  assert(noEvent(T_avg >= T_min_valid and T_avg <= T_max_valid), "Zerodur_Conductor: average temperature T_avg (" + String(T_avg) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the conductivity fit. " + "The temperature is clamped to the valid range for evaluation.", AssertionLevel.warning);
  T_eval = noEvent(if T_avg < T_min_valid then T_min_valid else if T_avg > T_max_valid then T_max_valid else T_avg);
// Piecewise polynomial fit for Zerodur conductivity (W/(m.K)) evaluated at T_eval.
  k_zerodur = noEvent(if T_eval <= 30.0 then k1_a5*T_eval^5 + k1_a4*T_eval^4 + k1_a3*T_eval^3 + k1_a2*T_eval^2 + k1_a1*T_eval + k1_a0 else if T_eval <= 135.0 then k2_a4*T_eval^4 + k2_a3*T_eval^3 + k2_a2*T_eval^2 + k2_a1*T_eval + k2_a0 else if T_eval <= 250.0 then k3_a3*T_eval^3 + k3_a2*T_eval^2 + k3_a1*T_eval + k3_a0 else k4_a2*T_eval^2 + k4_a1*T_eval + k4_a0);
  assert(noEvent(k_zerodur > 0), "Zerodur_Conductor: computed k_zerodur must be positive. k_zerodur=" + String(k_zerodur));
  G = k_zerodur*A/length;
  Q_flow = G*deltaT;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-1, 42}, textColor = {11, 76, 124}, extent = {{-96, 55}, {98, 32}}, textString = "%name"), Text(origin = {-3, -59}, textColor = {11, 76, 124}, extent = {{-76, 8}, {78, -25}}, textString = "A=%A\nL=%length"), // Conduction direction arrows (light grey)
    Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Rectangle(lineColor = {11, 76, 124}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6)}),
    Documentation(info = "<html><head></head><body><p>
        One-dimensional heat conductor model for Zerodur. The thermal conductivity <code>k(T)</code>
        is represented by piecewise polynomial fits.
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
        <li>R.B. Roberts, R.J. Tainsh and G.K. White, <i>Thermal properties of Zerodur at low temperatures</i>, <i>Cryogenics</i>, 22(11), 566-568 (1982). DOI: <a href=\"https://doi.org/10.1016/0011-2275(82)90002-9\">10.1016/0011-2275(82)90002-9</a></li>
        <li>SCHOTT Zerodur datasheet.</li>
      </ul>
      <p><b>Valid temperature range:</b> [2 K, 450 K]</p>
    </body></html>"));
end Zerodur_Conductor;
