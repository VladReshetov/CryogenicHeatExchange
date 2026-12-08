within CryogenicHeatExchange;

model Ti6Al4V_Conductor_Nodal "Lumped-parameter nodal Ti-6Al-4V conductor (n sections)"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  // ---------------------------------------------------------------------------
  // Parameters (user-facing)
  // ---------------------------------------------------------------------------
  parameter SI.Length length(min = 0, displayUnit = "mm") "Total conductor length (distance between ports)";
  parameter SI.Area area(min = 0, displayUnit = "mm2") "Conductor cross-sectional area";
  parameter Integer n(min = 2) = 10 "Number of lumped thermal sections (nodes) along the length";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature for all nodal states";
  // Approximate density (used only to compute the nodal lumped mass).
  // Typical Ti-6Al-4V density: ~4430 kg/m3.
  parameter SI.Density rho = 4430 "Approximate density of Ti-6Al-4V used for nodal mass calculation";
  // ---------------------------------------------------------------------------
  // Public diagnostics
  // ---------------------------------------------------------------------------
  SI.Temperature T_node[n] "Nodal temperatures";
  // ---------------------------------------------------------------------------
  // Ports
  // ---------------------------------------------------------------------------
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b annotation(
    Placement(visible = true, transformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}), iconTransformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a annotation(
    Placement(visible = true, transformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}), iconTransformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}})));
protected
  // ---------------------------------------------------------------------------
  // Discretization parameters
  // ---------------------------------------------------------------------------
  // Nominal segment length.
  // Using two boundary half-cells of dx/2, the total modeled length is:
  //   dx/2 + (n-1)*dx + dx/2 = n*dx = length
  parameter SI.Length dx = length/n "Nominal segment length";
  // Lumped mass per node
  parameter SI.Mass dm = rho*area*length/n "Lumped mass assigned to each node";
  // ---------------------------------------------------------------------------
  // Components
  // ---------------------------------------------------------------------------
  // Conduction elements:
  // - 2 boundary half-cells: dx/2
  // - n-1 interior full cells: dx
  CryogenicHeatExchange.Ti6Al4V_Conductor conductor_middle[n - 1](each length = dx, each A = area, each T_avg(start = initial_temperature));
  CryogenicHeatExchange.Ti6Al4V_Conductor conductor_left(length = dx/2, A = area, T_avg(start = initial_temperature)) annotation(
    Placement(visible = true, transformation(origin = {40.3608, 12.8523}, extent = {{-12, -12}, {12, 12}})));
  CryogenicHeatExchange.Ti6Al4V_Conductor conductor_right(length = dx/2, A = area, T_avg(start = initial_temperature)) annotation(
    Placement(visible = true, transformation(origin = {40.1353, -27.7339}, extent = {{-12, -12}, {12, 12}})));
  // Nodal heat capacities (one per node)
  CryogenicHeatExchange.Ti6Al4V_Heat_Capacitor heat_capacitor[n](each mass = dm, each initial_temperature = initial_temperature, each T(start = initial_temperature));
equation
// Parameter validity checks
  assert(noEvent(length > 0), "Ti6Al4V_Conductor_Nodal: parameter length must be > 0.");
  assert(noEvent(area > 0), "Ti6Al4V_Conductor_Nodal: parameter area must be > 0.");
  assert(noEvent(n >= 2), "Ti6Al4V_Conductor_Nodal: parameter n must be >= 2.");
  assert(noEvent(rho > 0), "Ti6Al4V_Conductor_Nodal: parameter rho must be > 0.");
  assert(noEvent(dx > 0), "Ti6Al4V_Conductor_Nodal: computed dx must be > 0. Check length and n.");
  assert(noEvent(dm > 0), "Ti6Al4V_Conductor_Nodal: computed dm must be > 0. Check geometry and n.");
// Expose nodal temperatures for plotting/diagnostics
  T_node = heat_capacitor.T;
// Boundary connections
  connect(port_b, conductor_left.port_a);
  connect(conductor_right.port_b, port_a);
// Conduction chain topology
  connect(conductor_left.port_b, conductor_middle[1].port_a);
  for i in 1:n - 2 loop
    connect(conductor_middle[i].port_b, conductor_middle[i + 1].port_a);
  end for;
  connect(conductor_middle[n - 1].port_b, conductor_right.port_a);
