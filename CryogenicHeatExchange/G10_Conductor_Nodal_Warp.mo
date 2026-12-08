// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model G10_Conductor_Nodal_Warp
  "Lumped-parameter nodal G-10CR conductor (warp direction)"

  import Modelica.Units.SI;

  parameter SI.Length length(min = 0, displayUnit = "mm")
    "Total conductor length";
  parameter SI.Area area(min = 0, displayUnit = "mm2")
    "Conductor cross-sectional area";
  parameter Integer n(min = 2) = 10 "Number of sections";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature";

  // Approximate density (used only for nodal mass).
  parameter SI.Density rho = 1850 "Approximate density for G-10CR (kg/m3)";

  SI.Temperature T_node[n] "Nodal temperatures";

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b annotation(
    Placement(visible = true,
      transformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}),
      iconTransformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a annotation(
    Placement(visible = true,
      transformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}),
      iconTransformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}})));

protected
  parameter SI.Length dx = length / n "Nominal segment length";
  parameter SI.Mass dm = rho * area * length / n "Lumped mass per node";

  CryogenicHeatExchange.G10_Conductor_Warp conductor_middle[n - 1](
    each length = dx,
    each A = area,
    each T_avg(start = initial_temperature));

  CryogenicHeatExchange.G10_Conductor_Warp conductor_left(
    length = dx / 2,
    A = area,
    T_avg(start = initial_temperature));

  CryogenicHeatExchange.G10_Conductor_Warp conductor_right(
    length = dx / 2,
    A = area,
    T_avg(start = initial_temperature));

  CryogenicHeatExchange.G10_Heat_Capacitor heat_capacitor[n](
    each mass = dm,
    each initial_temperature = initial_temperature,
    each T(start = initial_temperature));

