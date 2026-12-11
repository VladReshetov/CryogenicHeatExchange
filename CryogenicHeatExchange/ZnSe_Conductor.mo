within CryogenicHeatExchange;

model ZnSe_Conductor "Temperature-dependent 1D heat conductor for ZnSe"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;
  extends Element1D;
  parameter SI.Area A(min = 0, displayUnit = "mm2") "Conductor cross-sectional area";
  parameter SI.Length length(min = 0, displayUnit = "mm") "Conductor length (distance between port_a and port_b)";
  final parameter SI.Temperature T_min_valid = 365.00 "Minimum temperature for the ZnSe conductivity correlation (K)";
  final parameter SI.Temperature T_max_valid = 1090.00 "Maximum temperature for the ZnSe conductivity correlation (K)";
  SI.Temperature T_mean(start = 600, min = 0.01, max = 2000) "Average temperature between ports used to evaluate k(T)";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.ThermalConductivity k_ZnSe "Thermal conductivity of ZnSe evaluated at T_mean (W/(m.K))";
  SI.ThermalConductance G "Thermal conductance k(T)*A/length (W/K)";
protected
  SI.Temperature T_eval;
  final parameter Real coeff0 = 5.522227954850e01;
  final parameter Real coeff1 = -2.146140114429e-01;
  final parameter Real coeff2 = 3.717494403331e-04;
  final parameter Real coeff3 = -3.062384857854e-07;
  final parameter Real coeff4 = 1.004438586192e-10;
equation
  deltaT = port_a.T - port_b.T;
  T_mean = (port_a.T + port_b.T)/2;
  assert(noEvent(length > 0), "ZnSe_Conductor: parameter length must be > 0 m.");
  assert(noEvent(A > 0), "ZnSe_Conductor: parameter A must be > 0 m2.");
  assert(noEvent(T_mean >= T_min_valid and T_mean <= T_max_valid), "ZnSe_Conductor: average temperature T_mean (" + String(T_mean) + " K) is outside the ZnSe conductivity correlation range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K. Endpoint values are held outside this range.", AssertionLevel.warning);
  T_eval = noEvent(min(max(T_mean, T_min_valid), T_max_valid));
  k_ZnSe = (((coeff4*T_eval + coeff3)*T_eval + coeff2)*T_eval + coeff1)*T_eval + coeff0;
  G = k_ZnSe*A/length;
  Q_flow = G*deltaT;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-1, 42}, textColor = {11, 76, 124}, extent = {{-96, 55}, {98, 32}}, textString = "%name"), Text(origin = {-3, -59}, textColor = {11, 76, 124}, extent = {{-76, 8}, {78, -25}}, textString = "A=%A
L=%length"), Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {255, 170, 0}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Rectangle(lineColor = {11, 76, 124}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {255, 170, 0}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {255, 170, 0}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6)}),
    Documentation(info = "<html><head></head><body><p>
        One-dimensional ZnSe heat conductor using the quartic temperature polynomial reported by
        Koenig. Conductivity is evaluated at the mean boundary temperature and heat flow follows
        <code>Q_flow = k(T_mean)*A/length*(port_a.T - port_b.T)</code>.
      </p>
      <p><b>Correlation range:</b> 365–1090 K. Outside this interval, conductivity evaluation is clamped to the nearest endpoint and a warning is emitted. Endpoint holding is a numerical safeguard and does not validate the correlation outside its source range.</p>
      <h4>References:</h4>
      <p><ul><li>J.R. Koenig, <i>Thermostructural Evaluation of Four Infrared Seeker Dome Materials,
        Part 2. Thermal and Mechanical Properties</i>, NWC TP 6539 (1985), Naval Weapons Center,
        China Lake, CA. The cited specimen composition is 45.3 wt% Zn / 54.7 wt% Se (50 at% each),
        chemical-vapor-deposited ZnSe.</li></ul></p>
      
    </body></html>"));
end ZnSe_Conductor;
