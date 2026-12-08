within CryogenicHeatExchange;

model Zerodur_Conductor_Nodal "Transient nodal model of a Zerodur conductor with distributed thermal masses"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter Modelica.Units.SI.Length length "Overall axial length of the conductor" annotation(Dialog(tab = "Component", group = "Component"));
  parameter Modelica.Units.SI.Area area "Cross-sectional area of the conductor" annotation(Dialog(tab = "Component", group = "Component"));
  parameter Integer n(min = 2) = 10 "Number of axial sections in the conductor" annotation(Dialog(tab = "Component", group = "Component"));
  parameter Modelica.Units.SI.Temperature initial_temperature = 293.15 "Initial temperature for the internal thermal nodes" annotation(Dialog(tab = "Component", group = "Initialization"));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b "Thermal connector at the port_b end of the conductor" annotation(
    Placement(visible = true, transformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0), iconTransformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a "Thermal connector at the port_a end of the conductor" annotation(
    Placement(visible = true, transformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0), iconTransformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
protected
  parameter Modelica.Units.SI.Mass dm = 2530*area*length/n;
protected
  parameter Modelica.Units.SI.Length dx = length/n;
  CryogenicHeatExchange.Zerodur_Conductor conductor_middle[n - 1](each length = dx, each A = area, each T_avg(start = initial_temperature));
  CryogenicHeatExchange.Zerodur_Conductor conductor_left(each length = dx/2, each A = area, each T_avg(start = initial_temperature)) annotation(
    Placement(visible = true, transformation(origin = {40.3608, 12.8523}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  CryogenicHeatExchange.Zerodur_Conductor conductor_right(each length = dx/2, each A = area, each T_avg(start = initial_temperature)) annotation(
    Placement(visible = true, transformation(origin = {40.1353, -27.7339}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  CryogenicHeatExchange.Zerodur_Heat_Capacitor heat_capacitor1[n](each mass = dm, each initial_temperature = initial_temperature, each T(start = initial_temperature));
equation
  assert(n >= 2, "Zerodur_Conductor_Nodal: n must be >= 2.");
  assert(length > 0 and area > 0, "Zerodur_Conductor_Nodal: length and area must be > 0.");
  for i in 1:n - 2 loop
    connect(conductor_middle[i].port_b, conductor_middle[i + 1].port_a);
    connect(heat_capacitor1[i].port, conductor_middle[i].port_a);
  end for;
  connect(port_b, conductor_left.port_a);
  connect(port_a, conductor_right.port_b);
  connect(conductor_left.port_b, conductor_middle[1].port_a);
  connect(conductor_middle[n - 1].port_b, conductor_right.port_a);
  connect(heat_capacitor1[n - 1].port, conductor_middle[n - 1].port_a);
  connect(heat_capacitor1[n].port, conductor_right.port_a);
  annotation(
    Documentation(info = "<html><p>This model represents transient one-dimensional heat conduction through a Zerodur bar using temperature-dependent conductivity and distributed thermal-storage nodes. It resolves axial temperature gradients and thermal lag along the bar.</p>
      <h4>Model</h4>
       <p>The bar is divided into <code>n</code> equal control volumes of length <code>dx = length / n</code>. Node <code>i</code> represents the temperature at the center <code>x_i = (i - 0.5) * dx</code> from the left end. Each node has the same mass <code>dm = 2530 * area * dx</code>, using a constant density of 2530 kg/m<sup>3</sup>; total mass is <code>2530 * area * length</code>, independent of <code>n</code>. Each node uses <code>Zerodur_Heat_Capacitor</code> and stores energy according to <code>dm * Cp(T_i) * der(T_i) = Q_left[i] + Q_right[i]</code>, with heat flows positive into the node.</p>
       <p>The conduction path has <code>n - 1</code> interior segments of length <code>dx</code> and two boundary segments of length <code>dx / 2</code>. The boundary links connect the end faces to the first and last node centers and represent half-cell conduction distances, not half-mass end nodes. Each link uses <code>Zerodur_Conductor</code>, evaluating conductivity at the mean of the port temperatures. The link lengths sum to <code>length</code>. This is a cell-centered, one-dimensional finite-volume approximation with uniform cross section and density, uniform temperature across each section, and no lateral heat transfer; the conduction links have no thermal storage.</p>
       <p>Increasing <code>n</code> increases axial temperature resolution without changing total mass or length, but adds thermal states and shorter diffusion time scales that can increase numerical stiffness. Check transient-result convergence to select the discretization.</p>
      <h4>Connectors and key parameters</h4>
       <p><code>port_b</code> is the left boundary and <code>port_a</code> is the right boundary; each boundary temperature connects to its nearest node through a half-length conductor and need not equal the node temperature. Positive heat flow at either port enters the model; the sum of the port flows equals the energy storage rate in all nodes. <code>length</code> and <code>area</code> define the bar geometry, <code>n</code> sets the number of axial storage nodes, and <code>initial_temperature</code> initializes their heat capacities. Nodal states are internal and are not exposed through a public temperature array.</p>
      <h4>Validity range</h4>
      <p>The conductor warns and clamps conductivity evaluation to 2–450 K. The heat-capacity correlation applies from 2–1000 K; outside this interval the capacitor warns and returns a <code>1e100 J/(kg.K)</code> sentinel. Thus, above 450 K the conductivity remains endpoint-held even though the heat-capacity polynomial continues to 1000 K.</p>
      <h4>Accuracy</h4>
      <p>The conductivity fit agrees with the temperatures listed by Roberts, Tainsh, and White to approximately 3% or better over 2–100 K. The supplied specific-heat fit reports a 5% fit error over its stated range.</p>
      <h4>References</h4>
      <ul>
        <li>R. B. Roberts, R. J. Tainsh, and G. K. White, <i>Thermal Properties of Zerodur at Low Temperatures</i>, <i>Cryogenics</i>, 22(11), 566–568 (1982), thermal-conductivity data, DOI 10.1016/0011-2275(82)90002-9.</li>
        <li>SCHOTT, <i>Optical Glass Product Brochure</i>, Zerodur specific-heat data.</li>
      </ul>
      <h4>See also</h4>
      <ul>
        <li><a href=\"modelica://CryogenicHeatExchange.Zerodur_Conductor\">Zerodur conductivity model</a></li>
        <li><a href=\"modelica://CryogenicHeatExchange.Zerodur_Heat_Capacitor\">Zerodur heat-capacity model</a></li>
      </ul>
       </html>"),
    experiment(StartTime = 0.0, StopTime = 10000.0, Tolerance = 1e-006),
    Diagram,
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {200, 189, 155}, lineThickness = 3, borderPattern = BorderPattern.Raised, extent = {{-100, -100}, {100, 100}}, radius = 20), Text(origin = {-2.61, -13.51}, textColor = {0, 0, 255}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "%name", textStyle = {TextStyle.Bold}), Text(origin = {2, -72}, extent = {{-115, 25}, {113, 0}}, textString = "length=%length"), Text(origin = {0, -70}, extent = {{-115, 0}, {113, -25}}, textString = "A=%area"), Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Ellipse(origin = {-41, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, 1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}})}));
end Zerodur_Conductor_Nodal;