equation
  assert(noEvent(length > 0), "G10_Conductor_Nodal_Warp: parameter length must be > 0.");
  assert(noEvent(area > 0), "G10_Conductor_Nodal_Warp: parameter area must be > 0.");
  assert(noEvent(n >= 2), "G10_Conductor_Nodal_Warp: parameter n must be >= 2.");
  assert(noEvent(rho > 0), "G10_Conductor_Nodal_Warp: parameter rho must be > 0.");

  T_node = heat_capacitor.T;

  connect(port_b, conductor_left.port_a);
  connect(conductor_right.port_b, port_a);

  connect(conductor_left.port_b, conductor_middle[1].port_a);
  for i in 1:n - 2 loop
    connect(conductor_middle[i].port_b, conductor_middle[i + 1].port_a);
  end for;
  connect(conductor_middle[n - 1].port_b, conductor_right.port_a);

  for i in 1:n - 1 loop
    connect(heat_capacitor[i].port, conductor_middle[i].port_a);
  end for;
  connect(heat_capacitor[n].port, conductor_right.port_a);

  annotation(
    experiment(StartTime = 0.0, StopTime = 10000.0, Tolerance = 1e-006),
    Icon(
      coordinateSystem(initialScale = 0.1),
      graphics = {
        Rectangle(lineColor = {52, 152, 219}, fillColor = {220, 220, 220}, lineThickness = 3, borderPattern = BorderPattern.Raised, extent = {{-100, -100}, {100, 100}}, radius = 20),
        Text(origin = {-2.61, -13.51}, textColor = {0, 102, 0}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "%name", textStyle = {TextStyle.Bold}),
        Text(origin = {0, -50}, extent = {{-115, 25}, {113, 0}}, textString = "length=%length"),
        Text(origin = {0, -70}, extent = {{-115, 0}, {113, -25}}, textString = "A=%area"),
        Text(origin = {0, -90}, extent = {{-115, -25}, {113, -50}}, textString = "n=%n"),
        Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
        Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
        Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
        Ellipse(origin = {-41, 25}, lineColor = {0, 102, 0}, fillColor = {0, 102, 0}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {-5, 25}, lineColor = {0, 102, 0}, fillColor = {0, 102, 0}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {31, 25}, lineColor = {0, 102, 0}, fillColor = {0, 102, 0}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {-41, 1}, lineColor = {0, 102, 0}, fillColor = {0, 102, 0}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {-41, -23}, lineColor = {0, 102, 0}, fillColor = {0, 102, 0}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {-5, -1}, lineColor = {0, 102, 0}, fillColor = {0, 102, 0}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {-5, -25}, lineColor = {0, 102, 0}, fillColor = {0, 102, 0}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {31, -23}, lineColor = {0, 102, 0}, fillColor = {0, 102, 0}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {31, 1}, lineColor = {0, 102, 0}, fillColor = {0, 102, 0}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}})
      }),
    Documentation(info = "<html>
      <p>This model represents transient one-dimensional heat conduction along a G-10CR bar using the warp-direction conductivity correlation and distributed thermal-storage nodes. It resolves axial temperature gradients while assuming uniform temperature across each cross section.</p>
      <h4>Model</h4>
      <p>The bar is divided into <code>n</code> equal control volumes of length <code>dx = length / n</code>. Node <code>i</code> represents the temperature at the center <code>x_i = (i - 0.5) * dx</code> from the left end. Each node has the same full-volume mass <code>dm = rho * area * dx</code>, giving total mass <code>rho * area * length</code> independent of <code>n</code>. The nodes use <code>G10_Heat_Capacitor</code>, with energy balance <code>dm * Cp(T_node[i]) * der(T_node[i]) = Q_left[i] + Q_right[i]</code> for heat flows into the node.</p>
      <p>The conductive path contains <code>n - 1</code> interior segments of length <code>dx</code> and two boundary segments of length <code>dx / 2</code>. The boundary links connect the end faces to the first and last node centers, representing half-cell conduction distances rather than half-mass end nodes. Each link uses <code>G10_Conductor_Warp</code> and evaluates conductivity at the mean of its port temperatures, with <code>Q_flow = k(T_avg) * area / segment_length * (T_a - T_b)</code>. Together the links span <code>dx / 2 + (n - 1) * dx + dx / 2 = length</code>. This is a cell-centered, one-dimensional finite-volume approximation; geometry and density are uniform, lateral heat transfer is omitted, and individual cross sections are treated as isothermal.</p>
      <p>Increasing <code>n</code> refines the axial temperature profile without changing total mass or path length. It adds thermal states and shorter diffusion time scales, which can increase computational cost and numerical stiffness; check convergence of transient temperatures or heat flows when choosing the node count.</p>
      <h4>Connectors and key parameters</h4>
      <p><code>port_b</code> is the left boundary and <code>port_a</code> the right boundary. These boundary temperatures can differ from the end-node temperatures because the half-length conductors lie between each port and its nearest node. Positive heat flow at either connector is into this model; the sum of the port flows equals the rate of energy stored in the nodal masses. <code>length</code> and <code>area</code> define the bar geometry, <code>n</code> sets the node count, <code>rho</code> sets the constant mass-density approximation, and <code>initial_temperature</code> initializes the heat-capacity states. <code>T_node[1:n]</code> exposes temperatures in left-to-right order.</p>
      <h4>Validity range</h4>
      <p>The NIST conductivity data range is 4–300 K; the implemented warp-direction equation and its warning/clamping bounds are 12–300 K. The specific-heat fit is evaluated over 4–300 K. The underlying components warn and clamp their evaluation temperatures outside these limits; clamping does not extend the source-data validity.</p>
      <h4>References</h4>
      <ul>
        <li>Reference: National Institute of Standards and Technology, Cryogenics Technologies Group, <i>Material Properties: G-10 CR</i>, warp-direction thermal-conductivity correlation.</li>
        <li>Reference: National Institute of Standards and Technology, Cryogenics Technologies Group, <i>Material Properties: G-10 CR</i>, specific-heat correlation.</li>
        <li>J. C. Hust, <i>Thermal Conductivity of Glass Fiber/Epoxy Composite Support Bands for Cryogenic Dewars</i>, Phase II, National Bureau of Standards, Boulder (1984).</li>
        <li>G. Child, L. J. Erics, and R. L. Powell, <i>Thermal Conductivity of Solids at Room Temperature and Below</i>, NBS Monograph 131 (1973).</li>
      </ul>
      <h4>See also</h4>
      <ul>
        <li><a href=\"modelica://CryogenicHeatExchange.G10_Conductor_Warp\">G-10CR warp-direction conductor</a></li>
        <li><a href=\"modelica://CryogenicHeatExchange.G10_Heat_Capacitor\">G-10CR heat capacitor</a></li>
        <li><a href=\"modelica://CryogenicHeatExchange.G10_Conductor_Nodal_Normal\">G-10CR normal-direction nodal conductor</a></li>
      </ul>
    </html>")
  );

end G10_Conductor_Nodal_Warp;
