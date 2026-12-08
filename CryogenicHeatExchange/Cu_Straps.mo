within CryogenicHeatExchange;

model Cu_Straps "Temperature-dependent 1D heat conductor for copper straps"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;
  // Use the standard 1D heat-transfer interface (provides port_a, port_b, dT, Q_flow)
  extends Element1D;
  // Geometry
  parameter SI.Length width(min = 0, displayUnit = "mm") "Strap width (mm)";
  parameter SI.Length length(min = 0, displayUnit = "mm") "Strap length (mm)";
  parameter SI.Length thickness(min = 0, displayUnit = "mm") "Strap thickness (mm)";
  parameter Integer RRR(min = 50, max = 500) = 150 "Residual resistivity ratio (supported values: 50, 100, 150, 300, 500)" annotation(
    choices(choice = 50, choice = 100, choice = 150, choice = 300, choice = 500));
  // Correlation validity range
  parameter SI.Temperature T_min_valid = 4 "Minimum valid temperature for the correlation (K)";
  parameter SI.Temperature T_max_valid = 300 "Maximum valid temperature for the correlation (K)";
  // Public diagnostics
  SI.Temperature T_avg(start = 293.15, min = 0.01, max = 1200) "Average temperature between ports used to evaluate k(T)";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.ThermalConductivity k_cu "Thermal conductivity of OFHC copper at selected RRR (W/(m.K))";
  SI.ThermalConductance thermalConductance "Effective thermal conductance k(T)*A/length (W/K)";
  SI.Area A "Cross-sectional area (m2)";
protected
  SI.Temperature T_eval "Evaluation temperature clamped to [T_min_valid, T_max_valid]";
equation
// Geometry
  A = width*thickness;
  deltaT = port_a.T - port_b.T;
  T_avg = (port_a.T + port_b.T)/2;
// Geometry sanity checks
  assert(noEvent(length > 0), "Cu_Straps: parameter length must be > 0. Given length=" + String(length) + " m.");
  assert(noEvent(width > 0), "Cu_Straps: parameter width must be > 0. Given width=" + String(width) + " m.");
  assert(noEvent(thickness > 0), "Cu_Straps: parameter thickness must be > 0. Given thickness=" + String(thickness) + " m.");
  assert(noEvent(A > 0), "Cu_Straps: computed cross-sectional area A must be > 0.");
// Validity bounds sanity checks
  assert(noEvent(T_min_valid > 0), "Cu_Straps: parameter T_min_valid must be > 0 K. Given T_min_valid=" + String(T_min_valid) + " K.");
  assert(noEvent(T_max_valid > T_min_valid), "Cu_Straps: parameter T_max_valid must be > T_min_valid. Given T_max_valid=" + String(T_max_valid) + " K, T_min_valid=" + String(T_min_valid) + " K.");
  assert(RRR == 50 or RRR == 100 or RRR == 150 or RRR == 300 or RRR == 500, "Cu_Straps: RRR must be one of 50, 100, 150, 300, or 500.");
// Warn if used outside the intended correlation range (but keep simulation running).
// NOTE: Implemented as an if-equation (instead of assert(condition, ...)) to avoid
// any potential tool-side assumption/simplification based on the asserted condition.
  if not noEvent(T_avg >= T_min_valid and T_avg <= T_max_valid) then
    assert(false, "Cu_Straps: average temperature T_avg (" + String(T_avg) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the selected RRR conductivity fit. " + "The temperature is clamped to the valid range for evaluation.", AssertionLevel.warning);
  end if;
// Clamp evaluation temperature to the validity range.
// Using min/max avoids nested if-expressions and keeps T_eval well-defined even if
// T_avg temporarily goes non-physical during nonlinear iterations.
  T_eval = noEvent(min(max(T_avg, T_min_valid), T_max_valid));
  k_cu = Cu_Conductivity(noEvent(max(T_eval, T_min_valid)), RRR);
  assert(noEvent(k_cu > 0), "Cu_Straps: computed k_cu must be positive. k_cu=" + String(k_cu));
  thermalConductance = k_cu*A/length;
  Q_flow = thermalConductance*deltaT;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(lineColor = {140, 90, 20}, fillColor = {230, 150, 51}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Text(lineColor = {0, 0, 255}, extent = {{-150, 125}, {150, 85}}, textString = "%name"), Text(origin = {-2, -66}, extent = {{-120, -6}, {120, -36}}, textString = "A=%A\nL=%length")}),
    Documentation(info = "<html><head></head><body><p>
        One-dimensional heat conductor model for copper straps using the NIST OFHC copper
        conductivity correlation selected by RRR. The conductivity is evaluated at the average
        temperature <code>T_avg = (port_a.T + port_b.T)/2</code> (clamped to the validity range).
      </p>
      <p>
        Heat flow is computed using the lumped Fourier law:
      </p>
      <p style=\"margin-left: 20px;\">
        <code>Q_flow = (k(T_avg) * A / length) * (port_a.T - port_b.T)</code>
      </p>
      <p><b>Source:</b> National Institute of Standards and Technology (NIST), Cryogenic Material Properties: OFHC Copper (UNS C10100/C10200).</p>
    </body></html>"));
end Cu_Straps;
