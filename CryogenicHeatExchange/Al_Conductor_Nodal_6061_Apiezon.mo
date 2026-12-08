within CryogenicHeatExchange;

model Al_Conductor_Nodal_6061_Apiezon
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  // ---------------------------------------------------------------------------
  // Parameters
  // ---------------------------------------------------------------------------
  parameter SI.Length width(displayUnit = "mm") = 0.01 "Conductor width (mm)";
  parameter SI.Length thickness(displayUnit = "mm") = 0.001 "Conductor thickness (mm)";
  parameter SI.Length length(displayUnit = "mm") = 0.1 "Total conductor length between external ports (mm)";
  parameter Integer n(min = 2) = 10 "Number of nodal sections (lumped thermal masses), n >= 2";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature for all internal states (K)";
  // Apiezon N interface (grease) parameters at each end
  parameter SI.Area contact_area_port_A(displayUnit = "mm2") = width*thickness "Greased contact area at port_a side (mm2)";
  parameter SI.Area contact_area_port_B(displayUnit = "mm2") = width*thickness "Greased contact area at port_b side (mm2)";
  parameter SI.Length interface_layer_thickness(displayUnit = "mm") = 7e-6 "Thickness of Apiezon N contact grease layer (mm)";
  // Grease layer model note:
  // The original version referenced a dedicated Apiezon N conductor model (not available here).
  // To keep this model robust and self-contained, grease layers are modeled using a constant-k layer.
  parameter SI.ThermalConductivity k_interface = 0.2 "Effective thermal conductivity of Apiezon N grease (W/(m.K)); replace with a temperature-dependent model if available";
  // IMPORTANT NOTE (background for robustness across tool/library versions):
  // Some library versions may not provide an Al_Conductor_6061 component with geometry
  // parameters (e.g., width, thickness). This model therefore uses MSL ThermalConductor
  // elements and computes conductances from geometry and a constant effective k.
  //
  // If a validated temperature-dependent aluminum 6061 conductor model is available in your
  // library, you can replace the ThermalConductor elements accordingly, but only modify
  // parameters that actually exist in that class.
  parameter SI.ThermalConductivity k_al_const = 167 "Effective (constant) thermal conductivity of Al 6061 (W/(m.K)); replace with temperature-dependent model if available";
  // ---------------------------------------------------------------------------
  // Ports
  // ---------------------------------------------------------------------------
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b annotation(
    Placement(visible = true, transformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0), iconTransformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a annotation(
    Placement(visible = true, transformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0), iconTransformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  // ---------------------------------------------------------------------------
  // Outputs (for observability / debugging)
  // ---------------------------------------------------------------------------
  SI.Temperature T_node[n] "Temperatures of the internal lumped nodes (K)";
protected
  // ---------------------------------------------------------------------------
  // Discretization and derived parameters
  // ---------------------------------------------------------------------------
  parameter SI.Length dx = length/n "Nominal node-to-node length increment (m)";
  parameter SI.Area A_cs = width*thickness "Cross-sectional area of the aluminum bar (m2)";
  // Nodal mass (uniform density approximation), uniformly distributed.
  // NOTE: If a more accurate density model is required, replace rho_al with a
  // temperature-dependent model and revisit the nodal mass assignment.
  parameter SI.Density rho_al = 2700 "Al 6061 density (kg/m3)";
  parameter SI.Mass dm = rho_al*A_cs*length/n "Mass assigned to each lumped heat capacitor (kg)";
  // Interface layer thermal conductances (grease modeled as constant-k layer).
  // Conductance definition:
  //   G = k * A / L
  // where A is the contact area and L is the grease thickness.
  parameter SI.ThermalConductance G_interface_A = k_interface*contact_area_port_A/interface_layer_thickness "Thermal conductance of Apiezon N interface at port_a side (W/K)";
  parameter SI.ThermalConductance G_interface_B = k_interface*contact_area_port_B/interface_layer_thickness "Thermal conductance of Apiezon N interface at port_b side (W/K)";
  // Aluminum segment thermal conductances (constant-k approximation).
  // End segments are half-length (dx/2). This places the first and last
  // lumped nodes approximately half a cell from the external boundaries.
  parameter SI.ThermalConductance G_al_left = k_al_const*A_cs/(dx/2) "Left half-segment conductance (W/K)";
  parameter SI.ThermalConductance G_al_right = k_al_const*A_cs/(dx/2) "Right half-segment conductance (W/K)";
  parameter SI.ThermalConductance G_al_middle = k_al_const*A_cs/dx "Interior segment conductance (W/K)";
  // ---------------------------------------------------------------------------
  // Components
  // ---------------------------------------------------------------------------
  // Grease/interface conductors (one at each end).
  // These represent the thermal contact resistance between the external ports
  // and the aluminum bar.
  Modelica.Thermal.HeatTransfer.Components.ThermalConductor apiezon_interface_A(G = G_interface_A) annotation(
    Placement(visible = true, transformation(origin = {40.9449, -64.5669}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Components.ThermalConductor apiezon_interface_B(G = G_interface_B) annotation(
    Placement(visible = true, transformation(origin = {40.4949, 65.0169}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  // Aluminum conduction network (constant-k approximation).
  // - al_conductor_left and al_conductor_right represent the half-cells at the ends.
  // - al_conductor_middle[i] represent the (n-1) interior conductors between nodes.
  Modelica.Thermal.HeatTransfer.Components.ThermalConductor al_conductor_left(G = G_al_left) annotation(
    Placement(visible = true, transformation(origin = {40.3608, 12.8523}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Components.ThermalConductor al_conductor_right(G = G_al_right) annotation(
    Placement(visible = true, transformation(origin = {40.1353, -27.7339}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Components.ThermalConductor al_conductor_middle[n - 1](each G = G_al_middle);
  // Nodal thermal capacitances (Al 6061 Cp(T) model), one per node.
  // The state variable is the internal temperature 'T' in each capacitor.
  CryogenicHeatExchange.Al_Heat_Capacitor_6061 al_heat_capacitor1[n](each mass = dm, each initial_temperature = initial_temperature, each T(start = initial_temperature));
equation
// ---------------------------------------------------------------------------
// Parameter sanity checks (robustness)
// ---------------------------------------------------------------------------
  assert(width > 0, "width must be > 0.");
  assert(thickness > 0, "thickness must be > 0.");
  assert(length > 0, "length must be > 0.");
  assert(n >= 2, "n must be >= 2 (at least one internal aluminum segment).");
  assert(A_cs > 0, "Computed cross-sectional area A_cs must be > 0.");
  assert(dx > 0, "Computed discretization length dx must be > 0.");
  assert(contact_area_port_A > 0, "contact_area_port_A must be > 0.");
  assert(contact_area_port_B > 0, "contact_area_port_B must be > 0.");
  assert(interface_layer_thickness > 0, "interface_layer_thickness must be > 0.");
  assert(k_interface > 0, "k_interface must be > 0.");
  assert(k_al_const > 0, "k_al_const must be > 0.");
// ---------------------------------------------------------------------------
// Connectivity overview (left -> right):
//   port_b -> interface_B -> left half Al segment ->
//   chain of middle Al segments -> right half Al segment ->
//   interface_A -> port_a
//
// Nodal junction definition:
//   - Node 1  is the junction at al_conductor_middle[1].port_a
//             (between al_conductor_left.port_b and al_conductor_middle[1].port_a).
//   - Node i  (2..n-1) is the junction at al_conductor_middle[i].port_a
//             (between al_conductor_middle[i-1].port_b and al_conductor_middle[i].port_a).
//   - Node n  is the junction at al_conductor_right.port_a
//             (between al_conductor_middle[n-1].port_b and al_conductor_right.port_a).
//
// Each heat capacitor is connected to its corresponding junction to provide the
// lumped thermal mass (energy storage) at that node.
// ---------------------------------------------------------------------------
// External ports to interface layers
  connect(port_b, apiezon_interface_B.port_b);
  connect(port_a, apiezon_interface_A.port_a);
// Interface layers to aluminum end segments
  connect(apiezon_interface_B.port_a, al_conductor_left.port_a);
  connect(apiezon_interface_A.port_b, al_conductor_right.port_b);
// Aluminum chain connections
  connect(al_conductor_left.port_b, al_conductor_middle[1].port_a);
  for i in 1:n - 2 loop
    connect(al_conductor_middle[i].port_b, al_conductor_middle[i + 1].port_a);
  end for;
  connect(al_conductor_middle[n - 1].port_b, al_conductor_right.port_a);
// Attach nodal heat capacities to nodal junctions
  for i in 1:n - 1 loop
    connect(al_heat_capacitor1[i].port, al_conductor_middle[i].port_a);
  end for;
  connect(al_heat_capacitor1[n].port, al_conductor_right.port_a);
// Output mapping
  for i in 1:n loop
    T_node[i] = al_heat_capacitor1[i].T;
  end for;
  annotation(
    experiment(StartTime = 0.0, StopTime = 10000.0, Tolerance = 1e-6),
    Diagram,
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {205, 220, 205}, lineThickness = 3, borderPattern = BorderPattern.Raised, extent = {{-100, -100}, {100, 100}}, radius = 20), Text(origin = {-2.61, -13.51}, textColor = {0, 0, 255}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "%name", textStyle = {TextStyle.Bold}), Text(origin = {0, -50}, extent = {{-115, 25}, {113, 0}}, textString = "length=%length"), Text(origin = {0, -70}, extent = {{-115, 0}, {113, -25}}, textString = "width=%width"), Text(origin = {0, -90}, extent = {{-115, -25}, {113, -50}}, textString = "thickness=%thickness"), Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Ellipse(origin = {-41, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, 1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}})}),
     Documentation(info = "<html>
        <p>This model represents transient one-dimensional heat conduction through an Aluminum 6061-T6 bar with distributed thermal storage and a modeled Apiezon N contact layer at each external end. It resolves the axial temperature distribution using constant-conductance links and temperature-dependent nodal heat capacity.</p>
        <h4>Model</h4>
        <p>The aluminum cross-sectional area is <code>A_cs = width * thickness</code> and the nominal control-volume length is <code>dx = length / n</code>. Node <code>i</code> represents a control volume centered at <code>x_i = (i - 0.5) * dx</code> along the bar. Each of the <code>n</code> nodes receives the same full-volume mass <code>dm = rho_al * A_cs * dx</code>; total aluminum mass is <code>rho_al * A_cs * length</code>, independent of <code>n</code>. Each node uses the temperature-dependent Aluminum 6061-T6 heat-capacity model and satisfies <code>dm * Cp(T_node[i]) * der(T_node[i]) = Q_left[i] + Q_right[i]</code>, with heat flows positive into the node.</p>
        <p>The aluminum chain has <code>n - 1</code> interior links of length <code>dx</code> and two boundary links of length <code>dx / 2</code>. These boundary links connect the end faces to the end-node centers; they represent conduction distances, not half-mass end nodes. All aluminum links use constant conductivity <code>k_al_const</code>, giving <code>G_al = k_al_const * A_cs / segment_length</code>; the end-link conductance is twice the interior-link conductance. A constant-conductivity grease link is placed in series outside each aluminum end, with <code>G_interface = k_interface * contact_area / interface_layer_thickness</code>. Neither type of link stores heat. The model assumes uniform geometry and density, uniform temperature across each section, and no lateral heat transfer.</p>
        <p>Increasing <code>n</code> improves axial resolution without changing the represented total aluminum mass or bar length. It increases the number of thermal states and introduces shorter diffusion time scales, potentially increasing numerical stiffness; select <code>n</code> by checking convergence of transient results.</p>
        <h4>Connectors and key parameters</h4>
        <p><code>port_b</code> is the left external end and <code>port_a</code> the right external end; each port connects through its grease link and aluminum half-link to the nearest node. The port temperatures are not the nodal state temperatures. Positive heat flow at either connector is into this model, and the sum of the port heat flows equals the total rate of energy storage in the nodes. <code>length</code>, <code>width</code>, and <code>thickness</code> define the aluminum bar; <code>n</code> sets the node count; <code>initial_temperature</code> initializes the nodal capacitors; <code>k_al_const</code> and <code>k_interface</code> set constant conductivities; and contact areas and interface thickness set the grease conductances. <code>T_node[1:n]</code> exposes node temperatures from left to right.</p>
        <h4>Validity range</h4>
        <p>The nodal heat-capacity model clamps Aluminum 6061-T6 specific-heat evaluation to 4–300 K and warns when node temperatures are outside that range. This clamp does not extend the source-data validity. The aluminum and grease conductivities are constant parameters and do not have temperature-dependent validity ranges.</p>
       <h4>References</h4>
       <ul>
         <li>Reference: National Institute of Standards and Technology, Cryogenics Technologies Group, <i>Material Properties: 6061-T6 Aluminum</i>, specific-heat fit.</li>
       </ul>
       <h4>See also</h4>
       <ul>
         <li><a href=\"modelica://CryogenicHeatExchange.Al_Heat_Capacitor_6061\">Aluminum 6061-T6 heat capacitor</a></li>
         <li><a href=\"modelica://CryogenicHeatExchange.Al_Conductor_Nodal_6061\">Aluminum 6061-T6 nodal conductor with temperature-dependent conductivity</a></li>
       </ul>
     </html>"));
end Al_Conductor_Nodal_6061_Apiezon;
