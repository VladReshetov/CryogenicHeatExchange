// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model Rad_To_Enclosure
  "Lumped radiation heat transfer from a surface to a large enclosure"

  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;

  extends Element1D;

  // ---------------------------------------------------------------------------
  // Parameters (user-facing)
  // ---------------------------------------------------------------------------

  parameter SI.Area Surface_Area(min = 0, displayUnit = "m2") = 1
    "Radiating surface area A (m2)";

  // Keep historical (misspelled) parameter name for backward compatibility.
  parameter Real Emmisivity(min = 0, max = 1) = 0.07
    "Surface emissivity e (0..1)";

  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------

  SI.Area Gr
    "Effective radiation conductance area (m2), for enclosure case Gr = e*A";

  SI.Temperature T1 = port_a.T "Surface temperature (K)";
  SI.Temperature T2 = port_b.T "Enclosure temperature (K)";

protected
  final parameter Real e = Emmisivity;

equation
  // ---------------------------------------------------------------------------
  // Assertions
  // ---------------------------------------------------------------------------
  assert(noEvent(Surface_Area > 0),
    "Rad_To_Enclosure: Surface_Area must be > 0.");
  assert(noEvent(e > 0 and e <= 1),
    "Rad_To_Enclosure: Emmisivity must be in (0,1].");

  assert(noEvent(T1 >= 0 and T2 >= 0),
    "Rad_To_Enclosure: port temperatures are negative (Kelvin). Check your connections/units.",
    AssertionLevel.warning);

  // ---------------------------------------------------------------------------
  // Radiative exchange model
  // ---------------------------------------------------------------------------
  // Small convex object in a large enclosure:
  //   Gr = e*A
  //   Q = Gr*sigma*(T1^4 - T2^4)
  Gr = e * Surface_Area;
  Q_flow = Gr * Modelica.Constants.sigma * (T1 ^ 4 - T2 ^ 4);

  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {
      Rectangle(lineColor = {90, 90, 90}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20),
      Rectangle(fillColor = {210, 210, 210}, fillPattern = FillPattern.Solid, extent = {{-90, 70}, {-55, -70}}),
      Rectangle(fillColor = {210, 210, 210}, fillPattern = FillPattern.Solid, extent = {{55, 70}, {90, -70}}),
      Line(points = {{-40, 30}, {40, 30}}, color = {191, 0, 0}),
      Line(points = {{-40, 10}, {40, 10}}, color = {191, 0, 0}),
      Line(points = {{-40, -10}, {40, -10}}, color = {191, 0, 0}),
      Line(points = {{-40, -30}, {40, -30}}, color = {191, 0, 0}),
      Text(lineColor = {0, 0, 255}, extent = {{-150, 125}, {150, 85}}, textString = "%name"),
      Text(origin = {-2, -70}, extent = {{-120, -6}, {120, -36}}, textString = "A=%Surface_Area"),
      Text(origin = {-2, -88}, extent = {{-120, -6}, {120, -36}}, textString = "e=%Emmisivity")
    }),
    Documentation(info = "<html>
      <p>
        Lumped radiation heat transfer model from a surface to a large enclosure.
      </p>
      <p style=\"margin-left: 20px;\">
        <code>Q_flow = Gr * sigma * (T1^4 - T2^4)</code>
      </p>
      <p>
        where <code>sigma</code> is the Stefan–Boltzmann constant
        (<code>Modelica.Constants.sigma</code>) and, for a small convex object in a
        large enclosure, <code>Gr = e*A</code>.
      </p>
      <p>
        <b>Note:</b> The original icon text referenced <code>%Emission</code> but the
        parameter is named <code>Emmisivity</code>. This refactor keeps the original
        parameter name for backward compatibility and fixes the icon/documentation.
      </p>
    </html>")
  );

end Rad_To_Enclosure;
