within CryogenicHeatExchange;

model Cu_Straps_Nodal
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  //--------------------------------------------------------------------------
  // Parameters
  //--------------------------------------------------------------------------
  parameter SI.Length width(min = Modelica.Constants.eps, displayUnit = "mm") "Strap width (mm)";
  parameter SI.Length length(min = Modelica.Constants.eps, displayUnit = "mm") "Total strap length (mm)";
  parameter SI.Length thickness(min = Modelica.Constants.eps, displayUnit = "mm") "Strap thickness (mm)";
  parameter Integer n(min = 2) = 10 "Number of discrete thermal nodes (>= 2)";
  parameter Integer RRR(min = 50, max = 500) = 150
    "Copper residual resistivity ratio (supported values: 50, 100, 150, 300, 500)"
    annotation(choices(choice = 50, choice = 100, choice = 150, choice = 300, choice = 500));
  parameter Boolean useApiezonN = true "Include Apiezon N interface layers at both ends";
  // Contact/interface (grease) geometry at each end
  parameter SI.Area contact_area_port_A(min = Modelica.Constants.eps, displayUnit = "mm2") = 0.1 "Greased contact area at port_a interface (m2)";
  parameter SI.Area contact_area_port_B(min = Modelica.Constants.eps, displayUnit = "mm2") = 0.1 "Greased contact area at port_b interface (m2)";
  parameter SI.Length interface_layer_thickness(min = Modelica.Constants.eps, displayUnit = "mm") = 7e-6 "Thickness of Apiezon N contact grease layer (m)";
  // Initialization
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature for all nodes (K)";
  parameter Boolean initializeTemperature = true "Initialize all nodal temperatures; false leaves initialization to the surrounding system";
  //--------------------------------------------------------------------------
  // Ports
  //--------------------------------------------------------------------------
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b annotation(
    Placement(transformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}), iconTransformation(origin = {-112, 0}, extent = {{-12, -12}, {12, 12}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a annotation(
    Placement(transformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}), iconTransformation(origin = {112, 0}, extent = {{-12, -12}, {12, 12}})));
