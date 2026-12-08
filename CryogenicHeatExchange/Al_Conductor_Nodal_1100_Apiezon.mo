// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;
model Al_Conductor_Nodal_1100_Apiezon
  import Modelica.Units.SI;

  // ---------------------------------------------------------------------------
  // Parameters
  // ---------------------------------------------------------------------------
  parameter SI.Length width(displayUnit = "mm") "Conductor width (mm)";
  parameter SI.Length thickness(displayUnit = "mm") "Conductor thickness (mm)";
  parameter SI.Length length(displayUnit = "mm") "Total conductor length along the heat-flow direction (mm)";

  parameter Integer n(min = 2) = 10
    "Number of nodal sections (discretization points), must be >= 2";
  parameter SI.Temperature initial_temperature = 293.15
    "Initial temperature used for start values (K)";

  // Material / geometry assumptions for nodal thermal masses
  parameter SI.Density rho_al = 2700
    "Nominal Aluminum density used for lumped mass estimate (kg/m3)";

  // Interface (grease) parameters
  parameter SI.Area contact_area_port_A(displayUnit = "mm2") = 0.1 "Greased contact area at port_a side (mm2)";
  parameter SI.Area contact_area_port_B(displayUnit = "mm2") = 0.1 "Greased contact area at port_b side (mm2)";
  parameter SI.Length interface_layer_thickness(displayUnit = "mm") = 7e-6
    "Thickness of Apiezon N contact grease layer (m)";

  // NOTE:
  // A dedicated Apiezon N material model is not assumed to exist in this package.
  // The interface layers are therefore modeled as thermal conductors with an
  // effective constant conductivity.
  parameter SI.ThermalConductivity k_apiezonN = 0.2
    "Effective thermal conductivity of Apiezon N grease (W/m.K). Adjust to match your data.";

  // Public Variables (accessible for diagnostics)
  SI.Temperature T_node[n](each start = initial_temperature)
    "Diagnostic node temperatures (taken from attached capacitors)";

  // ---------------------------------------------------------------------------
  // Ports
  // ---------------------------------------------------------------------------
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b annotation(
    Placement(visible = true, transformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0),
    iconTransformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a annotation(
    Placement(visible = true, transformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0),
    iconTransformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

protected
  // ---------------------------------------------------------------------------
  // Derived geometry / discretization parameters
  // ---------------------------------------------------------------------------
  // Discretization:
  // - Total length is split into n equal node-lengths dx.
  // - Two half-length aluminum segments (dx/2) are used at the ends.
  // - (n-1) internal aluminum segments of length dx form the nodal chain.
  //
  // Total series length:
  //   dx/2 + (n-1)*dx + dx/2 = n*dx = length
  parameter SI.Length dx = length / n "Nominal node length (m)";
  parameter SI.Area A_cross = width * thickness "Cross-sectional area of aluminum (m2)";
  parameter SI.Mass dm = rho_al * A_cross * dx "Lumped mass per node (kg)";

  // Grease layer conductances (ThermalConductor uses G in W/K)
  parameter SI.ThermalConductance G_apiezonA =
      k_apiezonN * contact_area_port_A / interface_layer_thickness
    "Thermal conductance of grease layer at port_a side (W/K)";
  parameter SI.ThermalConductance G_apiezonB =
      k_apiezonN * contact_area_port_B / interface_layer_thickness
    "Thermal conductance of grease layer at port_b side (W/K)";

  // Grease interface layers (Apiezon N)
  Modelica.Thermal.HeatTransfer.Components.ThermalConductor apiezon_layer_A(G = G_apiezonA) annotation(
    Placement(visible = true, transformation(origin = {40.9449, -64.5669}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

  Modelica.Thermal.HeatTransfer.Components.ThermalConductor apiezon_layer_B(G = G_apiezonB) annotation(
    Placement(visible = true, transformation(origin = {40.4949, 65.0169}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

  // Aluminum conductors (local fallback model)
  Al_Conductor_1100 al_conductor_left(
    width = width,
    length = dx / 2,
    thickness = thickness,
    T_mean(start = initial_temperature)) annotation(
    Placement(visible = true, transformation(origin = {40.3608, 12.8523}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

  Al_Conductor_1100 al_conductor_right(
    width = width,
    length = dx / 2,
    thickness = thickness,
    T_mean(start = initial_temperature)) annotation(
    Placement(visible = true, transformation(origin = {40.1353, -27.7339}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

  // Internal aluminum segments (n-1 segments of length dx)
  Al_Conductor_1100 al_conductor_middle[n - 1](
    each width = width,
    each length = dx,
    each thickness = thickness,
    each T_mean(start = initial_temperature));

  // Nodal heat capacitors (lumped thermal masses) for aluminum 1100
  //
  CryogenicHeatExchange.Al_Heat_Capacitor_1100 al_heat_capacitor1[n](
    each mass = dm,
    each initial_temperature = initial_temperature,
    each port(T(start = initial_temperature)));

equation
  // ---------------------------------------------------------------------------
  // Robustness checks (best-practice assertions)
  // ---------------------------------------------------------------------------
  assert(n >= 2, "Parameter n must be >= 2 to build a nodal chain (n-1 internal segments).");

  assert(noEvent(width > 0 and thickness > 0 and length > 0),
    "Geometry parameters must be > 0 (width, thickness, length).");
  assert(noEvent(dx > 0), "Computed dx must be > 0. Check length and n.");
  assert(noEvent(A_cross > 0), "Computed A_cross must be > 0. Check width and thickness.");

  assert(noEvent(rho_al > 0), "rho_al must be > 0.");
  assert(noEvent(dm > 0), "Computed dm must be > 0. Check rho_al, geometry, and discretization.");

  assert(noEvent(contact_area_port_A > 0 and contact_area_port_B > 0),
    "Contact areas must be > 0 (contact_area_port_A, contact_area_port_B).");
  assert(noEvent(interface_layer_thickness > 0),
    "interface_layer_thickness must be > 0.");
  assert(noEvent(k_apiezonN > 0),
    "k_apiezonN must be > 0.");
  assert(noEvent(G_apiezonA > 0 and G_apiezonB > 0),
    "Computed grease layer conductances must be > 0. Check areas, thickness, and k_apiezonN.");

  // ---------------------------------------------------------------------------
  // Build internal nodal chain
  // ---------------------------------------------------------------------------
  // Connectivity concept:
  // - Internal aluminum segments are connected in series to form a 1D conduction path.
  // - A lumped heat capacity is attached at each node to represent aluminum thermal mass.
  //
  // Node mapping used by this model:
  // - Capacitors 1..(n-2) attach to middle[1..(n-2)].port_a via the loop below.
  // - Capacitor (n-1) attaches to middle[n-1].port_a (explicitly connected below).
  // - Capacitor n attaches to the right-end node (al_conductor_right.port_a).
  // NOTE:
  // There is intentionally no capacitor attached directly to the left-most external
  // boundary; the first capacitor is placed at the first internal node.
  for i in 1:n - 2 loop
    connect(al_conductor_middle[i].port_b, al_conductor_middle[i + 1].port_a);
    connect(al_heat_capacitor1[i].port, al_conductor_middle[i].port_a);
  end for;

  // ---------------------------------------------------------------------------
  // External ports -> grease layers
  // ---------------------------------------------------------------------------
  // Port orientation:
  // - port_b is connected to grease layer B (left side in the icon layout).
  // - port_a is connected to grease layer A (right side in the icon layout).
  connect(port_b, apiezon_layer_B.port_a);
  connect(port_a, apiezon_layer_A.port_b);

  // Grease layers -> aluminum end segments
  connect(apiezon_layer_B.port_b, al_conductor_left.port_a);
  connect(apiezon_layer_A.port_a, al_conductor_right.port_b);

  // Aluminum end segments -> internal conductor chain
  connect(al_conductor_left.port_b, al_conductor_middle[1].port_a);
  connect(al_conductor_middle[n - 1].port_b, al_conductor_right.port_a);

  // Attach remaining capacitors
  connect(al_heat_capacitor1[n - 1].port, al_conductor_middle[n - 1].port_a);
  connect(al_heat_capacitor1[n].port, al_conductor_right.port_a);

  // ---------------------------------------------------------------------------
  // Diagnostics
  // ---------------------------------------------------------------------------
  // Expose node temperatures for plotting and easy inspection.
  for i in 1:n loop
    T_node[i] = al_heat_capacitor1[i].port.T;
  end for;

  annotation(
    experiment(StartTime = 0.0, StopTime = 10000.0, Tolerance = 1e-006),
    Diagram,
    Icon(
      coordinateSystem(initialScale = 0.1),
      graphics = {
        Rectangle(lineColor = {52, 152, 219}, fillColor = {205, 220, 205}, lineThickness = 3, borderPattern = BorderPattern.Raised, extent = {{-100, -100}, {100, 100}}, radius = 20),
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
      <p>This model represents transient one-dimensional heat conduction through an Aluminum 1100 bar with temperature-dependent material properties and configurable Apiezon N interface layers at both ends. Its distributed storage nodes resolve axial temperature gradients and thermal lag while the external ports remain separated from the aluminum by modeled contact layers.</p>
      <h4>Model</h4>
      <p>The aluminum cross-sectional area is <code>A_cross = width * thickness</code>. The bar is divided into <code>n</code> equal control volumes of length <code>dx = length / n</code>, with node <code>i</code> located at <code>x_i = (i - 0.5) * dx</code> from the left aluminum end. Each node has the same full control-volume mass <code>dm = rho_al * A_cross * dx</code>; the total aluminum mass is <code>rho_al * A_cross * length</code>, independent of <code>n</code>. Each node uses the temperature-dependent Aluminum 1100 heat-capacity model and obeys <code>dm * Cp(T_node[i]) * der(T_node[i]) = Q_left[i] + Q_right[i]</code>, where the two heat flows are positive into the node.</p>
      <p>The aluminum path contains <code>n - 1</code> internal conductor segments of length <code>dx</code> and two boundary segments of length <code>dx / 2</code>. The boundary segments connect the end faces to the first and last node centers; these are half-cell conduction distances, not half-mass end nodes. Their Aluminum 1100 conductivity and heat flow are calculated by <code>Al_Conductor_1100</code>. The complete aluminum link length is <code>dx / 2 + (n - 1) * dx + dx / 2 = length</code>. A separate grease link lies outside each aluminum end segment. Each grease link has conductance <code>G_interface = k_apiezonN * contact_area / interface_layer_thickness</code> and no thermal storage.</p>
      <p>The model is a cell-centered, one-dimensional finite-volume approximation. Increasing <code>n</code> refines axial temperature resolution without changing total modeled aluminum mass or length, but adds thermal states and shorter diffusion time scales. The bar is assumed to have uniform cross section and density and uniform temperature across each cross section; lateral heat exchange is omitted. The constant grease conductivity is an effective parameter rather than a temperature-dependent material correlation.</p>
      <h4>Connectors and key parameters</h4>
      <p><code>port_b</code> is the left external end and <code>port_a</code> is the right external end; both connect through their respective grease links and aluminum half-segments before reaching the end nodes. Positive heat flow at either port is into this model. Their sum equals the rate of energy storage across the aluminum nodes, and the individual flows can differ during transients. <code>length</code>, <code>width</code>, and <code>thickness</code> define the aluminum bar; <code>n</code> sets the node count; <code>rho_al</code> sets the constant density used for nodal masses; <code>initial_temperature</code> initializes the nodal capacitors. The two contact areas, <code>interface_layer_thickness</code>, and <code>k_apiezonN</code> determine the end interface conductances. <code>T_node[1:n]</code> exposes node temperatures ordered from left to right.</p>
      <h4>Validity range</h4>
      <p>The Aluminum 1100 conductivity model uses its fit over 4–300 K, warns outside that data range, and holds endpoint values for evaluation beyond it. The heat-capacity model clamps evaluation temperature to 10–400 K and warns when a nodal temperature is outside that interval. These numerical safeguards do not extend the source-data ranges. The grease-link conductivity is constant and has no temperature-dependent validity interval.</p>
      <h4>Accuracy</h4>
      <p>The Aluminum 1100 conductivity source reports a 2% curve-fit error relative to its data. No corresponding fit-error bound is established for the heat-capacity correlation or the effective constant grease conductivity.</p>
      <h4>References</h4>
      <ul>
        <li>Reference: National Institute of Standards and Technology, Cryogenics Technologies Group, <i>Material Properties: 1100 Aluminum</i>, thermal-conductivity correlation.</li>
        <li>Reference: B. J. McBride, S. Gordon, and M. A. Reno, <i>Thermodynamic Data for Fifty Reference Elements</i>, NASA Technical Paper 3287 (1993), and J. E. Jensen et al., <i>Brookhaven National Laboratory Selected Cryogenics Data Handbook</i>, specific-heat data.</li>
      </ul>
      <h4>See also</h4>
      <ul>
        <li><a href=\"modelica://CryogenicHeatExchange.Al_Conductor_1100\">Aluminum 1100 conductor</a></li>
        <li><a href=\"modelica://CryogenicHeatExchange.Al_Heat_Capacitor_1100\">Aluminum 1100 heat capacitor</a></li>
      </ul>
    </html>"));
end Al_Conductor_Nodal_1100_Apiezon;
