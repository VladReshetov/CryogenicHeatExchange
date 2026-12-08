within CryogenicHeatExchange;

class Leybold_140T
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces;
  import Modelica.Blocks;
  parameter Modelica.Units.SI.Temperature initial_temperature = 293.15;
  Blocks.Interfaces.BooleanInput On_Off(start = true) "Connector of Boolean input signal" annotation(
    Placement(transformation(extent = {{-140, -20}, {-100, 20}}, rotation = 0)));
  Modelica.Units.SI.Temperature T(start = initial_temperature, displayUnit = "K") "Temperature of element";
  SI.HeatFlowRate Q_capacity "Available cooling capacity";
  Interfaces.HeatPort_b port annotation(
    Placement(transformation(extent = {{90, -10}, {110, 10}}, rotation = 0)));
protected
  final parameter Real capacityTable[:, 2] = [15, 0; 20, 20; 25, 30; 30, 40; 35, 50; 40, 60; 45, 70; 50, 80; 55, 90; 60, 100; 65, 110; 70, 120; 75, 130; 80, 140; 85, 148; 90, 155; 95, 161; 100, 167; 300, 225];

  function interpolateCapacity
    input Real x;
    input Real table[:, 2];
    output Real y;
  algorithm
    y := table[1, 2];
    for i in 1:size(table, 1) - 1 loop
      if x >= table[i, 1] and x <= table[i + 1, 1] then
        y := table[i, 2] + (x - table[i, 1])*(table[i + 1, 2] - table[i, 2])/(table[i + 1, 1] - table[i, 1]);
      end if;
    end for;
  end interpolateCapacity;
equation
  T = port.T;
  Q_capacity = noEvent(if T <= 15 then 0 else interpolateCapacity(min(T, 300), capacityTable));
  port.Q_flow = if On_Off then Q_capacity else 0;
  annotation(
    Documentation(info = "<html><head></head><body><p>This model represents the cold-end thermal performance of the COOLPOWER 140 T, a pneumatically driven, single-stage cryogenic cold head manufactured by Leybold GmbH. The cold head is part of a helium-compressor refrigeration system operating on the Gifford-McMahon principle. This component abstracts the available refrigeration capacity as a function of cold-head temperature and enable state; it does not simulate the internal refrigeration cycle or compressor.</p>
      <p>Enabled cooling capacity is zero at and below 15 K, linearly interpolated through the tabulated load-map points from 15 K to 100 K, linearly extended to 225 W at 300 K, and held at 225 W above 300 K. The 15 K point represents the nominal no-load ultimate-temperature limit, not a rated operating point. Positive <code>port.Q_flow</code> is heat absorbed by the enabled cooler.</p>
      <p>The 20 W at 20 K and 140 W at 80 K points are catalog ratings. The 25–100 K points are the supplied interpolation/digitization of Leybold's 15–100 K load map. The 100–300 K linear extension is an engineering interpolation anchored to the approximately 220–230 W room-temperature estimate; it is not a manufacturer load-map curve.</p>
      <p><b>Reference:</b></p><p><ul><li>Leybold GmbH, <i>Full Line Catalog</i>, Edition 2025/2, Chapter 040: High Vacuum Pumps, \"Technical Data: COOLPOWER 50 / COOLPOWER 140 T,\" pp. 109–110, cold-head classification, rated capacities and ultimate temperature;&nbsp;</li><li>Leybold GmbH, <i>High Vacuum Pumps Catalog</i>, 2016/2018 editions, \"Load Map Single Stage Refrigerator Cold Heads (CP 50, CP 140 T, CP 250 MD),\" archived by Ideal Vacuum, load map through 100 K; A.&nbsp;</li><li>Neumann and M. Brchnelova, \"Modelling of Cryopumps for Space Electric Propulsion Usage,\" German Aerospace Center (DLR), Feb. 2024, Fig. 9, schematic CP-140T power curve indicating approximately 220–230 W near 300 K (ResearchGate publication).</li></ul></p>
      </body></html>"),
    Diagram(coordinateSystem(preserveAspectRatio = true, extent = {{-100, -100}, {100, 100}}), graphics = {Rectangle(extent = {{-100, 100}, {100, -101}}, lineColor = {0, 0, 0}, pattern = LinePattern.None, fillColor = {159, 159, 223}, fillPattern = FillPattern.Backward), Line(points = {{-52, 0}, {56, 0}}, color = {191, 0, 0}, thickness = 0.5), Text(extent = {{0, 0}, {-100, -100}}, lineColor = {0, 0, 0}, textString = "K"), Polygon(points = {{52, -20}, {52, 20}, {90, 0}, {52, -20}}, lineColor = {191, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid)}),
    Icon(coordinateSystem(extent = {{-100, -100}, {100, 100}}, preserveAspectRatio = true, initialScale = 0.1, grid = {2, 2}), graphics = {Rectangle( lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Text(textColor = {52, 152, 219}, extent = {{-121, 162}, {119, 102}}, textString = "%name"), Text(origin = {54, -18}, textColor = {52, 152, 219}, extent = {{0, 0}, {-100, -100}}, textString = "140T"), Line(points = {{0, -60}, {0, 60}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, -30}, {52, 30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, 30}, {52, -30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4)}));
end Leybold_140T;
