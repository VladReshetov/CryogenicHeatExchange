within CryogenicHeatExchange;

class Min_T_Clamp_Param "Conditional minimum-temperature clamp boundary (parameter setpoint)"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Components.ThermalConductor;
  import Modelica.Thermal.HeatTransfer.Interfaces;
  import Modelica.Blocks;
  parameter Modelica.Units.SI.Temperature Cond_T "Minimum temperature setpoint (K)";
  Interfaces.HeatPort_b port annotation(
    Placement(transformation(extent = {{90, -10}, {110, 10}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Sensors.TemperatureSensor temperaturesensor1 annotation(
    Placement(visible = true, transformation(origin = {40, -40}, extent = {{10, -10}, {-10, 10}}, rotation = 0)));
  Modelica.Blocks.Logical.LessEqual lessequal1 annotation(
    Placement(visible = true, transformation(origin = {-40, 20}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
  Modelica.Blocks.Sources.Constant REF_TEMP(k = Cond_T) annotation(
    Placement(visible = true, transformation(origin = {-80, 20}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
  Modelica.Blocks.Logical.Switch switch1 annotation(
    Placement(visible = true, transformation(origin = {0, 20}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
  Modelica.Blocks.Sources.Constant Very_small_heat_exchange_rate(k = 1000000) annotation(
    Placement(visible = true, transformation(origin = {-40, 60}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
  Modelica.Blocks.Sources.Constant Very_large_heat_exchange_rate(k = 1e-006) annotation(
    Placement(visible = true, transformation(origin = {-40, -20}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature fixedtemperature1(T = Cond_T) annotation(
    Placement(visible = true, transformation(origin = {40, 60}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Components.ConvectiveResistor convectiveresistor1 annotation(
    Placement(visible = true, transformation(origin = {80, 60}, extent = {{-10, 10}, {10, -10}}, rotation = 0)));
equation
  connect(switch1.y, convectiveresistor1.Rc) annotation(
    Line(points = {{11, 20}, {80, 20}, {80, 49.4815}, {80, 49.4815}}));
  connect(convectiveresistor1.fluid, port) annotation(
    Line(points = {{90, 60}, {99.2593, 60}, {99.2593, 0}, {100, 0}}));
  connect(fixedtemperature1.port, convectiveresistor1.solid) annotation(
    Line(points = {{50, 60}, {49.1852, 60}, {70, 60}, {70, 60}}));
  connect(Very_small_heat_exchange_rate.y, switch1.u1) annotation(
    Line(points = {{-29, 60}, {-24, 60}, {-24, 27.8519}, {-13.037, 27.8519}, {-13.037, 27.8519}}));
  connect(Very_large_heat_exchange_rate.y, switch1.u3) annotation(
    Line(points = {{-29, -20}, {-23.7037, -20}, {-23.7037, 11.8519}, {-13.037, 11.8519}, {-13.037, 11.8519}}));
  connect(lessequal1.y, switch1.u2) annotation(
    Line(points = {{-29, 20}, {-13.3333, 20}, {-13.3333, 20.4444}, {-13.3333, 20.4444}}));
  connect(temperaturesensor1.T, lessequal1.u2) annotation(
    Line(points = {{30, -40}, {-64.88890000000001, -40}, {-64.88890000000001, 11.8519}, {-52.4444, 11.8519}, {-52.4444, 11.8519}}));
  connect(REF_TEMP.y, lessequal1.u1) annotation(
    Line(points = {{-69, 20}, {-52.4444, 20}, {-52.4444, 20.4444}, {-52.4444, 20.4444}}));
  connect(temperaturesensor1.port, port) annotation(
    Line(points = {{50, -40}, {99.2593, -40}, {99.2593, 0.296296}, {99.2593, 0.296296}}));
  annotation(
    Documentation(info = "<HTML>
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          <p>
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          This model defines a fixed temperature T at its port in Kelvin,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          after temperature at its port reached that value. Otherwise it is inactive.
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          i.e., it defines a fixed temperature as a boundary condition.
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          </p>
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          </html>"),
    Diagram(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(origin = {-1.18519, 2.07407}, fillColor = {159, 159, 223}, pattern = LinePattern.None, fillPattern = FillPattern.Backward, extent = {{-100, 100}, {100, -101}}), Line(points = {{-52, 0}, {56, 0}}, color = {191, 0, 0}, thickness = 0.5), Text(origin = {0.296296, 0}, extent = {{0, 0}, {-100, -100}}, textString = "K"), Polygon(lineColor = {191, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid, points = {{52, -20}, {52, 20}, {90, 0}, {52, -20}})}),
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(textColor = {0, 0, 255}, extent = {{-150, 150}, {150, 110}}, textString = "%name"), Text(origin = {-4, 14}, extent = {{-150, -110}, {150, -140}}, textString = "TS=%Cond_T"), Rectangle(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, pattern = LinePattern.None, fillPattern = FillPattern.Cross, lineThickness = 0, extent = {{-100, 100}, {100, -100}}, radius = 20), Text(origin = {-12, 114}, extent = {{0, 0}, {-100, -100}}, textString = "K"), Line(points = {{-52, 0}, {56, 0}}, color = {191, 0, 0}, thickness = 0.5), Polygon(lineColor = {191, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid, points = {{50, -20}, {50, 20}, {90, 0}, {50, -20}})}));
end Min_T_Clamp_Param;
