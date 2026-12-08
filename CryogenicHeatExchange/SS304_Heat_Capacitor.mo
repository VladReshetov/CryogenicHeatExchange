within CryogenicHeatExchange;

model SS304_Heat_Capacitor "Lumped SS304 thermal mass with temperature-dependent specific heat"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  // Parameters
  parameter SI.Mass mass = 1.0 "Mass of the SS304 component" annotation(
    Dialog(tab = "Component", group = "Component"));
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature used when prescribed initialization is enabled" annotation(
    Dialog(tab = "Component", group = "Initialization"));
  parameter Boolean initializeTemperature = true "Prescribe initial_temperature during initialization; set false when the surrounding system provides the initial state" annotation(
    Dialog(tab = "Component", group = "Initialization"));
  parameter SI.Temperature T_min_valid = 4 "Lower warning limit for the SS304 specific-heat model" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  parameter SI.Temperature T_max_valid = 1300 "Upper warning limit for the SS304 specific-heat model" annotation(
    Dialog(tab = "Advanced", group = "Validity range"));
  // Parameterized NIST Coefficients
  // Range 1: T <= 14.0 K
  parameter Real c1[5] = {0.0008324035, -0.03143248, 0.4334444, -1.973989, 4.8035} "Descending fourth-degree Cp fit coefficients for T <= 14 K; c1[1] through c1[5] have units J/(kg.K^5), J/(kg.K^4), J/(kg.K^3), J/(kg.K^2), and J/(kg.K), respectively" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  // Range 2: 14.0 < T <= 47.0 K
  parameter Real c2[5] = {-1.836024e-005, 0.002181761, -0.04007508, 0.7605684, -0.2242957} "Descending fourth-degree Cp fit coefficients for 14 K < T <= 47 K; c2[1] through c2[5] have units J/(kg.K^5), J/(kg.K^4), J/(kg.K^3), J/(kg.K^2), and J/(kg.K), respectively" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  // Range 3: 47.0 < T <= 128.0 K
  parameter Real c3[5] = {3.414011e-006, -0.001254897, 0.1470793, -2.900987, 8.926275} "Descending fourth-degree Cp fit coefficients for 47 K < T <= 128 K; c3[1] through c3[5] have units J/(kg.K^5), J/(kg.K^4), J/(kg.K^3), J/(kg.K^2), and J/(kg.K), respectively" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  // Range 4: 128.0 < T <= 310.0 K
  parameter Real c4[5] = {8.136796e-008, -7.511841e-005, 0.02151566, -1.210511, 270.215} "Descending fourth-degree Cp fit coefficients for 128 K < T <= 310 K; c4[1] through c4[5] have units J/(kg.K^5), J/(kg.K^4), J/(kg.K^3), J/(kg.K^2), and J/(kg.K), respectively" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  // Range 5: T > 310.0 K
  parameter Real c5[6] = {8.090613e-013, -4.167913e-009, 7.787524e-006, -0.006528099, 2.571775, 109.2073} "Descending fifth-degree Cp fit coefficients for T > 310 K; c5[1] through c5[6] have units J/(kg.K^6), J/(kg.K^5), J/(kg.K^4), J/(kg.K^3), J/(kg.K^2), and J/(kg.K), respectively" annotation(
    Dialog(tab = "Advanced", group = "Correlation coefficients"));
  // Public Variables
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer) "Temperature of the SS304 component";
  SI.SpecificHeatCapacity Cp "Specific heat capacity evaluated at T";
  // Port
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port "Thermal connection to the SS304 component; positive port.Q_flow is heat flow into the component" annotation(
    Placement(visible = true, transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90), iconTransformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));
initial equation
  if initializeTemperature then
    T = initial_temperature;
  end if;
equation
  T = port.T;
// Parameter sanity checks
  assert(mass > 0, "Parameter mass must be > 0 kg.");
  assert(initial_temperature > 0, "SS304_Heat_Capacitor: initial_temperature must be > 0 K.");
  assert(T_min_valid > 0, "Parameter T_min_valid must be > 0 K.");
  assert(T_max_valid > T_min_valid, "Parameter T_max_valid must be greater than T_min_valid.");