// Attach nodal heat capacities at nodal junctions
  for i in 1:n - 1 loop
    connect(heat_capacitor[i].port, conductor_middle[i].port_a);
  end for;
  connect(heat_capacitor[n].port, conductor_right.port_a);
  annotation(
    experiment(StartTime = 0.0, StopTime = 10000.0, Tolerance = 1e-006),
    Diagram,
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {220, 220, 220}, lineThickness = 3, borderPattern = BorderPattern.Raised, extent = {{-100, -100}, {100, 100}}, radius = 20), Text(origin = {-2.61, -13.51}, textColor = {86, 34, 147}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "%name", textStyle = {TextStyle.Bold}), Text(origin = {0, -50}, extent = {{-115, 25}, {113, 0}}, textString = "length=%length"), Text(origin = {0, -70}, extent = {{-115, 0}, {113, -25}}, textString = "A=%area"), Text(origin = {0, -90}, extent = {{-115, -25}, {113, -50}}, textString = "n=%n"), Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Ellipse(origin = {-41, 25}, lineColor = {86, 34, 147}, fillColor = {86, 34, 147}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, 25}, lineColor = {86, 34, 147}, fillColor = {86, 34, 147}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 25}, lineColor = {86, 34, 147}, fillColor = {86, 34, 147}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, 1}, lineColor = {86, 34, 147}, fillColor = {86, 34, 147}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, -23}, lineColor = {86, 34, 147}, fillColor = {86, 34, 147}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -1}, lineColor = {86, 34, 147}, fillColor = {86, 34, 147}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -25}, lineColor = {86, 34, 147}, fillColor = {86, 34, 147}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, -23}, lineColor = {86, 34, 147}, fillColor = {86, 34, 147}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 1}, lineColor = {86, 34, 147}, fillColor = {86, 34, 147}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}})}),
    Documentation(info = "<html><p>This model represents transient one-dimensional heat conduction through a Ti-6Al-4V bar using a chain of thermal-storage nodes, temperature-dependent conductivity, and temperature-dependent specific heat. It resolves the axial temperature distribution and thermal lag along the bar.</p>
      <h4>Model</h4>
       <p>The bar is divided into <code>n</code> equal control volumes of length <code>dx = length / n</code>. Node <code>i</code> represents the control-volume-center temperature at <code>x_i = (i - 0.5) * dx</code> from the left boundary. Each node has mass <code>dm = rho * area * dx</code>, giving total mass <code>rho * area * length</code> independent of <code>n</code>. The nodes use <code>Ti6Al4V_Heat_Capacitor</code> and obey <code>dm * Cp(T_i) * der(T_i) = Q_left[i] + Q_right[i]</code>, with heat flows positive into the node.</p>
       <p>The conduction path contains <code>n - 1</code> interior segments of length <code>dx</code> and two boundary segments of length <code>dx / 2</code>. The half-length boundary segments join the end faces to the first and last node centers; they represent conduction distances and do not imply half-mass end nodes. Each link uses <code>Ti6Al4V_Conductor</code>, which evaluates the temperature-dependent conductivity at the mean of its port temperatures. The total link length is <code>dx / 2 + (n - 1) * dx + dx / 2 = length</code>. The approximation assumes uniform area and density, one-dimensional heat flow, and a uniform temperature over each cross section; the links themselves store no heat.</p>
       <p>Increasing <code>n</code> refines axial resolution without changing total mass or length, but adds thermal states and shorter diffusion time scales that can increase computational cost and numerical stiffness. Choose the node count by checking convergence of results of interest.</p>
      <h4>Connectors and key parameters</h4>
       <p><code>port_b</code> is the left boundary and <code>port_a</code> is the right boundary; their temperatures connect to the end nodes through the half-length links. Positive heat flow at either connector enters the model, and the sum of port heat flows equals the rate of energy stored in the nodes. <code>length</code> and <code>area</code> define the bar geometry; <code>n</code> is the number of thermal-storage nodes; <code>rho</code> is the density used to calculate nodal mass; and <code>initial_temperature</code> initializes the nodes. <code>T_node[1:n]</code> exposes temperatures from left to right.</p>
      <h4>Validity range</h4>
      <p>The conductor correlation is evaluated over 4–811 K and the heat-capacity correlation over 21–1900 K. Each underlying model warns and clamps evaluation to its configured interval outside those bounds; the endpoint values are numerical safeguards and do not extend material-data validity.</p>
      <h4>References</h4>
      <ul>
        <li>Reference: O. Umezawa and K. Ishikawa, <i>Electrical and Thermal Conductivities and Magnetization of Some Austenitic Steels, Titanium and Titanium Alloys at Cryogenic Temperatures</i>, <i>Cryogenics</i>, 32(10), 873–880 (1992), thermal conductivity.</li>
        <li>Reference: H. W. Deem, W. D. Wood, and C. F. Lucks, <i>The Relationship Between Electrical and Thermal Conductivities of Titanium Alloys</i>, <i>Transactions of the Metallurgical Society of AIME</i>, 212, 520–523 (1958), thermal conductivity.</li>
        <li>Reference: W. T. Ziegler and J. C. Mullins, Georgia Institute of Technology Final Report, Project A-504 (1961), and A. Cezairliyan, J. L. McClure, and R. Taylor, <i>Journal of Research of the National Bureau of Standards</i> A, 81A(2/3), 251 (1977), specific heat.</li>
      </ul>
      <h4>See also</h4>
      <ul>
        <li><a href=\"modelica://CryogenicHeatExchange.Ti6Al4V_Conductor\">Ti-6Al-4V conductor</a></li>
        <li><a href=\"modelica://CryogenicHeatExchange.Ti6Al4V_Heat_Capacitor\">Ti-6Al-4V heat capacitor</a></li>
      </ul>
       </html>"));
end Ti6Al4V_Conductor_Nodal;
