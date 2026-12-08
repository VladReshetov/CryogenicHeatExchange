// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model Rad_Parall_Plates
  "Lumped radiation heat transfer between two infinite parallel plates"

  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;

  // Standard 1D thermal element interface (ports + Q_flow)
  extends Element1D;

  // ---------------------------------------------------------------------------
  // Parameters (user-facing)
  // ---------------------------------------------------------------------------

  parameter SI.Area Surface_Area(min = 0, displayUnit = "m2") = 1
    "Plate area A (m2)";

  // Keep historical (misspelled) names for backward compatibility.
  parameter Real Emmisivity_a(min = 0, max = 1) = 0.07
    "Emissivity of plate a (port_a side)";

  parameter Real Emmisivity_b(min = 0, max = 1) = 0.07
    "Emissivity of plate b (port_b side)";

  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------

  SI.Area Gr
    "Effective radiation conductance area (m2) used in Q = Gr*sigma*(Ta^4-Tb^4)";

  SI.Temperature Ta = port_a.T "Plate a temperature (K)";
  SI.Temperature Tb = port_b.T "Plate b temperature (K)";

protected
  // Internal aliases (readability only)
  final parameter Real ea = Emmisivity_a;
  final parameter Real eb = Emmisivity_b;

  Real denom "Dimensionless denominator for Gr";

equation
  // ---------------------------------------------------------------------------
  // Assertions
  // ---------------------------------------------------------------------------
  assert(noEvent(Surface_Area > 0),
    "Rad_Parall_Plates: Surface_Area must be > 0.");
  assert(noEvent(ea > 0 and ea <= 1),
    "Rad_Parall_Plates: Emmisivity_a must be in (0,1].");
  assert(noEvent(eb > 0 and eb <= 1),
    "Rad_Parall_Plates: Emmisivity_b must be in (0,1].");

  assert(noEvent(Ta >= 0 and Tb >= 0),
    "Rad_Parall_Plates: port temperatures are negative (Kelvin). Check your connections/units.",
    AssertionLevel.warning);

  // ---------------------------------------------------------------------------
  // Radiative exchange model
  // ---------------------------------------------------------------------------
  // Two infinite parallel plates of equal area A:
  //   Gr = A / (1/ea + 1/eb - 1)
  //   Q  = Gr*sigma*(Ta^4 - Tb^4)
  denom = 1 / ea + 1 / eb - 1;
  assert(noEvent(denom > 0),
    "Rad_Parall_Plates: computed denominator must be > 0. denom=" + String(denom));

  Gr = Surface_Area / denom;
  Q_flow = Gr * Modelica.Constants.sigma * (Ta ^ 4 - Tb ^ 4);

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
      Text(origin = {-2, -88}, extent = {{-120, -6}, {120, -36}}, textString = "ea=%Emmisivity_a  eb=%Emmisivity_b")
    }),
    Documentation(info = "<html>
      <p>
        Lumped radiation heat transfer model between two infinite parallel plates.
      </p>
      <p style=\"margin-left: 20px;\">
        <code>Q_flow = Gr * sigma * (Ta^4 - Tb^4)</code>
      </p>
      <p>
        with effective conductance area
      </p>
      <p style=\"margin-left: 20px;\">
        <code>Gr = A / (1/ea + 1/eb - 1)</code>
      </p>
      <p>
        where <code>sigma</code> is the Stefan–Boltzmann constant
        (<code>Modelica.Constants.sigma</code>).
      </p>
    </html>")
  );

end Rad_Parall_Plates;