protected
  //--------------------------------------------------------------------------
  // Derived parameters (discretization)
  //--------------------------------------------------------------------------
  parameter SI.Density rho_cu = 8940 "Copper density (kg/m3) (typical)";
  parameter SI.Mass dm = rho_cu*width*length*thickness/n "Lumped mass per thermal node (kg)";
  parameter SI.Length dx = if useApiezonN then length/(n - 1) else length/n "Section length between nodes (m)";
  //--------------------------------------------------------------------------
  // Components
  //--------------------------------------------------------------------------
  CryogenicHeatExchange.ApiezonN_Heat_Conductor apiezonn_heat_conductorA(area = contact_area_port_A, thickness = interface_layer_thickness, T_avg(start = initial_temperature)) if useApiezonN annotation(
    Placement(visible = true, transformation(origin = {42, -54}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  CryogenicHeatExchange.ApiezonN_Heat_Conductor apiezonn_heat_conductorB(area = contact_area_port_B, thickness = interface_layer_thickness, T_avg(start = initial_temperature)) if useApiezonN annotation(
    Placement(visible = true, transformation(origin = {-42, 54}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  CryogenicHeatExchange.Cu_Straps cu_straps_left(width = width, length = dx/2, thickness = thickness, RRR = RRR) if not useApiezonN;
  CryogenicHeatExchange.Cu_Straps cu_straps_right(width = width, length = dx/2, thickness = thickness, RRR = RRR) if not useApiezonN;
  CryogenicHeatExchange.Cu_Straps cu_straps_segment[n - 1](each width = width, each length = dx, each thickness = thickness, each RRR = RRR, each T_avg(start = initial_temperature));
  CryogenicHeatExchange.Cu_Heat_Capacitor cu_heat_capacitor_node[n](each mass = dm, each initial_temperature = initial_temperature, each initializeTemperature = false, each T(start = initial_temperature, fixed = false));
initial equation
//--------------------------------------------------------------------------
// Initialization (deterministic)
//--------------------------------------------------------------------------
// Provide explicit initial conditions for all nodal temperatures to improve
// robustness across tools and to avoid singular initial systems.
  if initializeTemperature then
    for i in 1:n loop
      cu_heat_capacitor_node[i].T = initial_temperature;
    end for;
  end if;
equation
//--------------------------------------------------------------------------
// Robustness / parameter validation
//--------------------------------------------------------------------------
  assert(width > 0, "Cu_Straps_Nodal: width must be > 0.");
  assert(length > 0, "Cu_Straps_Nodal: length must be > 0.");
  assert(thickness > 0, "Cu_Straps_Nodal: thickness must be > 0.");
  assert(n >= 2, "Cu_Straps_Nodal: n must be >= 2.");
  assert(contact_area_port_A > 0, "Cu_Straps_Nodal: contact_area_port_A must be > 0.");
  assert(contact_area_port_B > 0, "Cu_Straps_Nodal: contact_area_port_B must be > 0.");
  assert(interface_layer_thickness > 0, "Cu_Straps_Nodal: interface_layer_thickness must be > 0.");
  assert(RRR == 50 or RRR == 100 or RRR == 150 or RRR == 300 or RRR == 500,
    "Cu_Straps_Nodal: RRR must be one of 50, 100, 150, 300, or 500.");
//--------------------------------------------------------------------------
// Connectivity / discretization topology
//--------------------------------------------------------------------------
// Thermal network has optional Apiezon N layers at the external ports.
  if useApiezonN then
    for i in 1:n - 1 loop
      connect(cu_heat_capacitor_node[i].port, cu_straps_segment[i].port_a);
      connect(cu_straps_segment[i].port_b, cu_heat_capacitor_node[i + 1].port);
    end for;
    connect(port_b, apiezonn_heat_conductorB.port_a);
    connect(apiezonn_heat_conductorB.port_b, cu_heat_capacitor_node[1].port);
    connect(cu_heat_capacitor_node[n].port, apiezonn_heat_conductorA.port_a);
    connect(apiezonn_heat_conductorA.port_b, port_a);
  else
    for i in 1:n - 2 loop
      connect(cu_straps_segment[i].port_b, cu_straps_segment[i + 1].port_a);
      connect(cu_heat_capacitor_node[i].port, cu_straps_segment[i].port_a);
    end for;
    connect(port_b, cu_straps_left.port_a);
    connect(port_a, cu_straps_right.port_b);
    connect(cu_straps_left.port_b, cu_straps_segment[1].port_a);
    connect(cu_straps_segment[n - 1].port_b, cu_straps_right.port_a);
    connect(cu_heat_capacitor_node[n - 1].port, cu_straps_segment[n - 1].port_a);
    connect(cu_heat_capacitor_node[n].port, cu_straps_right.port_a);
  end if;
  annotation(
    experiment(StartTime = 0.0, StopTime = 10000.0, Tolerance = 1e-6),
    Diagram,
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {230, 150, 51}, lineThickness = 3, borderPattern = BorderPattern.Raised, extent = {{-100, -100}, {100, 100}}, radius = 20), Text(origin = {-2.61, -13.51}, textColor = {0, 0, 255}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "%name", textStyle = {TextStyle.Bold}), Text(origin = {0, -54}, extent = {{-115, 25}, {113, 0}}, textString = "L=%length"), Text(origin = {0, -62}, extent = {{-115, 0}, {113, -25}}, textString = "W=%width"), Text(origin = {0, -90}, extent = {{-115, -25}, {113, -50}}, textString = "thickness=%thickness"), Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Ellipse(origin = {-41, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, 1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}})}),
     Documentation(info = "<html>
        <p>This model represents transient heat conduction through a copper strap as a one-dimensional chain of copper thermal-storage nodes with selectable Apiezon N end interfaces. Use it when temperature variation and thermal lag along the strap matter, rather than approximating the strap as one thermal mass or a storage-free conductor.</p>
        <h4>Model</h4>
        <p>Each of the <code>n</code> nodes is assigned the same mass <code>dm = rho_cu * width * length * thickness / n</code> and uses temperature-dependent copper specific heat, so its energy balance is <code>dm * Cp(T_i) * der(T_i) = Q_left[i] + Q_right[i]</code>, with heat flows positive into the node. Copper link conductivity is temperature-dependent and selected by <code>RRR</code>.</p>
        <p>With <code>useApiezonN=true</code>, the <code>n</code> nodes are joined by <code>n - 1</code> copper segments of length <code>dx = length / (n - 1)</code>; the first and last copper nodes connect to the external ports through Apiezon N conductors. This mode places the copper nodes at the endpoints and intervening junctions of the segmented copper path. The equal nodal masses sum to the specified total copper mass; the model does not assign half-mass end nodes.</p>
        <p>With <code>useApiezonN=false</code>, the path uses <code>dx = length / n</code>, <code>n - 1</code> interior copper segments of length <code>dx</code>, and two copper boundary links of length <code>dx / 2</code>. The node centers are at <code>x_i = (i - 0.5) * dx</code>; all nodes, including the end nodes, retain the same full control-volume mass. The boundary links represent conduction distances rather than half-mass end sections. Increasing <code>n</code> increases axial resolution and state count, with shorter diffusion time scales that may increase numerical stiffness; check convergence for transient quantities of interest.</p>
        <p>Both configurations assume uniform strap cross section and density and neglect lateral heat transfer. The optional interface links add contact resistance but have no heat capacity.</p>
        <h4>Connectors and key parameters</h4>
        <p><code>port_b</code> is the left end and <code>port_a</code> the right end. Positive heat flow at either connector enters the model, and the sum of port heat flows equals the rate of energy stored in the copper nodes because the links are storage-free. <code>width</code>, <code>length</code>, and <code>thickness</code> define the strap geometry; <code>n</code> sets the number of thermal nodes; <code>RRR</code> selects the copper conductivity fit; and <code>useApiezonN</code> selects the end-link arrangement. In the grease-enabled mode, contact areas and <code>interface_layer_thickness</code> configure the two interfaces. <code>initial_temperature</code> provides the initial node temperature, while <code>initializeTemperature</code> controls whether it is prescribed during initialization. Nodal temperatures are internal states and are not exposed as a public array in this model.</p>
       <h4>Validity range</h4>
       <p>The copper conductivity and specific-heat models use their correlations over 4–300 K, warn outside the configured ranges, and clamp evaluation temperatures to the nearest bound. When enabled, the Apiezon N conductor uses its 4.00–293.16 K conductivity interval and warns and holds endpoint values outside it. Endpoint holding does not extend the source-data validity.</p>
       <h4>Accuracy</h4>
       <p>The NIST source reports copper conductivity fit errors of 1–2% depending on RRR, and specific-heat fit errors of 10% below 15 K and 5% from 15 K through 300 K. No fit-error bound is specified here for the Apiezon N interface correlation.</p>
       <h4>References</h4>
       <ul>
         <li>Reference: National Institute of Standards and Technology, Cryogenics Technologies Group, <i>Material Properties: OFHC Copper (UNS C10100/C10200)</i>, conductivity and specific-heat correlations.</li>
         <li>Reference: M and I Materials Ltd., <i>Apiezon N Vacuum Greases Properties Table</i>, conductivity data used by the optional grease conductors.</li>
       </ul>
       <h4>See also</h4>
       <ul>
         <li><a href=\"modelica://CryogenicHeatExchange.Cu_Straps\">Copper strap conductor</a></li>
         <li><a href=\"modelica://CryogenicHeatExchange.Cu_Heat_Capacitor\">Copper heat capacitor</a></li>
         <li><a href=\"modelica://CryogenicHeatExchange.ApiezonN_Heat_Conductor\">Apiezon N interface conductor</a></li>
       </ul>
     </html>"));
end Cu_Straps_Nodal;
