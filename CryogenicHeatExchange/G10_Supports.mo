within CryogenicHeatExchange;

model G10_Supports "Nodal thermal conduction through a G-10CR support in the warp direction"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter SI.Length width(min = 1e-6, displayUnit = "mm") = 0.01 "Width of the G-10 support structure";
  parameter SI.Length length(min = 1e-6, displayUnit = "mm") = 0.05 "Length of heat conduction path through G-10 material";
  parameter SI.Length thickness(min = 1e-6, displayUnit = "mm") = 0.002 "Thickness of the G-10 support structure";
  parameter Integer n(min = 2) = 10 "Number of nodal sections";
  parameter SI.Temperature initial_Temperature = 293.15 "Initial temperature for initialization";
  parameter SI.Density rho = 1850 "Approximate density for G-10CR (kg/m3)";
  SI.TemperatureDifference dT "Temperature difference (port_a.T - port_b.T)";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.HeatFlowRate Q_flow "Heat flow at port_a";
  final parameter SI.Area A(min = 1e-10, displayUnit = "mm2") = width*thickness "Cross-sectional area of the support";
  SI.Temperature T_node[n] "Nodal temperatures";
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b annotation(
    Placement(visible = true, transformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}), iconTransformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a annotation(
    Placement(visible = true, transformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}), iconTransformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}})));
protected
  CryogenicHeatExchange.G10_Conductor_Nodal_Warp conductor(length = length, area = A, n = n, initial_temperature = initial_Temperature, rho = rho);
equation
  dT = port_a.T - port_b.T;
  deltaT = dT;
  Q_flow = port_a.Q_flow;
  T_node = conductor.T_node;
  connect(port_a, conductor.port_a);
  connect(port_b, conductor.port_b);
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {200, 200, 200}, fillPattern = FillPattern.Solid, lineThickness = 3, borderPattern = BorderPattern.Raised, extent = {{-100, 100}, {100, -100}}, radius = 20), Text(origin = {0, 45}, textColor = {0, 102, 0}, extent = {{-95, 15}, {95, -15}}, textString = "%name", textStyle = {TextStyle.Bold}), Text(origin = {0, -35}, extent = {{-95, 15}, {95, -15}}, textString = "L=%length"), Text(origin = {0, -60}, extent = {{-95, 15}, {95, -15}}, textString = "A=%width x %thickness"), Text(origin = {0, -82}, extent = {{-95, 12}, {95, -12}}, textString = "n=%n")}),
     Documentation(info = "<html>
        <p>This model represents transient one-dimensional heat conduction through a G-10CR support, exposing width and thickness as the geometry inputs for the underlying warp-direction nodal conductor. Its distributed thermal-storage nodes resolve temperature variation and thermal lag along the support.</p>
        <h4>Model</h4>
        <p>The wrapper computes the cross-sectional area <code>A = width * thickness</code> and forwards <code>length</code>, <code>A</code>, <code>n</code>, <code>initial_Temperature</code>, and <code>rho</code> to <code>G10_Conductor_Nodal_Warp</code>. The underlying bar is divided into <code>n</code> equal control volumes of length <code>dx = length / n</code>, with node <code>i</code> at <code>x_i = (i - 0.5) * dx</code>. Each node has full-volume mass <code>dm = rho * A * dx</code>; total mass is <code>rho * A * length</code>, independent of <code>n</code>. Its G-10CR heat capacity obeys <code>dm * Cp(T_i) * der(T_i) = Q_left[i] + Q_right[i]</code>.</p>
        <p>The conduction path uses <code>n - 1</code> warp-direction conductor segments of length <code>dx</code> and two boundary segments of length <code>dx / 2</code>. The half-length boundary links connect the support end faces to the first and last nodal centers; they are conduction distances, not half-mass end nodes. Each link evaluates the warp-direction conductivity at the mean of its port temperatures. This delegated network is a cell-centered one-dimensional finite-volume approximation with uniform cross section and density, isothermal cross sections, and no lateral heat transfer. Increasing <code>n</code> refines the axial profile without changing total mass or length, but increases the number of states and can introduce shorter, stiffer diffusion time scales.</p>
        <h4>Connectors and key parameters</h4>
        <p><code>port_b</code> is the left end and <code>port_a</code> the right end; their temperatures are connected directly to the delegated nodal conductor's boundary half-links. Positive heat flow at either connector enters this model; the sum of port flows equals the rate of energy stored by its internal nodes. <code>width</code> and <code>thickness</code> determine <code>A</code>, <code>length</code> sets the conduction path, <code>n</code> sets the number of nodes, <code>initial_Temperature</code> sets their initial temperature, and <code>rho</code> sets the approximate density. <code>T_node[1:n]</code> exposes the delegated nodal temperatures in left-to-right order. <code>dT</code> and <code>deltaT</code> both equal <code>port_a.T - port_b.T</code>; <code>Q_flow</code> mirrors <code>port_a.Q_flow</code>.</p>
       <h4>Validity range</h4>
       <p>The NIST conductivity data range is 4–300 K; the underlying warp-direction equation and its warning/clamping bounds are 12–300 K. The specific-heat fit is evaluated over 4–300 K. The component warns and clamps evaluation temperatures outside these limits; this numerical behavior does not extend the source-data validity.</p>
       <h4>References</h4>
       <ul>
         <li>Reference: National Institute of Standards and Technology, Cryogenics Technologies Group, <i>Material Properties: G-10 CR</i>, warp-direction thermal-conductivity correlation.</li>
         <li>Reference: National Institute of Standards and Technology, Cryogenics Technologies Group, <i>Material Properties: G-10 CR</i>, specific-heat correlation.</li>
       </ul>
       <h4>See also</h4>
       <ul>
         <li><a href=\"modelica://CryogenicHeatExchange.G10_Conductor_Nodal_Warp\">G-10CR warp-direction nodal conductor</a></li>
       </ul>
     </html>"));
end G10_Supports;
