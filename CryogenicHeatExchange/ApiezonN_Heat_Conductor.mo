// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model ApiezonN_Heat_Conductor
  "1D heat conductor for Apiezon N grease interface (no thermal mass)"

  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;

  extends Element1D;

  // ---------------------------------------------------------------------------
  // Parameters (user-facing)
  // ---------------------------------------------------------------------------

  parameter SI.Length thickness(min = 0, displayUnit = "mm") = 6e-6
    "Grease layer thickness (m)";

  parameter SI.Area area(min = 0, displayUnit = "m2") = 0.025
    "Contact area (m2)";

  parameter SI.Temperature T_min_valid = 4.00
    "Minimum temperature of the Apiezon N datasheet conductivity interval (K)";
  parameter SI.Temperature T_max_valid = 293.16
    "Maximum temperature of the Apiezon N datasheet conductivity interval (K)";

  parameter SI.Temperature T_poly_min = 4.00
    "Lower bound for k(T) evaluation (K)";

  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------

  SI.Temperature T_avg "Average temperature between ports (K)";
  SI.ThermalConductivity k_apiezonN "Thermal conductivity (W/(m.K))";
  SI.ThermalConductance G "Thermal conductance k*A/thickness (W/K)";

protected
  SI.Temperature T_eval "Evaluation temperature (clamped)";

equation
  T_avg = (port_a.T + port_b.T) / 2;

  assert(noEvent(thickness > 0),
    "ApiezonN_Heat_Conductor: thickness must be > 0.");
  assert(noEvent(area > 0),
    "ApiezonN_Heat_Conductor: area must be > 0.");

  // Warn outside nominal range and clamp to avoid extrapolation.
  assert(noEvent(T_avg >= T_min_valid and T_avg <= T_max_valid),
    "ApiezonN_Heat_Conductor: T_avg (" + String(T_avg) + " K) is outside the valid range [" +
    String(T_min_valid) + ", " + String(T_max_valid) + "] K for this correlation. " +
    "T_eval is clamped.",
    AssertionLevel.warning);

  T_eval = noEvent(
    if T_avg < T_poly_min then
      T_poly_min
    else if T_avg > T_max_valid then
      T_max_valid
    else
      T_avg);

  k_apiezonN = 3.425606e-4 * T_eval + 9.362976e-2;

  G = k_apiezonN * area / thickness;
  Q_flow = G * dT;

  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {
      Rectangle(
        lineColor = {80, 80, 80},
        fillColor = {192, 192, 192},
        fillPattern = FillPattern.Solid,
        lineThickness = 3,
        extent = {{-100, 100}, {100, -100}},
        radius = 20),
      Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}},
           color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
      Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}},
           color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
      Text(lineColor = {0, 0, 255}, extent = {{-150, 125}, {150, 85}}, textString = "%name"),
      Text(origin = {-2, -66}, extent = {{-120, -6}, {120, -36}}, textString = "A=%area\nL=%thickness")
    }),
    Documentation(info = "<html>
      <p>
        Heat conductor model for an Apiezon N grease interface. This model assumes
        negligible thermal mass and computes heat flow via Fourier conduction:
      </p>
      <p style=\"margin-left: 20px;\">
        <code>Q_flow = (k(T_avg) * area / thickness) * (port_a.T - port_b.T)</code>
      </p>
      <p>
        Thermal conductivity is linearly interpolated between the two values provided
        in the manufacturer properties table, at 4.00 K and 293.16 K:
      </p>
      <p style=\"margin-left: 20px;\">
        <code>k(T) = 3.425606e-4*T + 9.362976e-2</code> W/(m.K)
      </p>
      <p>
        Datasheet conductivity interval: <b>4.00 K .. 293.16 K</b>. Outside this interval,
        the model warns and holds the nearest endpoint value as an engineering safeguard;
        this does not imply datasheet validity outside the stated interval. The datasheet
        identifies Apiezon N as 95 wt% petrolatum and 5 wt% performance-enhancing additives
        (CAS 8009-03-8; EC 232-373-2), with dielectric constant 2.3, dissipation factor
        below 0.0001, and breakdown strength 32.3 kV/mm at 0.0254 mm thickness.
      </p>
      <p>
        <b>Source:</b> M and I Materials Ltd.,
        <a href=\"https://www.apiezon.com/products/vacuum-greases/vacuum-greases-properties-table\">Apiezon N Vacuum Greases Properties Table</a>.
      </p>
    </html>"),
    experiment(StartTime = 0.0, StopTime = 1.0, Tolerance = 1e-6)
  );

end ApiezonN_Heat_Conductor;




