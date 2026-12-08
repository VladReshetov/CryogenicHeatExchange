// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model SegmentConductor
  "1D Fourier conduction segment with constant thermal conductivity"

  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;

  // Use the standard 1D heat-transfer interface (provides port_a, port_b, dT, Q_flow)
  extends Element1D;

  // Parameters
  parameter SI.Length L(min = 0, displayUnit = "mm") "Segment length (mm)";
  parameter SI.Area A(min = 0, displayUnit = "mm2") "Cross-sectional area (mm2)";
  parameter SI.ThermalConductivity k(min = 0) "Thermal conductivity (W/(m.K))";

  // Diagnostics
  SI.ThermalConductance G "Thermal conductance (W/K)";

equation
  // Basic parameter validity checks (fail-fast)
  assert(noEvent(L > 0), "SegmentConductor: parameter L must be > 0.");
  assert(noEvent(A > 0), "SegmentConductor: parameter A must be > 0.");
  assert(noEvent(k > 0), "SegmentConductor: parameter k must be > 0.");

  // Conductance definition (1-D Fourier conduction)
  //   G = k*A/L
  //   Q_flow = G*(T_a - T_b)
  G = k * A / L;
  Q_flow = G * dT;

  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {
        Rectangle(lineColor = {60, 60, 60}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20),
        Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}},
            color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
        Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}},
            color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
        Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}},
            color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
        Text(lineColor = {0, 0, 255}, extent = {{-150, 125}, {150, 85}}, textString = "%name"),
        Text(origin = {-2, -66}, extent = {{-120, -6}, {120, -36}}, textString = "A=%A\nL=%L")}),
    Documentation(info = "<html>
      <p>
        Local conduction segment implementing 1-D Fourier heat conduction with constant
        thermal conductivity:
      </p>
      <pre>
G = k*A/L
Q_flow = G*(T_a - T_b)
      </pre>
      <p>
        This model is used by nodal/discretized conductors to keep those assemblies
        self-contained.
      </p>
    </html>"));

end SegmentConductor;
