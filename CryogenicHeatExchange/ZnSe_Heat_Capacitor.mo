within CryogenicHeatExchange;

model ZnSe_Heat_Capacitor
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  // Parameters
  parameter SI.Mass mass = 1.0 "Mass of the ZnSe component";
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature (K)";
  parameter Boolean initializeTemperature = true "Set T = initial_temperature during initialization; false leaves initialization to the surrounding system";
  parameter SI.Temperature T_min_valid = 20 "Minimum valid temperature for ZnSe (K)";
  parameter SI.Temperature T_max_valid = 1300 "Maximum valid temperature for ZnSe (K)";
  parameter SI.Temperature T_transition = 300 "Transition temperature (K)";
  // Polynomial Coefficients (T < 300K)
  parameter Real polyCoeff5 = -2.777122987929e-010;
  parameter Real polyCoeff4 = 1.910835105319e-007;
  parameter Real polyCoeff3 = -2.420950510990e-005;
  parameter Real polyCoeff2 = -1.093802746559e-002;
  parameter Real polyCoeff1 = 3.826691217385e+000;
  parameter Real polyCoeff0 = -4.235792892522e+001;
  // Linear Coefficients (T >= 300K)
  parameter Real linearCoeff1 = 4.009166649910e-002;
  parameter Real linearCoeff0 = 3.284783757115e+002;
  // Public Variables (Accessible for initialization)
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer) "Temperature of the component";
  // Port
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port annotation(
    Placement(visible = true, transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90), iconTransformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));
  SI.SpecificHeatCapacity Cp "Calculated Specific Heat Capacity";
protected
  SI.Temperature T_eval "Temperature used for evaluating Cp (clamped to validity bounds)";
initial equation
  if initializeTemperature then
    T = initial_temperature;
  end if;
equation
  T = port.T;
// Parameter sanity checks
  assert(mass > 0, "Parameter mass must be > 0 kg.");
  assert(initial_temperature > 0, "ZnSe_Heat_Capacitor: initial_temperature must be > 0 K.");
  assert(T_min_valid > 0, "Parameter T_min_valid must be > 0 K.");
  assert(T_max_valid > T_min_valid, "Parameter T_max_valid must be greater than T_min_valid.");
// Clamp evaluation temperature to avoid extrapolation.
// noEvent(...) avoids event generation when crossing the clamp threshold.
  T_eval = noEvent(if T < T_min_valid then T_min_valid else if T > T_max_valid then T_max_valid else T);
  Cp = noEvent(if T_eval < T_transition then (polyCoeff5*T_eval^5) + (polyCoeff4*T_eval^4) + (polyCoeff3*T_eval^3) + (polyCoeff2*T_eval^2) + (polyCoeff1*T_eval) + (polyCoeff0) else (linearCoeff1*T_eval) + (linearCoeff0));
  assert(noEvent(Cp > 0), "ZnSe_Heat_Capacitor: computed Cp must be > 0 J/(kg.K).");
  mass*Cp*der(T) = port.Q_flow;
  assert(noEvent(T >= T_min_valid and T <= T_max_valid), "Temperature T (" + String(T) + " K) is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for ZnSe.", AssertionLevel.warning);
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-8, -14}, textColor = {11, 76, 124}, extent = {{-129, 121}, {131, 70}}, textString = "%name"), Text(origin = {-8, -62}, textColor = {11, 76, 124}, extent = {{-69, 7}, {71, -24}}, textString = "m=%mass"), Ellipse(origin = {0, -40}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Ellipse(origin = {0, 38}, lineColor = {11, 76, 124}, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Line(origin = {30.9, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3), Line(origin = {-57.1, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {11, 76, 124}, thickness = 3), Rectangle(lineColor = {11, 76, 124}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Ellipse(origin = {0, -9}, fillColor = {255, 242, 65}, pattern = LinePattern.None, fillPattern = FillPattern.Solid, extent = {{-28, 27}, {28, -27}})}),
    Diagram(coordinateSystem(initialScale = 0.1), graphics = {Ellipse(lineColor = {255, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid, extent = {{-6, -1}, {6, -12}}, endAngle = 360), Text(extent = {{11, 13}, {50, -25}}, textString = "T"), Line(points = {{0, -12}, {0, -96}}, color = {255, 0, 0}), Ellipse(origin = {-10, -12}, extent = {{-90, 112}, {110, -88}}, endAngle = 360)}),
    Documentation(info = "<html><head></head><body><p>ZnSe heat capacitor with temperature-dependent specific heat capacity, Cp, in J/(kg.K). The supplied correlation uses a fifth-degree polynomial for 20 K ≤ T &lt; 300 K and a linear fit for 300 K ≤ T ≤ 1300 K. The reported data are for Kodak Irtran 4 (45.3 wt% Zn, 54.7 wt% Se; molecular weight 144.34 g/mol); values above 27 °C were multiplied by 0.95 to match the lower-temperature data.</p>
      <p>The component clamps the evaluation temperature to 20–1300 K and warns when the actual temperature is outside that range.</p>
      <p><b>References:</b></p>
      <ul>
        <li>E.R. Schleiger and L.A. Webb, <i>Total Hemispherical Emittance of Irtran 2, 4, and 6 at Low Temperatures</i>, <i>Applied Optics</i>, 7(1), 33 (1968), <a href=\"https://doi.org/10.1364/AO.7.000033\">doi:10.1364/AO.7.000033</a>.</li>
        <li>J.C. Irwin and J. LaCombe, <i>Specific heats of ZnTe, ZnSe, and GaP</i>, <i>Journal of Applied Physics</i>, 45(2), 567 (1974), <a href=\"https://doi.org/10.1063/1.1663285\">doi:10.1063/1.1663285</a>.</li>
        <li>K.C. Mills, <i>Thermodynamic Data for Inorganic Sulphides, Selenides and Tellurides</i>, Butterworths, London (1974).</li>
      </ul>
    </body></html>"));
end ZnSe_Heat_Capacitor;
