// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model Al_Foil_MLI "MLI modeled as a stack of radiating foil sheets (parallel-surface radiation)"
    import Modelica.Units.SI;
    parameter Modelica.Units.SI.Length Foil_Thickness(displayUnit = "mm") = 0.0001;
    parameter Integer n(min = 2) = 10 "Number of layers";
    parameter Modelica.Units.SI.Area SurfaceArea(displayUnit = "m2") = 1 "Outside surface area";
    parameter Real Emission = 0.07000000000000001 "Emission coefficient for the material";
    parameter Modelica.Units.SI.Temperature initial_temperature(displayUnit = "K") = 293.15;
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a annotation(
      Placement(visible = true, transformation(origin = {-80, 0}, extent = {{-26, -26}, {26, 26}}, rotation = 0), iconTransformation(origin = {-112, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b annotation(
      Placement(visible = true, transformation(origin = {80, 0}, extent = {{-26, -26}, {26, 26}}, rotation = 0), iconTransformation(origin = {112, -2}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  protected
    parameter Modelica.Units.SI.Mass sheet_mass = 2700*SurfaceArea*Foil_Thickness/n "Mass of individual layer";
    parameter Real Gr(unit = "m2") = SurfaceArea*Emission/(2 - Emission) "Net radiation conductance between two layers (see docu)";
    CryogenicHeatExchange.Al_Heat_Capacitor_1100 FoilSheet[n](each mass = sheet_mass, each initial_temperature(displayUnit = "K") = initial_temperature, initializeTemperature = {i > 1 and i < n for i in 1:n});
    Modelica.Thermal.HeatTransfer.Components.BodyRadiation RadiativeLink[n - 1](each Gr = Gr);
  equation
    assert(n >= 2, "Al_Foil_MLI: n must be >= 2.");
    assert(SurfaceArea > 0 and Foil_Thickness > 0, "Al_Foil_MLI: SurfaceArea and Foil_Thickness must be > 0.");
    assert(Emission > 0 and Emission <= 1, "Al_Foil_MLI: require 0 < Emission <= 1.");
    for i in 1:n loop
      if i == 1 then
        connect(port_a, FoilSheet[i].port);
      end if;
      if i > 1 then
        connect(FoilSheet[i - 1].port, RadiativeLink[i - 1].port_a);
        connect(RadiativeLink[i - 1].port_b, FoilSheet[i].port);
      end if;
      if i == n then
        connect(FoilSheet[i].port, port_b);
      end if;
    end for;
    annotation(
      Placement(visible = true, transformation(origin = {40.4949, 65.01690000000001}, extent = {{-12, -12}, {12, 12}}, rotation = 0)),
      Diagram,
      Documentation(info = "<html>
        <p>Only interior foil temperatures are initialized to initial_temperature. The first and last foil capacitors are directly connected to the external ports and leave initialization to the surrounding boundary system. The existing mass formula is retained: total mass is 2700*SurfaceArea*Foil_Thickness, independent of n.</p>
                                                                                                                                                                                                                                                                                                                                 <p>
                                                                                                                                                                                                                                                                                                                                 <pre>
                                                                                                                                                                                                                                                                                                                                     Gr = A/(1/e1 + 1/e2 - 1)
                                                                                                                                                                                                                                                                                                                                     where
                                                                                                                                                                                                                                                                                                                                        e1: Emission value of plate1 (0..1)
                                                                                                                                                                                                                                                                                                                                        e2: Emission value of plate2 (0..1)
                                                                                                                                                                                                                                                                                                                                        A : Area of plate1 (= area of plate2)
                                                                                                                                                                                                                                                                                                                                 </pre>
                                                                                                                                                                                                                                                                                                                                  <p>
                                                                                                                                                                                                                                                                                                                                  Radiation is modeled using <code>Modelica.Thermal.HeatTransfer.Components.BodyRadiation</code>
                                                                                                                                                                                                                                                                                                                                  with a geometric factor <code>Gr</code> corresponding to two equal-area gray surfaces with
                                                                                                                                                                                                                                                                                                                                  view factor \\(F \\approx 1\\) (parallel-surface approximation).
                                                                                                                                                                                                                                                                                                                                  </p>
                                                                                                                                                                                                                                                                                                                                 <pre>
                                                                                                                                                                                                                                                                                                                                  </html>"),
      experiment(StartTime = 0, StopTime = 10000, Tolerance = 1e-006, Interval = 20),
      Icon(
        coordinateSystem(extent = {{-100, -100}, {100, 100}}, preserveAspectRatio = true, initialScale = 0.1, grid = {2, 2}),
        graphics = {
          Text(origin = {4.49659, 2.55701}, lineColor = {52, 152, 219}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "%name"),
          Rectangle(origin = {-19.7445, 19.0476}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-42.0441, 38.3275}, {42.0441, -38.3275}}),
          Rectangle(origin = {-9.29152, 6.73635}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-42.5087, 41.5796}, {42.5087, -41.5796}}),
          Rectangle(origin = {3.83275, -9.63995}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-43.3217, 45.18}, {43.3217, -45.18}}),
          Rectangle(origin = {19.1638, -25.5517}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-42.8571, 42.5087}, {42.8571, -42.5087}}),
          Rectangle(origin = {-33.3333, 33.5656}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-40.0697, 38.2114}, {40.0697, -38.2114}}),
          Text(origin = {39.16, -50.26}, lineColor = {52, 152, 219}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "S=%SurfaceArea", fontSize = 100),
          Text(origin = {3.82, -172.11}, lineColor = {52, 152, 219}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "e=%Emission", fontSize = 100),
          Text(origin = {39.16, -24.2615}, lineColor = {52, 152, 219}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "n=%n", fontSize = 100)
        }
      )
    );
  end Al_Foil_MLI;
