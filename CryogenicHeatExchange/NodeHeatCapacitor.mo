within CryogenicHeatExchange;

model NodeHeatCapacitor "Lumped heat capacity node used in discretized/nodal conductors"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  // Parameters
  parameter SI.Mass mass(min = 0) "Nodal mass (kg)";
  parameter SI.SpecificHeatCapacity cp(min = 0) "Specific heat capacity (J/(kg.K))";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature (K)";
  parameter Boolean initializeTemperature = true "Set T = initial_temperature during initialization; false leaves initialization to the surrounding system";
  // Public Variables (accessible for initialization)
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer) "Node temperature (K)";
  // Port
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port annotation(
    Placement(visible = true, transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));
protected
  SI.HeatCapacity C "Lumped heat capacity C = m*cp (J/K)";
initial equation
  if initializeTemperature then
    T = initial_temperature;
  end if;

equation
  assert(mass > 0 and cp > 0, "NodeHeatCapacitor: mass and cp must be > 0.");
  assert(initial_temperature > 0, "NodeHeatCapacitor: initial_temperature must be > 0 K.");
// Port temperature equals nodal state temperature
  port.T = T;
// Lumped heat capacity (constant cp closure)
  C = mass*cp;
// Energy balance:
//   C * dT/dt = Q_in
  C*der(T) = port.Q_flow;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Ellipse(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}), Text(textColor = {0, 0, 255}, extent = {{-150, 125}, {150, 85}}, textString = "%name"), Text(origin = {0, -64}, extent = {{-120, -6}, {120, -36}}, textString = "m=%mass
cp=%cp")}),
    Documentation(info = "<html>
<p>
Local nodal heat capacitor used to represent thermal inertia at each discretized
node. Uses a constant specific heat capacity closure:
</p>
<pre>
C = m*cp
C*der(T) = Q_flow
</pre>
</html>"));
end NodeHeatCapacitor;
