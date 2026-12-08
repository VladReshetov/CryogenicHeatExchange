// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;
model Al_Conductor_Nodal_1100
  import Modelica.Units.SI;

  // ---------------------------------------------------------------------------
  // Parameters
  // ---------------------------------------------------------------------------
  parameter SI.Length width(min = 0, displayUnit = "mm") "Conductor width (mm)";
  parameter SI.Length length(min = 0, displayUnit = "mm") "Conductor total length (mm)";
  parameter SI.Length thickness(min = 0, displayUnit = "mm") "Conductor thickness (mm)";
  parameter Integer n(min = 2) = 10 "Number of nodal thermal masses along the length (>= 2)";
  parameter SI.Temperature initialTemperature = 293.15 "Initial temperature for all nodal states (K)";

  // Simplified material properties (constant closures).
  // Note: These are intentionally constant to keep the model self-contained and robust.
  parameter SI.Density rho = 2700 "Density of Aluminum 1100 (kg/m3)";
  parameter SI.SpecificHeatCapacity cp_const = 900
    "Specific heat capacity of Aluminum 1100 (constant) (J/(kg.K))";
  parameter SI.ThermalConductivity k_const = 220
    "Thermal conductivity of Aluminum 1100 (constant) (W/(m.K))";

  // ---------------------------------------------------------------------------
  // Outputs (for diagnostics / plotting)
  // ---------------------------------------------------------------------------
  SI.Temperature T_node[n] "Nodal temperatures (K)";

  // ---------------------------------------------------------------------------
  // Ports
  // ---------------------------------------------------------------------------
  // Convention:
  // - port_b is the left boundary
  // - port_a is the right boundary
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b annotation(
    Placement(visible = true, transformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0),
    iconTransformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a annotation(
    Placement(visible = true, transformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0),
    iconTransformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

protected
  // ---------------------------------------------------------------------------
  // Geometry (derived)
  // ---------------------------------------------------------------------------
  parameter SI.Area A = width * thickness "Cross-sectional area (m2)";

  // Spatial discretization:
  // - n nodes represent control-volume centers
  // - node spacing corresponds to dx = length/n
  // - two boundary half-segments of length dx/2 each are used
  parameter SI.Length dx = length / n "Nominal control-volume length (m)";

  // Lumped mass per node (kg); total mass = n*dm = rho*A*length
  parameter SI.Mass dm = rho * A * dx "Mass per node (kg)";

  // ---------------------------------------------------------------------------
  // Internal components
  // ---------------------------------------------------------------------------
  // Interior conductive segments between nodes (full segments of length dx)
  SegmentConductor conductorMiddle[n - 1](
    each L = dx,
    each A = A,
    each k = k_const);

  // Boundary half-segments (dx/2) to represent half control volumes at ends
  SegmentConductor conductorLeft(
    L = dx / 2,
    A = A,
    k = k_const) annotation(
      Placement(visible = true, transformation(origin = {40, 14}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

  SegmentConductor conductorRight(
    L = dx / 2,
    A = A,
    k = k_const) annotation(
      Placement(visible = true, transformation(origin = {40, -28}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));

  // Nodal thermal masses (one per node)
  NodeHeatCapacitor nodeCapacitor[n](
    each mass = dm,
    each cp = cp_const,
    each initial_temperature = initialTemperature,
    each T(start = initialTemperature, fixed = false));

equation
  // ---------------------------------------------------------------------------
  // Assertions (run-time diagnostics for robust parameterization)
  // ---------------------------------------------------------------------------
  assert(noEvent(n >= 2), "Parameter 'n' must be >= 2.");
  assert(noEvent(length > 0), "Parameter 'length' must be > 0.");
  assert(noEvent(width > 0), "Parameter 'width' must be > 0.");
  assert(noEvent(thickness > 0), "Parameter 'thickness' must be > 0.");
  assert(noEvent(rho > 0), "Parameter 'rho' must be > 0.");
  assert(noEvent(cp_const > 0), "Parameter 'cp_const' must be > 0.");
  assert(noEvent(k_const > 0), "Parameter 'k_const' must be > 0.");

  // ---------------------------------------------------------------------------
  // Outputs
  // ---------------------------------------------------------------------------
  for i in 1:n loop
    T_node[i] = nodeCapacitor[i].T;
  end for;

  // ---------------------------------------------------------------------------
  // Thermal network topology
  // ---------------------------------------------------------------------------
  // Topology summary:
  // - Two boundary half-segments: conductorLeft (left), conductorRight (right)
  // - (n-1) interior segments: conductorMiddle[1..n-1]
  // - n nodal capacitors: nodeCapacitor[1..n]
  //
  // Node placement convention:
  // - nodeCapacitor[i] is connected at conductorMiddle[i].port_a for i = 1..n-1
  // - nodeCapacitor[n] is connected at conductorRight.port_a

  // Boundary connections
  connect(port_b, conductorLeft.port_a);
  connect(port_a, conductorRight.port_b);

  // Connect boundary half-segments to the interior chain
  connect(conductorLeft.port_b, conductorMiddle[1].port_a);
  connect(conductorMiddle[n - 1].port_b, conductorRight.port_a);

  // Internal chain connections for middle segments
  for i in 1:n - 2 loop
    connect(conductorMiddle[i].port_b, conductorMiddle[i + 1].port_a);
  end for;

  // Attach nodal heat capacities
  for i in 1:n - 1 loop
    connect(nodeCapacitor[i].port, conductorMiddle[i].port_a);
  end for;
  connect(nodeCapacitor[n].port, conductorRight.port_a);

  annotation(
    experiment(StartTime = 0.0, StopTime = 10000.0, Tolerance = 1e-006),
    Diagram,
    Icon(
      coordinateSystem(initialScale = 0.1),
      graphics = {
        Rectangle(lineColor = {52, 152, 219}, fillColor = {220, 220, 220}, lineThickness = 3, borderPattern = BorderPattern.Raised, extent = {{-100, -100}, {100, 100}}, radius = 20),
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
      <p>This model represents a rectangular Aluminum 1100 bar as a one-dimensional chain of <code>n</code> thermal storage nodes joined by conductive links. Use it to resolve the temperature distribution and thermal lag along a bar during heating or cooling, rather than treating the entire bar as one uniform-temperature mass or a storage-free conductor. Thermal conductivity and specific heat are constant parameters.</p>
      <h4>Model</h4>
      <p>The bar is divided into <code>n</code> equal control volumes of length <code>dx = length / n</code> and cross-sectional area <code>A = width * thickness</code>. Node <code>i</code> represents the uniform temperature of control volume <code>i</code>, located at its center, <code>x_i = (i - 0.5) * dx</code>, measured from the left boundary. These nodes are distributed along the length only; they do not form a two- or three-dimensional mesh.</p>
      <p>Each node stores heat in a mass <code>dm = rho * A * dx</code> with heat capacity <code>C_node = dm * cp_const</code>. All nodes, including the first and last, have the same full control-volume mass. The total mass is therefore <code>rho * A * length</code>, independent of <code>n</code>. Conductive links have no heat storage.</p>
      <p>The <code>n - 1</code> interior links span the center-to-center distance <code>dx</code>. Two boundary links span <code>dx / 2</code>, connecting the end faces to the first and last node centers. The half-length boundary links represent conduction distances, not half-mass end nodes. Their conductance is twice that of an interior link:</p>
      <pre>
G = k_const * A / dx
G_boundary = 2 * G

port_b -- dx/2 -- T_node[1] -- dx -- ... -- dx -- T_node[n] -- dx/2 -- port_a

C_node * der(T_node[1]) = 2*G*(port_b.T - T_node[1]) + G*(T_node[2] - T_node[1])
C_node * der(T_node[i]) = G*(T_node[i-1] - T_node[i]) + G*(T_node[i+1] - T_node[i])
                        for i = 2, ..., n-1
C_node * der(T_node[n]) = G*(T_node[n-1] - T_node[n]) + 2*G*(port_a.T - T_node[n])
      </pre>
      <p>Each nodal energy balance equates the rate of stored-energy change to the net heat entering from its two neighbors or boundary links. This is a cell-centered finite-volume approximation of one-dimensional transient Fourier conduction. At steady state with fixed end temperatures, the nodal temperatures lie on a linear profile and the total conductive resistance is <code>length / (k_const * A)</code>.</p>
      <p>Increasing <code>n</code> refines the axial temperature resolution without changing the bar's total mass, heat capacity, or steady-state resistance. It adds thermal states and shorter diffusion time scales, which can increase computational cost and numerical stiffness. Choose <code>n</code> by checking convergence of the transient temperatures or heat flows of interest.</p>
      <p>The approximation assumes uniform cross section, density, and material properties, with a uniform temperature across each cross section. It neglects lateral heat exchange and contact resistance at the end faces. The constant <code>k_const</code> and <code>cp_const</code> values do not reproduce the temperature-dependent Aluminum 1100 property correlations used by the separate material components.</p>
      <h4>Connectors and key parameters</h4>
      <p><code>port_b</code> is the left end face at <code>x = 0</code> and <code>port_a</code> is the right end face at <code>x = length</code>. Their temperatures are boundary temperatures, not nodal states; the boundary half-links allow them to differ from <code>T_node[1]</code> and <code>T_node[n]</code>. Positive heat flow at either connector enters this model. During a transient, the sum of the two connector heat flows equals the rate of change of the energy stored in all nodes:</p>
      <pre>port_b.Q_flow + port_a.Q_flow = C_node * sum(der(T_node[i]) for i in 1:n)</pre>
      <p><code>length</code>, <code>width</code>, and <code>thickness</code> define the geometry; <code>n</code> sets the number of storage nodes and must be at least 2. <code>rho</code>, <code>k_const</code>, and <code>cp_const</code> specify the constant material properties. Each internal capacitor is initialized to <code>initialTemperature</code>, giving an initially uniform bar temperature. The public array <code>T_node[1:n]</code> exposes temperatures in order from left to right for plotting and transient diagnostics.</p>
      <h4>See also</h4>
      <ul>
        <li><a href=\"modelica://CryogenicHeatExchange.SegmentConductor\">Constant-conductivity segment</a></li>
        <li><a href=\"modelica://CryogenicHeatExchange.NodeHeatCapacitor\">Constant-specific-heat node</a></li>
      </ul>
    </html>"));
end Al_Conductor_Nodal_1100;
