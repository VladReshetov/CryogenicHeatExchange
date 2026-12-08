within CryogenicHeatExchange;

model SS304_Conductor_Nodal
  "Nodal one-dimensional SS304 conductor with lumped thermal storage"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter Modelica.Units.SI.Length length "Overall conductor length" annotation(Dialog(tab = "Component", group = "Component"));
  parameter Modelica.Units.SI.Area area "Conductor cross-sectional area" annotation(Dialog(tab = "Component", group = "Component"));
  parameter Integer n(min = 2) = 10 "Number of thermal nodes" annotation(Dialog(tab = "Component", group = "Component"));
  parameter Modelica.Units.SI.Temperature initial_temperature = 293.15 "Initial temperature of the nodal heat capacities" annotation(Dialog(tab = "Component", group = "Initialization"));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b "Heat port at the left end of the conductor" annotation(
    Placement(visible = true, transformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0), iconTransformation(origin = {-68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a "Heat port at the right end of the conductor" annotation(
    Placement(visible = true, transformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0), iconTransformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
protected
  parameter Modelica.Units.SI.Mass dm = 8000*area*length/n "Mass assigned to each nodal heat capacitor using a density factor of 8000 kg/m3";
protected
  parameter Modelica.Units.SI.Length dx = length/n "Length of each full interior conductor section";
  CryogenicHeatExchange.SS304_Conductor conductor_middle[n - 1](each length = dx, each A = area, each T_avg(start = initial_temperature));
  CryogenicHeatExchange.SS304_Conductor conductor_left(each length = dx/2, each A = area, each T_avg(start = initial_temperature)) annotation(
    Placement(visible = true, transformation(origin = {40.3608, 12.8523}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  CryogenicHeatExchange.SS304_Conductor conductor_right(each length = dx/2, each A = area, each T_avg(start = initial_temperature)) annotation(
    Placement(visible = true, transformation(origin = {40.1353, -27.7339}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  CryogenicHeatExchange.SS304_Heat_Capacitor heat_capacitor1[n](each mass = dm, each initial_temperature = initial_temperature, each T(start = initial_temperature));
equation
  assert(n >= 2, "SS304_Conductor_Nodal: n must be >= 2.");
  assert(length > 0 and area > 0, "SS304_Conductor_Nodal: length and area must be > 0.");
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
    experiment(StartTime = 0.0, StopTime = 10000.0, Tolerance = 1e-006),
    Diagram,
     Documentation(info = "<html>
        <p>This model represents transient one-dimensional heat conduction through a 304 stainless-steel bar using a chain of thermal-storage nodes. It resolves axial temperature gradients and thermal lag using temperature-dependent conductivity and specific heat.</p>
        <h4>Model</h4>
        <p>The bar is represented by <code>n</code> equal axial control volumes of length <code>dx = length / n</code>. Node <code>i</code> represents the temperature at the control-volume center <code>x_i = (i - 0.5) * dx</code>, measured from the left end. Each node has the same full-volume mass <code>dm = 8000 * area * dx</code>, based on a constant density factor of 8000 kg/m<sup>3</sup>; total mass is <code>8000 * area * length</code>, independent of <code>n</code>. Each node uses the SS304 temperature-dependent heat-capacity model and stores energy according to <code>dm * Cp(T_i) * der(T_i) = Q_left[i] + Q_right[i]</code>, where each heat flow is positive into its node.</p>
        <p>The conduction chain contains <code>n - 1</code> interior links of length <code>dx</code> and two boundary links of length <code>dx / 2</code>. The half-length end links connect the boundary faces to the first and last node centers; they represent conduction distances, not half-mass end nodes. Each link evaluates the SS304 conductivity correlation at the mean of its port temperatures and computes <code>Q_flow = k(T_avg) * area / segment_length * (T_a - T_b)</code>. The complete set of links spans <code>length</code> and stores no heat. The cell-centered one-dimensional approximation assumes uniform cross-sectional area and temperature across each section, and neglects lateral heat transfer.</p>
        <p>Increasing <code>n</code> refines the axial temperature field without changing the total mass or length, while adding states and shorter diffusion time scales that can increase numerical stiffness. Check convergence of the transient temperatures or heat flows when choosing the discretization.</p>
        <h4>Connectors and key parameters</h4>
        <p><code>port_b</code> is the left boundary and <code>port_a</code> is the right boundary. Their temperatures connect to the end nodes through the half-length conductors and can differ from the nodal temperatures. Positive heat flow at either connector enters this model; the sum of the two port flows equals the energy storage rate in the nodes. <code>length</code> and <code>area</code> define the geometry, <code>n</code> sets the storage-node count, and <code>initial_temperature</code> initializes the internal heat capacities. The nodal state temperatures are internal and are not exposed as a public temperature array.</p>
        <h4>Validity range</h4>
         <p>The conductor warns outside its default 1–300 K evaluation interval and clamps conductivity evaluation to the nearest endpoint; the NIST conductivity data range is 4–300 K. The heat-capacity model warns outside its default 4–1300 K interval but does not clamp the temperature or heat-capacity evaluation. Endpoint holding and warning limits do not extend the source-data validity.</p>
       <h4>References</h4>
        <ul>
          <li>Reference: National Institute of Standards and Technology, Cryogenics Technologies Group, <i>Material Properties: 304 Stainless (UNS S30400)</i>, thermal conductivity and specific heat.</li>
        </ul>
       <h4>See also</h4>
       <ul>
         <li><a href=\"modelica://CryogenicHeatExchange.SS304_Conductor\">SS304 heat conductor</a></li>
         <li><a href=\"modelica://CryogenicHeatExchange.SS304_Heat_Capacitor\">SS304 heat capacitor</a></li>
       </ul>
     </html>"),
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {170, 170, 170}, lineThickness = 3, borderPattern = BorderPattern.Raised, extent = {{-100, -100}, {100, 100}}, radius = 20), Text(origin = {-2.61, -13.51}, textColor = {0, 0, 255}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "%name", textStyle = {TextStyle.Bold}), Text(origin = {2, -72}, extent = {{-115, 25}, {113, 0}}, textString = "length=%length"), Text(origin = {0, -70}, extent = {{-115, 0}, {113, -25}}, textString = "A=%area"), Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Ellipse(origin = {-41, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, 1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-41, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {-5, -25}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, -23}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}}), Ellipse(origin = {31, 1}, lineColor = {0, 0, 255}, fillColor = {0, 0, 255}, fillPattern = FillPattern.Solid, extent = {{-7, 7}, {7, -7}})}));
end SS304_Conductor_Nodal;
