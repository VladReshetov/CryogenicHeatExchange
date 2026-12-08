within CryogenicHeatExchange;

model Cu_Heat_Capacitor "Lumped copper thermal mass with temperature-dependent specific heat"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  // Parameters
  parameter SI.Mass mass = 1.0 "Mass of the copper component" annotation(
    Dialog(tab = "Component", group = "Component"));
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature for prescribed initialization" annotation(
    Dialog(tab = "Component", group = "Initialization"));
  parameter Boolean initializeTemperature = true "Prescribe the initial temperature during initialization" annotation(
    Dialog(tab = "Component", group = "Initialization"));
  // Correlation validity bounds (used for clamping and optional validity assertions)
  parameter SI.Temperature T_min_valid = 4 "Lower temperature limit of the specific heat correlation" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  parameter SI.Temperature T_max_valid = 300 "Upper temperature limit of the specific heat correlation" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  parameter Real a = -1.91844 "Dimensionless constant coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real b = -0.15973 "Dimensionless first-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real c = 8.61013 "Dimensionless second-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real d = -18.996 "Dimensionless third-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real e = 21.9661 "Dimensionless fourth-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real f = -12.7328 "Dimensionless fifth-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real g = 3.54322 "Dimensionless sixth-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real h = -0.3797 "Dimensionless seventh-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  parameter Real i = 0 "Dimensionless eighth-order coefficient of the logarithmic specific heat fit" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  // Public variables (accessible for initialization)
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer) "Temperature of the component";
  // Port
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port "Thermal connection to the copper component" annotation(
    Placement(visible = true, transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90), iconTransformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));
  // Outputs
  SI.SpecificHeatCapacity Cp "Calculated specific heat capacity Cp(T_eval)";
protected
  SI.Temperature T_eval "Temperature used for evaluating Cp (clamped to validity bounds)";
  Real logT "log10 of the clamped evaluation temperature";
initial equation
  if initializeTemperature then
    T = initial_temperature;
  end if;
equation
// Lumped thermal mass assumption:
// The component temperature is equal to the connected heat port temperature.
  T = port.T;
// Parameter sanity checks
  assert(mass > 0, "Parameter mass must be > 0 kg.");
  assert(initial_temperature > 0, "Cu_Heat_Capacitor: initial_temperature must be > 0 K.");
  assert(T_min_valid > 0, "Parameter T_min_valid must be > 0 K.");
  assert(T_max_valid > T_min_valid, "Parameter T_max_valid must be greater than T_min_valid.");
// Clamp evaluation temperature to avoid extrapolation.
// noEvent(...) avoids event generation when crossing the clamp threshold.
  T_eval = noEvent(if T < T_min_valid then T_min_valid else if T > T_max_valid then T_max_valid else T);
  logT = log10(T_eval);
  Cp = 10^(a + logT*(b + logT*(c + logT*(d + logT*(e + logT*(f + logT*(g + logT*(h + logT*i))))))));
  assert(noEvent(Cp > 0), "Cu_Heat_Capacitor: computed Cp must be > 0 J/(kg.K).");
// Energy balance for a lumped thermal mass:
//   port.Q_flow = m * Cp(T) * dT/dt
  mass*Cp*der(T) = port.Q_flow;
// Validity assertion for the correlation (does not change the dynamics).
  assert(noEvent(T >= T_min_valid and T <= T_max_valid), "Temperature T (" + String(T) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the copper Cp(T) correlation.", AssertionLevel.warning);
  annotation(
    experiment(StartTime = 0.0, StopTime = 7200, Tolerance = 1e-006),
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-8, -14}, textColor = {11, 76, 124}, extent = {{-129, 121}, {131, 70}}, textString = "%name"), Text(origin = {-8, -62}, textColor = {11, 76, 124}, extent = {{-69, 7}, {71, -24}}, textString = "m=%mass"), Ellipse(origin = {0, -40}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Ellipse(origin = {0, 38}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Line(origin = {30.9, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3), Line(origin = {-57.1, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3), Rectangle(lineColor = {11, 76, 124}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Ellipse(origin = {0, -9}, fillColor = {230, 150, 51}, pattern = LinePattern.None, fillPattern = FillPattern.Solid, extent = {{-28, 27}, {28, -27}})}),
    Documentation(info = "<html><head></head><body><p>This model represents a lumped OFHC copper thermal mass with temperature-dependent specific heat. Use it for a copper body whose thermal energy storage is modeled at a single temperature.</p>
      <h4>Model</h4>
      <p>The component temperature equals <code>port.T</code>, and the energy balance is <code>mass * Cp * der(T) = port.Q_flow</code>. Positive heat flow is into the component. Specific heat is evaluated from <code>log10(Cp) = a + b x + c x<sup>2</sup> + d x<sup>3</sup> + e x<sup>4</sup> + f x<sup>5</sup> + g x<sup>6</sup> + h x<sup>7</sup> + i x<sup>8</sup></code>, where <code>x = log10(T)</code> and <code>T</code> is in kelvin. The model treats the copper body as isothermal and uses an RRR-independent correlation.</p>
      <h4>Connectors and key parameters</h4>
      <p><code>port</code> connects the thermal mass to the surrounding thermal network. <code>mass</code> sets the copper mass. <code>initial_temperature</code> supplies the initial state when <code>initializeTemperature</code> is true; set it false when initialization is provided by the surrounding system. <code>Cp</code> reports the evaluated specific heat. The validity limits and logarithmic fit coefficients are exposed as parameters.</p>
      <h4>Validity range</h4>
      <p>The specific heat correlation is defined from 4 K to 300 K. Outside this range the temperature used to evaluate the correlation is clamped to the nearest limit, while the component temperature is not clamped and a warning is issued.</p>
      <h4>Accuracy</h4>
      <p>The NIST source reports a curve-fit error relative to data of 10% below 15 K and 5% from 15 K through 300 K.</p>
      <h4>References</h4>
      <ul><li>Reference: National Institute of Standards and Technology, Cryogenic Material Properties: OFHC Copper (UNS C10100/C10200).</li></ul>
      <h4>See also</h4>
      <ul>
        <li><a href=\"modelica://CryogenicHeatExchange.Cu_Heat_Conductor\">Copper heat conductor</a></li>
        <li><a href=\"modelica://CryogenicHeatExchange.Cu_Conductivity\">Copper conductivity correlation</a></li>
      </ul>
    </body></html>"));
end Cu_Heat_Capacitor;
