within CryogenicHeatExchange;

model Indium_Conductor "Temperature-dependent 1D heat conductor for solid polycrystalline indium"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;
  extends Element1D;
  // ---------------------------------------------------------------------------
  // Parameters (user-facing)
  // ---------------------------------------------------------------------------
  parameter SI.Length length(min = 0, displayUnit = "mm") = 0.1 "Conductor length (distance between port_a and port_b)" annotation(
    Dialog(tab = "Component", group = "Component"));
  parameter SI.Area A(min = 0, displayUnit = "mm2") = 1e-6 "Conductor cross-sectional area" annotation(
    Dialog(tab = "Component", group = "Component"));
  parameter SI.Temperature T_min_valid = 0 "Lower tabulated temperature of the solid indium conductivity table (K)" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  parameter SI.Temperature T_max_valid = 429.784 "Upper tabulated temperature of the solid indium conductivity table (K)" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------
  SI.Temperature T_avg(start = 293.15, min = 0, max = 1200) "Average temperature between ports used to evaluate k(T)";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.ThermalConductivity k_ind "Thermal conductivity of solid polycrystalline indium at T_eval (W/(m.K))";
  SI.ThermalConductance G "Effective thermal conductance k(T)*A/length (W/K)";
protected
  // Solid-phase polycrystalline-indium conductivity table converted from the
  // source units W/(cm.K) to W/(m.K). The upper limit 429.784 K is the
  // tabulated melting point, so no liquid-phase values are represented.
  final parameter SI.Temperature T_table[44] = {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 18, 20, 25, 30, 35, 40, 45, 50, 60, 70, 80, 90, 100, 123.2, 150, 173.2, 200, 223.2, 250, 273.2, 298.2, 300, 323.2, 350, 373.2, 400, 429.784} "Table temperatures in ascending order (K)";
  final parameter SI.ThermalConductivity k_table[44] = {0, 4020, 6490, 6400, 4960, 3240, 2070, 1410, 1010, 747, 588, 486, 412, 359, 318, 286, 261, 222, 194, 151, 128, 115, 109, 106, 104, 102, 100, 99.2, 98.3, 97.6, 95.8, 93.9, 92, 89.7, 87.8, 85.6, 83.7, 81.8, 81.6, 79.8, 77.8, 76.2, 74.5, 72.9} "Conductivity values paired with T_table (W/(m.K))";
  SI.Temperature T_eval "Evaluation temperature clamped to [T_min_valid, T_max_valid]";

  function lookupConductivity
    "Piecewise-linear interpolation of tabulated conductivity with endpoint holding"
    input SI.Temperature T "Evaluation temperature (K)";
    input SI.Temperature Ts[:] "Ascending table temperatures (K)";
    input SI.ThermalConductivity ks[:] "Conductivity values paired with Ts (W/(m.K))";
    output SI.ThermalConductivity k "Interpolated conductivity (W/(m.K))";
  algorithm
    k := ks[size(ks, 1)];
    for index in 1:size(Ts, 1) - 1 loop
      if T >= Ts[index] and T <= Ts[index + 1] then
        k := ks[index] + (T - Ts[index])*(ks[index + 1] - ks[index])/(Ts[index + 1] - Ts[index]);
      end if;
    end for;
  end lookupConductivity;
equation
  deltaT = port_a.T - port_b.T;
  T_avg = (port_a.T + port_b.T)/2;
// Geometry and validity-range sanity checks
  assert(noEvent(length > 0), "Indium_Conductor: parameter length must be > 0. Given length=" + String(length) + " m.");
  assert(noEvent(A > 0), "Indium_Conductor: parameter A must be > 0. Given A=" + String(A) + " m2.");
  assert(noEvent(T_min_valid >= 0 and T_max_valid > T_min_valid), "Indium_Conductor: validity bounds must satisfy 0 <= T_min_valid < T_max_valid.");
