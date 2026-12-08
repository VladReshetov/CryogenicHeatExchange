// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model Rad_Two_Surfaces
  "Lumped radiation heat transfer between two diffuse-gray surfaces"

  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;

  // Standard 1D thermal element interface (ports + Q_flow)
  extends Element1D;

  // ---------------------------------------------------------------------------
  // Parameters (user-facing)
  // ---------------------------------------------------------------------------

  parameter SI.Area Surface_Area_1(min = 0, displayUnit = "m2") = 1
    "Surface area of body 1 (connected to port_a)";

  parameter SI.Area Surface_Area_2(min = 0, displayUnit = "m2") = 1
    "Surface area of body 2 (connected to port_b)";

  // Keep historical (misspelled) parameter names for backward compatibility.
  parameter Real Emmisivity_1(min = 0, max = 1) = 0.07
    "Emissivity of surface 1 (0..1)";

  parameter Real Emmisivity_2(min = 0, max = 1) = 0.07
    "Emissivity of surface 2 (0..1)";

  parameter Real View_Factor_12(min = 0, max = 1) = 0.5
    "View factor from surface 1 to surface 2 (0..1)";

  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------

  SI.Area Gr
    "Effective radiation conductance area (m2) used in Q = Gr*sigma*(T1^4-T2^4)";

  SI.Temperature T1 = port_a.T "Surface 1 temperature (K)";
  SI.Temperature T2 = port_b.T "Surface 2 temperature (K)";

protected
  // Internal aliases with correct spelling (readability only)
  final parameter Real e1 = Emmisivity_1;
  final parameter Real e2 = Emmisivity_2;
  final parameter Real F12 = View_Factor_12;

  Real denom
    "Dimensionless denominator of the radiative resistance network";

equation
  // ---------------------------------------------------------------------------
  // Assertions
  // ---------------------------------------------------------------------------
  assert(noEvent(Surface_Area_1 > 0),
    "Rad_Two_Surfaces: Surface_Area_1 must be > 0.");
  assert(noEvent(Surface_Area_2 > 0),
    "Rad_Two_Surfaces: Surface_Area_2 must be > 0.");
  assert(noEvent(e1 > 0 and e1 <= 1),
    "Rad_Two_Surfaces: Emmisivity_1 must be in (0,1].");
  assert(noEvent(e2 > 0 and e2 <= 1),
    "Rad_Two_Surfaces: Emmisivity_2 must be in (0,1].");
  assert(noEvent(F12 > 0 and F12 <= 1),
    "Rad_Two_Surfaces: View_Factor_12 must be in (0,1].");

  // Temperatures are in Kelvin; warn if negative values appear.
  assert(noEvent(T1 >= 0 and T2 >= 0),
    "Rad_Two_Surfaces: port temperatures are negative (Kelvin). Check your connections/units.",
    AssertionLevel.warning);

  // ---------------------------------------------------------------------------
  // Radiative exchange model
  // ---------------------------------------------------------------------------
  // For two diffuse-gray surfaces with view factor F12, the net heat transfer can
  // be written as:
  //   Q = Gr*sigma*(T1^4 - T2^4)
  // where Gr has units of area (m2) and is computed via the standard radiative
  // resistance network:
  //   Gr = A1 / ( (1-e1)/e1 + 1/F12 + (A1/A2)*(1-e2)/e2 )

  denom = (1 - e1) / e1 + 1 / F12 + (Surface_Area_1 / Surface_Area_2) * (1 - e2) / e2;
  Gr = Surface_Area_1 / denom;

  Q_flow = Gr * Modelica.Constants.sigma * (T1 ^ 4 - T2 ^ 4);

  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {
      Rectangle(lineColor = {90, 90, 90}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20),
      Rectangle(fillColor = {210, 210, 210}, fillPattern = FillPattern.Solid, extent = {{-90, 70}, {-55, -70}}),
      Rectangle(fillColor = {210, 210, 210}, fillPattern = FillPattern.Solid, extent = {{55, 70}, {90, -70}}),
      // stylized radiation lines
      Line(points = {{-40, 30}, {40, 30}}, color = {191, 0, 0}),
      Line(points = {{-40, 10}, {40, 10}}, color = {191, 0, 0}),
      Line(points = {{-40, -10}, {40, -10}}, color = {191, 0, 0}),
      Line(points = {{-40, -30}, {40, -30}}, color = {191, 0, 0}),
      Text(lineColor = {0, 0, 255}, extent = {{-150, 125}, {150, 85}}, textString = "%name"),
      Text(origin = {-45, -78}, extent = {{-120, -6}, {120, -36}}, textString = "A1=%Surface_Area_1"),
      Text(origin = {45, -78}, extent = {{-120, -6}, {120, -36}}, textString = "A2=%Surface_Area_2"),
      Text(origin = {-2, -60}, extent = {{-120, -6}, {120, -36}}, textString = "e1=%Emmisivity_1  e2=%Emmisivity_2"),
      Text(origin = {-2, -86}, extent = {{-120, -6}, {120, -36}}, textString = "F12=%View_Factor_12")
    }),
    Documentation(info = "<html>
      <p>
        Lumped radiation heat transfer model between two diffuse-gray surfaces.
        The net radiative heat flow is computed as:
      </p>
      <p style=\"margin-left: 20px;\">
        <code>Q_flow = Gr * sigma * (T1^4 - T2^4)</code>
      </p>
      <p>
        where <code>sigma</code> is the Stefan–Boltzmann constant
        (<code>Modelica.Constants.sigma</code>) and <code>Gr</code> is an effective
        radiation conductance with units of area (m<sup>2</sup>).
      </p>
      <p>
        For two surfaces with areas <code>A1</code>, <code>A2</code>, emissivities
        <code>e1</code>, <code>e2</code>, and view factor <code>F12</code>, the model
        uses the standard radiative resistance network:
      </p>
      <p style=\"margin-left: 20px;\">
        <code>Gr = A1 / ( (1-e1)/e1 + 1/F12 + (A1/A2)*(1-e2)/e2 )</code>
      </p>
      <p>
        <b>Note:</b> The original implementation contained a naming typo
        (<code>Emission_1</code> vs <code>Emmisivity_1</code>) which prevented compilation.
        This refactor keeps the original parameter names for backward compatibility
        but fixes the internal computation.
      </p>
    </html>")
  );

end Rad_Two_Surfaces;
