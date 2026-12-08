within CryogenicHeatExchange;

model Cu_Heat_Conductor "Temperature-dependent 1D heat conductor for OFHC copper"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;
  extends Element1D;
  // ---------------------------------------------------------------------------
  // Parameters (user-facing)
  // ---------------------------------------------------------------------------
  parameter SI.Length length(min = 0, displayUnit = "mm") = 1 "Conductor length (distance between port_a and port_b)";
  parameter SI.Area A(min = 0, displayUnit = "mm2") = 0.1 "Conductor cross-sectional area";
  parameter Integer RRR(min = 50, max = 500) = 150 "Residual resistivity ratio (supported values: 50, 100, 150, 300, 500)" annotation(
    choices(choice = 50, choice = 100, choice = 150, choice = 300, choice = 500));
  parameter SI.Temperature T_min_valid = 4 "Minimum valid temperature for the copper conductivity fit (K)";
  parameter SI.Temperature T_max_valid = 300 "Maximum valid temperature for the copper conductivity fit (K)";
  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------
  SI.Temperature T_avg(start = 293.15, min = 0.01, max = 1200) "Average temperature between ports used to evaluate k(T)";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.ThermalConductivity k_cu "Thermal conductivity of OFHC copper at selected RRR (W/(m.K))";
  SI.ThermalConductance thermalConductance "Effective thermal conductance k(T)*A/length (W/K)";
protected
  SI.Temperature T_eval "Evaluation temperature clamped to [T_min_valid, T_max_valid]";
equation
  deltaT = port_a.T - port_b.T;
  T_avg = (port_a.T + port_b.T)/2;
// Geometry sanity checks
  assert(noEvent(length > 0), "Cu_Heat_Conductor: parameter length must be > 0. Given length=" + String(length) + " m.");
  assert(noEvent(A > 0), "Cu_Heat_Conductor: parameter A must be > 0. Given A=" + String(A) + " m2.");
  assert(RRR == 50 or RRR == 100 or RRR == 150 or RRR == 300 or RRR == 500, "Cu_Heat_Conductor: RRR must be one of 50, 100, 150, 300, or 500.");
  assert(T_min_valid > 0 and T_max_valid > T_min_valid, "Cu_Heat_Conductor: validity bounds must satisfy 0 < T_min_valid < T_max_valid.");
// Warn and clamp if used outside the intended correlation range.
// NOTE: Use an if-equation wrapper to avoid tool-side assumption/simplification.
  if not noEvent(T_avg >= T_min_valid and T_avg <= T_max_valid) then
    assert(false, "Cu_Heat_Conductor: average temperature T_avg (" + String(T_avg) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the selected RRR conductivity fit. " + "The temperature is clamped to the valid range for evaluation.", AssertionLevel.warning);
  end if;
// Clamp evaluation temperature to the validity range.
  T_eval = noEvent(min(max(T_avg, T_min_valid), T_max_valid));
  k_cu = Cu_Conductivity(noEvent(max(T_eval, T_min_valid)), RRR);
  assert(noEvent(k_cu > 0), "Cu_Heat_Conductor: computed k_cu must be positive. k_cu=" + String(k_cu));
  thermalConductance = k_cu*A/length;
  Q_flow = thermalConductance*deltaT;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(lineColor = {140, 90, 20}, fillColor = {230, 150, 51}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), // Conduction direction arrows (light grey)
    Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Text(lineColor = {0, 0, 255}, extent = {{-150, 125}, {150, 85}}, textString = "%name"), Text(origin = {-2, -66}, extent = {{-120, -6}, {120, -36}}, textString = "A=%A\nL=%length")}),
    Documentation(info = "<html><head></head><body><p>
        One-dimensional heat conductor model for OFHC copper. The thermal
        conductivity <code>k(T)</code> uses the RRR-specific NIST correlation over
        <b>[4 K, 300 K]</b>. Select RRR 50, 100, 150, 300, or 500.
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
        Correlation form:
      </p>
      <p style=\"margin-left: 20px;\">
        <code>
          log10(k) = (a + c*sqrt(T) + e*T + g*T^(3/2) + i*T^2)
                     /(1 + b*sqrt(T) + d*T + f*T^(3/2) + h*T^2)
        </code>
      </p>
      <p>
        If <code>T_avg</code> leaves the validity range, a warning is issued and
        the evaluation temperature is clamped to avoid extrapolation.
      </p>
      <p><b>Source:</b> National Institute of Standards and Technology (NIST), Cryogenic Material Properties: OFHC Copper (UNS C10100/C10200).</p>
    </body></html>"));
end Cu_Heat_Conductor;
