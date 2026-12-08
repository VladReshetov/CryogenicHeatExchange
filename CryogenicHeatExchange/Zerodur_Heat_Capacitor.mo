within CryogenicHeatExchange;

model Zerodur_Heat_Capacitor "Lumped Zerodur thermal mass with temperature-dependent Cp(T)"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter SI.Mass mass = 1.0 "Mass of the Zerodur component (kg)";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature (K)";
  parameter Boolean initializeTemperature = true "Set T = initial_temperature during initialization; false leaves initialization to the surrounding system";
  parameter Real a1 = 7.394563112000e-03;
  parameter Real b1 = -5.442438416000e-02;
  parameter Real c1 = 1.600646939200e-01;
  parameter Real d1 = -1.430152286400e-01;
  parameter Real a2 = -5.336650160000e-04;
  parameter Real b2 = 2.048149169600e-02;
  parameter Real c2 = -1.759736008000e-01;
  parameter Real d2 = 6.431548568000e-01;
  parameter Real e2 = -8.271029247856e-01;
  parameter Real a3 = 2.191800533600e-06;
  parameter Real b3 = -7.738776608000e-04;
  parameter Real c3 = 9.300714016000e-02;
  parameter Real d3 = -4.322017608000e-01;
  parameter Real e3 = -1.324994678862e+00;
  parameter Real a4 = 8.317243896000e-07;
  parameter Real b4 = -3.458491052800e-03;
  parameter Real c4 = 3.812467494400e+00;
  parameter Real d4 = -3.755582288966e+01;
  parameter Real a5 = 3.214616152800e-07;
  parameter Real b5 = -1.366153822400e-03;
  parameter Real c5 = 2.440692886400e+00;
  parameter Real d5 = 2.026826211489e+02;
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer) "Temperature of the component";
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port annotation(
    Placement(visible = true, transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90), iconTransformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));
  SI.SpecificHeatCapacity Cp "Calculated specific heat capacity Cp(T)";
protected
  final parameter SI.Temperature T_min_valid = 2.0;
  final parameter SI.Temperature T_max_valid = 1000.0;
initial equation
  if initializeTemperature then
    T = initial_temperature;
  end if;
equation
  T = port.T;
  assert(mass > 0, "Parameter mass must be > 0 kg.");
  assert(initial_temperature > 0, "Zerodur_Heat_Capacitor: initial_temperature must be > 0 K.");
  Cp = noEvent(if T >= 2.00 and T < 4.68 then a1*T^3 + b1*T^2 + c1*T + d1 else if T >= 4.68 and T < 18.72 then a2*T^4 + b2*T^3 + c2*T^2 + d2*T + e2 else if T >= 18.72 and T < 71.50 then a3*T^4 + b3*T^3 + c3*T^2 + d3*T + e3 else if T >= 71.50 and T < 314.00 then a4*T^3 + b4*T^2 + c4*T + d4 else if T >= 314.00 and T <= 1000.00 then a5*T^3 + b5*T^2 + c5*T + d5 else 1.000000e+100);
  assert(noEvent(Cp > 0), "Zerodur_Heat_Capacitor: computed Cp must be > 0 J/(kg.K).");
  mass*Cp*der(T) = port.Q_flow;
  assert(noEvent(T >= T_min_valid and T <= T_max_valid), "Temperature T (" + String(T) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the Zerodur Cp(T) correlation.", AssertionLevel.warning);
  annotation(
    experiment(StartTime = 0.0, StopTime = 7200, Tolerance = 1e-006),
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-8, -14}, textColor = {11, 76, 124}, extent = {{-129, 121}, {131, 70}}, textString = "%name"), Text(origin = {-8, -62}, textColor = {11, 76, 124}, extent = {{-69, 7}, {71, -24}}, textString = "m=%mass"), Ellipse(origin = {0, -40}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Ellipse(origin = {0, 38}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Line(origin = {30.9, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3), Line(origin = {-57.1, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3), Rectangle(lineColor = {11, 76, 124}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Ellipse(origin = {0, -9}, fillColor = {192, 177, 139}, pattern = LinePattern.None, fillPattern = FillPattern.Solid, extent = {{-28, 27}, {28, -27}})}),
    Documentation(info = "<html><head></head><body><p>
        Lumped Zerodur heat capacitor with a temperature-dependent specific heat
        capacity correlation over <b>2–1000 K</b>. Outside this interval the
        supplied correlation returns a <code>1e100 J/(kg.K)</code> sentinel.
      </p>
      <p><b>Energy balance:</b> (m * Cp(T) * der(T) = Q_flow)</p>
      <p><b>Fit error:</b> 5% as reported with the supplied correlation.</p>
      <p><b>Reference:</b> SCHOTT, Optical Glass Product Brochure, Zerodur specific heat data.</p>
    </body></html>"));
end Zerodur_Heat_Capacitor;
