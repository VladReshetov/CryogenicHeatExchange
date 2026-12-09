within CryogenicHeatExchange;

model Indium_Heat_Capacitor "Lumped indium thermal mass with temperature-dependent specific heat"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter SI.Mass mass = 1.0 "Mass of the indium component" annotation(
    Dialog(tab = "Component", group = "Component"));
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature for prescribed initialization" annotation(
    Dialog(tab = "Component", group = "Initialization"));
  parameter Boolean initializeTemperature = true "Prescribe the initial temperature during initialization" annotation(
    Dialog(tab = "Component", group = "Initialization"));
  parameter SI.Temperature T_min_valid = 4 "Lower temperature limit of the specific heat correlation" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  parameter SI.Temperature T_max_valid = 295 "Upper temperature limit of the specific heat correlation" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  parameter Real a = -2.4259351 "Dimensionless constant coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real b = 12.613611 "Dimensionless first-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real c = -46.472893 "Dimensionless second-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real d = 104.64717 "Dimensionless third-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real e = -127.18630 "Dimensionless fourth-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real f = 88.805612 "Dimensionless fifth-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real g = -35.915625 "Dimensionless sixth-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real h = 7.8307989 "Dimensionless seventh-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real i = -0.71218931 "Dimensionless eighth-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer) "Temperature of the component";
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port "Thermal connection to the indium component" annotation(
    Placement(visible = true, transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90), iconTransformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));
  SI.SpecificHeatCapacity Cp "Specific heat capacity evaluated at the clamped temperature";
protected
  SI.Temperature T_eval "Temperature used for evaluating Cp";
  Real logT "Base-10 logarithm of the evaluation temperature";
initial equation
  if initializeTemperature then
    T = initial_temperature;
  end if;
equation
  T = port.T;
  assert(mass > 0, "Parameter mass must be > 0 kg.");
  assert(initial_temperature > 0, "Indium_Heat_Capacitor: initial_temperature must be > 0 K.");
  assert(T_min_valid > 0, "Parameter T_min_valid must be > 0 K.");
  assert(T_max_valid > T_min_valid, "Parameter T_max_valid must be greater than T_min_valid.");
  T_eval = noEvent(if T < T_min_valid then T_min_valid else if T > T_max_valid then T_max_valid else T);
  logT = log10(T_eval);
  Cp = 10^(a + logT*(b + logT*(c + logT*(d + logT*(e + logT*(f + logT*(g + logT*(h + logT*i))))))));
  assert(noEvent(Cp > 0), "Indium_Heat_Capacitor: computed Cp must be > 0 J/(kg.K).");
  mass*Cp*der(T) = port.Q_flow;
  assert(noEvent(T >= T_min_valid and T <= T_max_valid), "Temperature T (" + String(T) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the indium Cp(T) correlation.", AssertionLevel.warning);
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-8, -14}, textColor = {52, 152, 219}, extent = {{-129, 121}, {131, 70}}, textString = "%name"), Text(origin = {-8, -62}, textColor = {52, 152, 219}, extent = {{-69, 7}, {71, -24}}, textString = "m=%mass"), Ellipse(origin = {0, -40}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Ellipse(origin = {0, 38}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Line(origin = {30.9, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {52, 152, 219}, thickness = 3), Line(origin = {-57.1, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {52, 152, 219}, thickness = 3), Rectangle(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Ellipse(origin = {0, -9}, lineColor = {52, 152, 219}, fillColor = {52, 152, 219}, pattern = LinePattern.None, fillPattern = FillPattern.Solid, extent = {{-28, 27}, {28, -27}})}),
    Documentation(info = "<html><head></head><body><p>This model represents a lumped indium thermal mass with temperature-dependent specific heat for single-temperature thermal storage.</p>
      <h4>Model</h4>
      <p>The component temperature equals <code>port.T</code>, and the energy balance is <code>mass * Cp * der(T) = port.Q_flow</code>. Positive heat flow is into the component. Specific heat is evaluated from <code>log10(Cp) = a + b x + c x<sup>2</sup> + d x<sup>3</sup> + e x<sup>4</sup> + f x<sup>5</sup> + g x<sup>6</sup> + h x<sup>7</sup> + i x<sup>8</sup></code>, where <code>x = log10(T)</code>, <code>T</code> is in kelvin, and <code>Cp</code> is in J/(kg.K).</p>
      <h4>Connectors and key parameters</h4>
      <p><code>port</code> connects the thermal mass to the surrounding thermal network. <code>mass</code> sets the indium mass. <code>initial_temperature</code> supplies the initial state when <code>initializeTemperature</code> is true; set it false when initialization is provided by the surrounding system. <code>Cp</code> reports the evaluated specific heat. The validity limits and logarithmic fit coefficients are exposed as parameters.</p>
      <h4>Validity range</h4>
      <p>The NIST equation range is 4 K to 295 K; the source data range is 1 K to 300 K. Outside the equation range the evaluation temperature is clamped to the nearest limit, while the component temperature is not clamped and a warning is issued.</p>
      <h4>Accuracy</h4>
      <p>The NIST source reports a curve-fit error relative to data of 3%.</p>
      <h4>References</h4>
      <ul>
        <li>Reference: National Institute of Standards and Technology, <a href=\"https://trc.nist.gov/cryogenics/materials/Indium/Indium_rev.htm\">Cryogenic Material Properties: Indium, Specific Heat</a>. The source cites <i>A Compendium of the Properties of Materials at Low Temperatures</i>, Part 2: Properties of Solids, Victor J. Johnson, ed., October 1960, p. 4.132.</li>
      </ul>
    </body></html>"));
end Indium_Heat_Capacitor;
