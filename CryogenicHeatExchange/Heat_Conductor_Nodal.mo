// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model Heat_Conductor_Nodal "One-dimensional transient thermal conductor discretized into uniform nodal sections"

  import Modelica.Units.SI;

  // --- Geometry ---
  parameter SI.Area   cross_section_area(displayUnit = "mm2") "Cross-sectional area normal to the heat-flow direction" annotation(Dialog(tab = "General", group = "Component"));
  parameter SI.Length length(displayUnit = "mm")              "Total length along the heat-flow direction" annotation(Dialog(tab = "General", group = "Component"));
  parameter Integer   n(min = 2) = 10                          "Number of nodal sections" annotation(Dialog(tab = "General", group = "Component"));

  // --- Initial conditions ---
  parameter SI.Temperature initial_temperature = 293.15
    "Uniform initial nodal temperature" annotation(Dialog(tab = "General", group = "Initialization"));
  parameter Boolean initializeTemperature = true "Fix each nodal temperature to initial_temperature during initialization" annotation(Dialog(tab = "General", group = "Initialization"));

  // --- Material properties ---
  parameter SI.ThermalConductivity  k   "Constant thermal conductivity" annotation(Dialog(tab = "General", group = "Component"));
  parameter SI.SpecificHeatCapacity Cp  "Constant specific heat capacity" annotation(Dialog(tab = "General", group = "Component"));
  parameter SI.Density              rho "Constant mass density" annotation(Dialog(tab = "General", group = "Component"));

  // --- Ports ---
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a "Heat port at the first end of the conductor"
    annotation(Placement(transformation(extent = {{-110,-10},{-90,10}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b "Heat port at the last end of the conductor"
    annotation(Placement(transformation(extent = {{90,-10},{110,10}})));

  // --- Observable node temperatures ---
  SI.Temperature T[n](each start = initial_temperature)
    "Temperature at each node";

protected
  // --- Derived nodal parameters ---
  parameter SI.Length             dx = length / n
    "Length of each nodal section";
  parameter SI.Mass               dm = rho * cross_section_area * dx
    "Mass assigned to each node";
  parameter SI.ThermalConductance dG = k * cross_section_area / dx
    "Conductance between adjacent nodes";
  parameter SI.HeatCapacity       C  = Cp * dm
    "Heat capacity assigned to each node";

  // --- Boundary half-node conductors (Δx = dx/2 → G = 2·dG) ---
  Modelica.Thermal.HeatTransfer.Components.ThermalConductor conductor_a(G = 2 * dG);
  Modelica.Thermal.HeatTransfer.Components.ThermalConductor conductor_b(G = 2 * dG);

  // --- Interior inter-node conductors ---
  Modelica.Thermal.HeatTransfer.Components.ThermalConductor conductor[n - 1](each G = dG);

  // --- Nodal thermal masses ---
  Modelica.Thermal.HeatTransfer.Components.HeatCapacitor node[n](
    each C = C,
    each T(start = initial_temperature, fixed = initializeTemperature));
public
equation
  assert(n >= 2, "Heat_Conductor_Nodal: n must be >= 2.");
  assert(cross_section_area > 0 and length > 0 and k > 0 and Cp > 0 and rho > 0,
    "Heat_Conductor_Nodal: geometry and material properties must be > 0.");
  // Expose node temperatures for plotting
  for i in 1:n loop
    T[i] = node[i].T;
  end for;

  // Boundary connections
  connect(port_a,             conductor_a.port_a);
  connect(conductor_a.port_b, node[1].port);
  connect(node[n].port,       conductor_b.port_a);
  connect(conductor_b.port_b, port_b);

  // Interior node chain: node[i] ── conductor[i] ── node[i+1]
  for i in 1:n - 1 loop
    connect(node[i].port,        conductor[i].port_a);
    connect(conductor[i].port_b, node[i + 1].port);
  end for;

  annotation(
    experiment(StartTime = 0, StopTime = 10000, Tolerance = 1e-6),
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {255, 255, 0}, lineThickness = 3, borderPattern = BorderPattern.Raised, extent = {{-100, -100}, {100, 100}}, radius = 20), Text(origin = {-2.61, -13.51}, textColor = {0, 0, 255}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "%name", textStyle = {TextStyle.Bold}), Text(origin = {2, -72}, extent = {{-115, 25}, {113, 0}}, textString = "length=%length mm"), Text(origin = {0, -70}, extent = {{-115, 0}, {113, -25}}, textString = "A=%cross_section_area mm2"), Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Ellipse(origin = {-41, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, 1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}})}),
    Diagram(graphics),
     Documentation(info = "<html>
        <p>This model represents transient one-dimensional heat conduction through a uniform bar using a cell-centered chain of thermal-storage nodes and constant material properties. It is intended to resolve axial temperature gradients and transient thermal lag.</p>
        <h4>Model</h4>
        <p>The bar is divided into <code>n</code> equal control volumes of length <code>dx = length / n</code> and cross-sectional area <code>cross_section_area</code>. Node <code>i</code> represents the uniform temperature in its control volume, located at <code>x_i = (i - 0.5) * dx</code>. Each node has mass <code>dm = rho * cross_section_area * dx</code> and heat capacity <code>C = Cp * dm</code>; all nodes, including the end nodes, receive a full control-volume mass. Total mass and heat capacity are therefore independent of <code>n</code>.</p>
        <p>Adjacent nodes are joined by storage-free links with conductance <code>dG = k * cross_section_area / dx</code>. The ports connect to the first and last node through boundary links of half-length <code>dx / 2</code> and conductance <code>2 * dG</code>. These are half-cell conduction distances, not half-mass end cells. The link lengths sum to <code>dx / 2 + (n - 1) * dx + dx / 2 = length</code>. The nodal equations are:</p>
        <pre>
C * der(T[1]) = 2*dG*(port_a.T - T[1]) + dG*(T[2] - T[1])
C * der(T[i]) = dG*(T[i-1] - T[i]) + dG*(T[i+1] - T[i]), i = 2, ..., n-1
C * der(T[n]) = dG*(T[n-1] - T[n]) + 2*dG*(port_b.T - T[n])
        </pre>
        <p>This one-dimensional finite-volume approximation assumes uniform geometry and constant <code>k</code>, <code>Cp</code>, and <code>rho</code>, with a uniform temperature across each cross section; lateral heat transfer is neglected. Increasing <code>n</code> refines the axial temperature distribution without changing total mass or steady-state resistance, but increases the number of states and shortens diffusion time scales, potentially increasing numerical stiffness. Use convergence checks to select a suitable node count.</p>
        <h4>Connectors and key parameters</h4>
        <p><code>port_a</code> is the left end and connects through a boundary half-link to the first node; <code>port_b</code> is the right end and connects through a half-link to the last node. Positive heat flow at either port enters the model, and their sum equals the rate of energy stored in all nodes. <code>cross_section_area</code> and <code>length</code> define the geometry; <code>n</code> sets the number of storage nodes; and <code>k</code>, <code>Cp</code>, and <code>rho</code> are constant properties. <code>initial_temperature</code> provides the initial node temperatures, while <code>initializeTemperature</code> selects whether they are fixed during initialization. The public array <code>T[1:n]</code> exposes nodal temperatures from left to right.</p>
       <h4>See also</h4>
       <ul>
         <li><a href=\"modelica://CryogenicHeatExchange.NodeHeatCapacitor\">Constant-specific-heat node</a></li>
       </ul>
     </html>"));

end Heat_Conductor_Nodal;
