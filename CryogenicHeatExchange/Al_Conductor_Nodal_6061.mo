// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;
model Al_Conductor_Nodal_6061
  import Modelica.Units.SI;

  // Parameters
  parameter SI.Length width(min = 0, displayUnit = "mm") "Conductor width used to compute lumped nodal mass (mm)";
  parameter SI.Length length(min = 0, displayUnit = "mm") "Total conductor length (mm)";
  parameter SI.Length thickness(min = 0, displayUnit = "mm") "Conductor thickness used to compute lumped nodal mass (mm)";
  parameter Integer n(min = 2) = 10 "Number of lumped thermal sections (nodes) along the length";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature for all nodal states (K)";

  // Public Variables (accessible for initialization / plotting)
  SI.Temperature T_node[n] "Nodal temperatures (K)";

  // Ports
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b annotation(
      Placement(visible = true, transformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0),
      iconTransformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a annotation(
      Placement(visible = true, transformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0),
      iconTransformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

protected
  // Discretization parameters
  //
  // The conductor is discretized into n thermal nodes. The nominal node spacing is:
  //   dx = length / n
  //
  // Using two boundary "half-cells" of length dx/2, the total modeled length is:
  //   dx/2 + (n-1)*dx + dx/2 = n*dx = length
  parameter SI.Length dx = length / n "Nominal segment length between nodes (m)";

  // Geometry / material constants (used for lumped capacitance only)
  //
  // Note: The conduction element model (Al_Conductor_6061) may use its own geometry parameters.
  // This model uses width/thickness only for the nodal lumped mass (heat capacity).
  parameter SI.Area cross_section_area = width * thickness "Geometric cross-sectional area used for nodal mass (m2)";
  parameter SI.Density rho = 2700 "Approx. density of Aluminum 6061 (kg/m3)";
  parameter SI.Volume volume_total = cross_section_area * length "Total conductor volume used for nodal mass (m3)";

  // Lumped mass per node
  //
  // - Total mass = rho * volume_total
  // - Distribute evenly across n nodes
  parameter SI.Mass dm = rho * volume_total / n "Lumped mass assigned to each thermal node (kg)";

  // Components
  //
  // Thermal conduction elements:
  // - Two half-length elements on the ends (dx/2) represent boundary half-cells
  // - n-1 full-length elements (dx) connect the internal nodal junctions
  //
  // Important configuration note:
  //   Do not pass modifiers that are not declared by Al_Conductor_6061. In particular, the
  //   parameters width/thickness are intentionally NOT forwarded to Al_Conductor_6061 here.
  CryogenicHeatExchange.Al_Conductor_6061 al_conductor_middle[n - 1](
    each length = dx,
    each A = cross_section_area);

  CryogenicHeatExchange.Al_Conductor_6061 al_conductor_left(
    length = dx / 2,
    A = cross_section_area) annotation(
      Placement(visible = true, transformation(origin = {40.3608, 12.8523}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

  CryogenicHeatExchange.Al_Conductor_6061 al_conductor_right(
    length = dx / 2,
    A = cross_section_area) annotation(
      Placement(visible = true, transformation(origin = {40.1353, -27.7339}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

  // Nodal heat capacitances (one per node)
  //
  // These provide the dynamic thermal states. All nodes are initialized to initial_temperature.
  CryogenicHeatExchange.Al_Heat_Capacitor_6061 al_heat_capacitor[n](
    each mass = dm,
    each initial_temperature = initial_temperature,
    each T(start = initial_temperature));

equation
  // Parameter validity checks (evaluated during initialization)
  assert(noEvent(width > 0), "Parameter width must be > 0.");
  assert(noEvent(thickness > 0), "Parameter thickness must be > 0.");
  assert(noEvent(length > 0), "Parameter length must be > 0.");
  assert(noEvent(n >= 2), "Parameter n must be >= 2.");
  assert(noEvent(dx > 0), "Computed dx must be > 0. Check length and n.");
  assert(noEvent(cross_section_area > 0), "Computed cross_section_area must be > 0. Check width and thickness.");
  assert(noEvent(volume_total > 0), "Computed volume_total must be > 0. Check width, length, and thickness.");
  assert(noEvent(dm > 0), "Computed dm must be > 0. Check geometry and n.");

  // Expose nodal temperatures for plotting/diagnostics
  T_node = al_heat_capacitor.T;

  // Boundary connections
  connect(port_b, al_conductor_left.port_a);
  connect(al_conductor_right.port_b, port_a);

  // Conduction chain topology
  //
  // Left boundary half-cell -> first full segment junction (Node 1)
  connect(al_conductor_left.port_b, al_conductor_middle[1].port_a);

  // Internal full-length segments in series
  for i in 1:n - 2 loop
    connect(al_conductor_middle[i].port_b, al_conductor_middle[i + 1].port_a);
  end for;

  // Last full segment -> right boundary half-cell junction (Node n)
  connect(al_conductor_middle[n - 1].port_b, al_conductor_right.port_a);

  // Attach nodal heat capacities at nodal junctions
  //
  // Node definition used here:
  // - Node i (i = 1..n-1) is located at the "a-side" of full segment i
  // - Node n is located at the junction between the last full segment and the right half-cell
  for i in 1:n - 1 loop
    connect(al_heat_capacitor[i].port, al_conductor_middle[i].port_a);
  end for;
  connect(al_heat_capacitor[n].port, al_conductor_right.port_a);

  annotation(
    experiment(StartTime = 0.0, StopTime = 10000.0, Tolerance = 1e-006),
    Diagram,
    Icon(
      coordinateSystem(initialScale = 0.1),
      graphics = {
        Rectangle(lineColor = {52, 152, 219}, fillColor = {200, 200, 200}, lineThickness = 3, borderPattern = BorderPattern.Raised, extent = {{-100, -100}, {100, 100}}, radius = 20),
        Text(origin = {-2.61, -13.51}, textColor = {0, 0, 255}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "%name", textStyle = {TextStyle.Bold}),
        Text(origin = {0, -50}, extent = {{-115, 25}, {113, 0}}, textString = "length=%length"),
        Text(origin = {0, -70}, extent = {{-115, 0}, {113, -25}}, textString = "width=%width"),
        Text(origin = {0, -90}, extent = {{-115, -25}, {113, -50}}, textString = "thickness=%thickness"),
        Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
        Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
        Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6),
        Ellipse(origin = {-41, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {-5, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {31, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {-41, 1}, lineColor = {0, 0, 255}, fillColor = {0,  0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {-41, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {-5, -1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {-5, -25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {31, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}),
        Ellipse(origin = {31, 1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}})
      }),
    Documentation(info = "<html>
      <p>This model represents transient one-dimensional heat conduction through an Aluminum 6061-T6 bar using a chain of thermal storage nodes. It resolves the axial temperature distribution and thermal lag that a single lumped mass cannot represent.</p>
      <h4>Model</h4>
      <p>The bar is divided into <code>n</code> equal control volumes of length <code>dx = length / n</code> and cross-sectional area <code>cross_section_area = width * thickness</code>. Node <code>i</code> represents the temperature at the center of control volume <code>i</code>, at <code>x_i = (i - 0.5) * dx</code> from the left boundary. Each node has the same full control-volume mass <code>dm = rho * cross_section_area * dx</code>, so the total mass <code>rho * cross_section_area * length</code> is independent of <code>n</code>. Each node uses <code>Al_Heat_Capacitor_6061</code>, with energy balance <code>dm * Cp(T_node[i]) * der(T_node[i]) = Q_left[i] + Q_right[i]</code> for heat flows into the node.</p>
      <p>The path contains <code>n - 1</code> interior conductor segments of length <code>dx</code> and two boundary segments of length <code>dx / 2</code>. The boundary links connect the end faces to the first and last node centers and represent conduction distances, not half-mass end nodes. Each link uses <code>Al_Conductor_6061</code>, which evaluates conductivity at the mean of its port temperatures. The sum of all link lengths is <code>dx / 2 + (n - 1) * dx + dx / 2 = length</code>. The assembly is a one-dimensional, cell-centered finite-volume approximation with uniform cross section and constant density; it neglects lateral heat transfer and assumes each cross section has a uniform temperature.</p>
      <p>Increasing <code>n</code> refines the axial temperature resolution without changing total mass, while adding thermal states and shorter diffusion time scales that can increase computational cost and numerical stiffness. Check convergence of the quantities of interest when selecting the discretization.</p>
      <h4>Connectors and key parameters</h4>
      <p><code>port_b</code> is the left end face and <code>port_a</code> is the right end face. Their temperatures are boundary values connected to the end nodes through half-length links and need not equal the end-node temperatures. Positive heat flow at either port is into this model; the sum of the port heat flows equals the energy storage rate in the nodes. <code>length</code>, <code>width</code>, and <code>thickness</code> define the bar geometry; <code>n</code> is the number of storage nodes; and <code>initial_temperature</code> initializes each nodal heat-capacity state. <code>T_node[1:n]</code> exposes temperatures from left to right.</p>
      <h4>Validity range</h4>
      <p>The conductor uses its 1–300 K equation range by default, warns outside the configured bounds, and clamps conductivity evaluation to the nearest endpoint; the NIST data range is 4–300 K. The heat-capacity evaluation defaults to 4–300 K, warns outside its configured bounds, and clamps evaluation to the nearest endpoint. The nodal model does not clamp the physical node or boundary temperatures.</p>
      <h4>References</h4>
      <ul>
        <li>Reference: National Institute of Standards and Technology, Cryogenics Technologies Group, <i>Material Properties: 6061-T6 Aluminum</i>, thermal-conductivity fit.</li>
        <li>Reference: National Institute of Standards and Technology, Cryogenics Technologies Group, <i>Material Properties: 6061-T6 Aluminum</i>, specific-heat fit.</li>
      </ul>
      <h4>See also</h4>
      <ul>
        <li><a href=\"modelica://CryogenicHeatExchange.Al_Conductor_6061\">Aluminum 6061-T6 conductor</a></li>
        <li><a href=\"modelica://CryogenicHeatExchange.Al_Heat_Capacitor_6061\">Aluminum 6061-T6 heat capacitor</a></li>
        <li><a href=\"modelica://CryogenicHeatExchange.Al_Conductor_Nodal_6061_Apiezon\">Aluminum 6061-T6 conductor with Apiezon N interfaces</a></li>
      </ul>
    </html>"));
end Al_Conductor_Nodal_6061;