// Warn and clamp if used outside the tabulated solid-phase range.
// NOTE: Use an if-equation wrapper to avoid tool-side assumption/simplification.
  if not noEvent(T_avg >= T_min_valid and T_avg <= T_max_valid) then
    assert(false, "Indium_Conductor: average temperature T_avg (" + String(T_avg) + " K) is outside the tabulated solid-phase range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K. The evaluation temperature is clamped to the tabulated range, which does not represent liquid indium above the melting point.", AssertionLevel.warning);
  end if;
// Clamp evaluation temperature to the tabulated range.
  T_eval = noEvent(min(max(T_avg, T_min_valid), T_max_valid));
  k_ind = noEvent(lookupConductivity(T_eval, T_table, k_table));
  assert(noEvent(k_ind >= 0), "Indium_Conductor: computed k_ind must be >= 0. k_ind=" + String(k_ind));
  G = k_ind*A/length;
  Q_flow = G*deltaT;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), // Conduction direction arrows (light grey)
    Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Text(textColor = {52, 152, 219}, extent = {{-150, 125}, {150, 85}}, textString = "%name"), Text(origin = {-2, -66}, textColor = {52, 152, 219}, extent = {{-120, -6}, {120, -36}}, textString = "A=%A\nL=%length")}),
    Documentation(info = "<html><head></head><body><p>One-dimensional heat conductor model for solid polycrystalline indium. Thermal conductivity <code>k(T)</code> is piecewise-linear interpolation of tabulated recommended values from 0 K to the tabulated melting point at 429.784 K, converted from the source units W/(cm.K) to W/(m.K).</p>
      <h4>Model</h4>
      <p>The conductivity is evaluated at the average temperature <code>T_avg = (port_a.T + port_b.T)/2</code>, clamped to the tabulated range, and heat flow uses the lumped Fourier law:</p>
      <p style=\"margin-left: 20px;\"><code>Q_flow = (k(T_avg) * A / length) * (port_a.T - port_b.T)</code></p>
      <p>Because <code>k</code> is evaluated at one mean temperature rather than integrated along the bar, heat flow over a span that crosses the steep low-temperature region differs from the exact homogeneous-bar result <code>Q = (A/length)*integral(k dT)</code>.</p>
      <h4>Connectors and key parameters</h4>
      <p><code>port_a</code> and <code>port_b</code> are the two thermal ports of this storage-free element, and positive <code>Q_flow</code> enters <code>port_a</code>. <code>length</code> and <code>A</code> set the conduction path geometry and must be positive. <code>T_avg</code>, <code>deltaT</code>, <code>k_ind</code>, and <code>G</code> report the evaluated mean temperature, port temperature difference, conductivity, and conductance <code>k*A/length</code>.</p>
      <h4>Validity range</h4>
      <p>The table covers the solid phase only over <b>[0 K, 429.784 K]</b>, where 429.784 K is the tabulated melting point. Outside that interval the model issues a warning and clamps the evaluation temperature to the nearest tabulated limit, so values held above the melting point are not liquid-phase properties. At 0 K the tabulated conductivity is zero and the element carries no heat flow.</p>
      <h4>References</h4>
      <ul>
        <li>Reference: C. Y. Ho, R. W. Powell, and P. E. Liley, <i>Thermal Conductivity of the Elements</i>, Journal of Physical and Chemical Reference Data, 1(2), 279-421 (1972). DOI: <a href=\"https://doi.org/10.1063/1.3253100\">10.1063/1.3253100</a>. Polycrystalline solid-indium table, converted from W/(cm.K) to W/(m.K).</li>
      </ul>
      <h4>See also</h4>
      <ul>
        <li><a href=\"modelica://CryogenicHeatExchange.Indium_Heat_Capacitor\">Indium_Heat_Capacitor</a> for indium thermal mass with temperature-dependent specific heat.</li>
      </ul>
    </body></html>"));
end Indium_Conductor;