// Temperature-dependent Specific Heat Capacity Logic
  Cp = noEvent(if T <= 14.0 then c1[1]*T^4 + c1[2]*T^3 + c1[3]*T^2 + c1[4]*T + c1[5] else if T <= 47.0 then c2[1]*T^4 + c2[2]*T^3 + c2[3]*T^2 + c2[4]*T + c2[5] else if T <= 128.0 then c3[1]*T^4 + c3[2]*T^3 + c3[3]*T^2 + c3[4]*T + c3[5] else if T <= 310.0 then c4[1]*T^4 + c4[2]*T^3 + c4[3]*T^2 + c4[4]*T + c4[5] else c5[1]*T^5 + c5[2]*T^4 + c5[3]*T^3 + c5[4]*T^2 + c5[5]*T + c5[6]);
  assert(noEvent(Cp > 0), "SS304_Heat_Capacitor: computed Cp must be > 0 J/(kg.K).");
  mass*Cp*der(T) = port.Q_flow;
// Validation range
  assert(noEvent(T >= T_min_valid and T <= T_max_valid), "Temperature T (" + String(T) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for SS304.", AssertionLevel.warning);
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-8, -14}, textColor = {11, 76, 124}, extent = {{-129, 121}, {131, 70}}, textString = "%name"), Text(origin = {-8, -62}, textColor = {11, 76, 124}, extent = {{-69, 7}, {71, -24}}, textString = "m=%mass"), Ellipse(origin = {0, -40}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Ellipse(origin = {0, 38}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Line(origin = {30.9, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3), Line(origin = {-57.1, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3), Rectangle(lineColor = {11, 76, 124}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Ellipse(origin = {0, -9}, fillColor = {160, 160, 164}, pattern = LinePattern.None, fillPattern = FillPattern.Solid, extent = {{-28, 27}, {28, -27}})}),
    Diagram(coordinateSystem(initialScale = 0.1), graphics = {Ellipse(lineColor = {255, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid, extent = {{-6, -1}, {6, -12}}, endAngle = 360), Text(extent = {{11, 13}, {50, -25}}, textString = "T"), Line(points = {{0, -12}, {0, -96}}, color = {255, 0, 0}), Ellipse(origin = {-10, -12}, extent = {{-90, 112}, {110, -88}}, endAngle = 360)}),
    Documentation(info = "<html><head></head><body><p>This model represents an isothermal SS304 body with temperature-dependent specific heat and stores its thermal energy in a lumped thermal state.</p>
       <h4>Model</h4>
       <p>The component temperature equals <code>port.T</code>, and its energy balance is <code>mass * Cp * der(T) = port.Q_flow</code>. Positive heat flow is into the component. Specific heat is evaluated with piecewise fourth-degree polynomials through 310 K and a fifth-degree polynomial above 310 K, using the coefficients supplied for each temperature branch.</p>
       <h4>Connectors and key parameters</h4>
       <p><code>port</code> connects the thermal mass to the surrounding network. <code>mass</code> sets the mass. <code>initial_temperature</code> sets the initial state when <code>initializeTemperature</code> is true; set it false when the surrounding system provides initialization. <code>Cp</code> exposes the evaluated specific heat. The validity limits and five polynomial coefficient vectors are configurable parameters.</p>
       <h4>Validity range</h4>
       <p>The default warning limits are 4 K and 1300 K. Temperatures outside the configured limits produce a warning, but neither the temperature nor the specific-heat evaluation is clamped. The polynomial branches change at 14 K, 47 K, 128 K, and 310 K. The NIST material-property fits are documented through 300 K; the implementation uses its final polynomial branch above 310 K.</p>
       <h4>Accuracy</h4>
       <p>Sampled model values differ from the NIST data by about 1.5% or less over 4–300 K; this is not a source-stated fit-error bound.</p>
       <h4>References</h4>
       <ul><li>Reference: National Institute of Standards and Technology, Cryogenic Technologies Group, 304 stainless steel material-property data, specific-heat correlation. (https://trc.nist.gov/cryogenics/materials/304Stainless/304Stainless_rev.htm)</li></ul>
       <h4>See also</h4>
       <ul>
         <li><a href=\"modelica://CryogenicHeatExchange.SS304_Conductor\">SS304 heat conductor</a></li>
         <li><a href=\"modelica://CryogenicHeatExchange.SS304_Conductor_Nodal\">Nodal SS304 conductor</a></li>
       </ul>
     </body></html>"));
end SS304_Heat_Capacitor;
