within CryogenicHeatExchange;

model Al_Conductor_1100 "Temperature-dependent 1D heat conductor for Aluminum 1100"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;
  // Use the standard 1D heat-transfer interface (provides port_a, port_b, dT, Q_flow)
  extends Element1D;
  // ---------------------------------------------------------------------------
  // Parameters (user-facing)
  // ---------------------------------------------------------------------------
  parameter SI.Length length(displayUnit = "mm", min = 0) "Conductor length (distance between port_a and port_b)";
  parameter SI.Length width(min = 0, displayUnit = "mm") "Conductor width (used to compute cross-sectional area)";
  parameter SI.Length thickness(min = 0, displayUnit = "mm") "Conductor thickness (used to compute cross-sectional area)";
  // Polynomial validity range (NIST fit)
  final parameter SI.Temperature T_min_valid = 4 "Minimum temperature for which the Al1100 conductivity fit is intended (K)";
  final parameter SI.Temperature T_max_valid = 300 "Maximum temperature for which the Al1100 conductivity fit is intended (K)";
  final parameter SI.Temperature T_poly_min = 4 "Lower bound for conductivity correlation evaluation (K)";
  parameter Boolean useIntegratedConductivity = true "Integrate k(T) along the conductor; false selects the midpoint approximation";
  // ---------------------------------------------------------------------------
  // State / diagnostic variables
  // ---------------------------------------------------------------------------
  SI.Temperature T_mean(start = 293.15, min = T_min_valid, max = T_max_valid) "Average temperature between ports used to evaluate k(T)";
  SI.TemperatureDifference deltaT "Temperature difference port_a.T - port_b.T";
  SI.ThermalConductivity k_Al1100 "Thermal conductivity of Aluminum 1100 evaluated at T_eval (W/(m.K))";
  SI.ThermalConductivity k_effective "Conductivity averaged over the boundary-temperature interval";
  SI.ThermalConductance thermalConductance "Effective thermal conductance between ports (W/K)";
  SI.Area A "Cross-sectional area (width*thickness)";
protected
  function al1100Conductivity
    input SI.Temperature T;
    output SI.ThermalConductivity k;
  protected
    Real x;
  algorithm
    x := log10(T);
    k := 10^((((((((1.770187*x - 22.2781)*x + 118.4276)*x - 346.152)*x + 607.0402)*x - 653.6664)*x + 422.1917)*x - 148.5733)*x + 23.39172);
  end al1100Conductivity;

  function intervalConductivity
    input SI.Temperature Ta;
    input SI.Temperature Tb;
    input SI.Temperature Tmin;
    input SI.Temperature Tmax;
    output SI.ThermalConductivity k;
  protected
    constant Integer n = 128;
    SI.Temperature lo;
    SI.Temperature hi;
    SI.Temperature a;
    SI.Temperature b;
    SI.Temperature sampleTemperature;
    Real h;
    Real integral;
    Real simpsonSum;
    Real weight;
    Integer i;
  algorithm
    lo := min(Ta, Tb);
    hi := max(Ta, Tb);
    if hi > lo then
      integral := max(0, min(hi, Tmin) - lo)*al1100Conductivity(Tmin) + max(0, hi - max(lo, Tmax))*al1100Conductivity(Tmax);
      a := max(lo, Tmin);
      b := min(hi, Tmax);
      if b > a then
        h := (b - a)/n;
        simpsonSum := 0;
        for i in 0:n loop
          sampleTemperature := a + i*h;
          if i == 0 or i == n then
            weight := 1;
          elseif mod(i, 2) == 1 then
            weight := 4;
          else
            weight := 2;
          end if;
          simpsonSum := simpsonSum + weight*al1100Conductivity(sampleTemperature);
        end for;
        integral := integral + h*simpsonSum/3;
      end if;
      k := integral/(hi - lo);
    else
      k := al1100Conductivity(min(Tmax, max(Tmin, lo)));
    end if;
  end intervalConductivity;

  // Temperature actually used to evaluate the logarithmic fit, with clamping.
  SI.Temperature T_eval "Temperature used inside the k(T) fit (clamped to the source range)";
equation
// ---------------------------------------------------------------------------
// Geometry and basic relations
// ---------------------------------------------------------------------------
  A = width*thickness;
  deltaT = port_a.T - port_b.T;
  T_mean = (port_a.T + port_b.T)/2;
// Basic parameter validity checks (fail-fast for non-physical geometry)
  assert(noEvent(length > 0), "Al_Conductor_1100: parameter length must be > 0. Given length=" + String(length) + " m.");
  assert(noEvent(width > 0), "Al_Conductor_1100: parameter width must be > 0. Given width=" + String(width) + " m.");
  assert(noEvent(thickness > 0), "Al_Conductor_1100: parameter thickness must be > 0. Given thickness=" + String(thickness) + " m.");
  assert(noEvent(A > 0), "Al_Conductor_1100: computed cross-sectional area A must be > 0. Given A=" + String(A) + " m2.");
// Guard against use outside the source fit range; keep this as a warning so that
// larger systems are not stopped, but users are informed.
  assert(noEvent(min(port_a.T, port_b.T) >= T_min_valid and max(port_a.T, port_b.T) <= T_max_valid), "Al_Conductor_1100: a boundary temperature is outside the valid range [" + String(T_min_valid) + ", " + String(T_max_valid) + "] K for the conductivity fit.", AssertionLevel.warning);
// Clamp the evaluation temperature to the source fit range.
  T_eval = noEvent(min(T_max_valid, max(T_poly_min, T_mean)));
// ---------------------------------------------------------------------------
// Thermal conductivity correlation (Al 1100)
// ---------------------------------------------------------------------------
  k_Al1100 = al1100Conductivity(T_eval);
// Geometry scaling: G = k*A/length
  k_effective = if useIntegratedConductivity then noEvent(intervalConductivity(port_a.T, port_b.T, T_min_valid, T_max_valid)) else k_Al1100;
  assert(noEvent(k_effective > 0), "Al_Conductor_1100: effective conductivity must be positive.");
  thermalConductance = k_effective*A/length;
// Two-port conduction law (Element1D provides dT = port_a.T - port_b.T)
  Q_flow = thermalConductance*deltaT;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-1, 42}, textColor = {180, 130, 20}, extent = {{-96, 55}, {98, 32}}, textString = "%name"), Text(origin = {-3, -59}, textColor = {180, 130, 20}, extent = {{-76, 8}, {78, -25}}, textString = "A=%A\nL=%length"), // Conduction direction arrows (light grey)
    Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Rectangle(lineColor = {180, 130, 20}, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {200, 200, 200}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6)}),
    Diagram(coordinateSystem(preserveAspectRatio = true, extent = {{-100, -100}, {100, 100}}), graphics = {Line(points = {{-80, 0}, {80, 0}}, color = {255, 0, 0}, thickness = 0.5, arrow = {Arrow.None, Arrow.Filled}), Text(extent = {{-26, -10}, {27, -39}}, lineColor = {255, 0, 0}, textString = "Q_flow"), Text(extent = {{-80, 50}, {80, 20}}, lineColor = {0, 0, 0}, textString = "dT = port_a.T - port_b.T")}),
    Documentation(info = "<html><head></head><body><p>
        One-dimensional heat conductor model for Aluminum 1100. The thermal conductivity
        <code>k(T)</code> follows the NIST Cryogenic Material Properties fit for 1100 Aluminum,
        using the eighth-order polynomial in <code>log10(T)</code>:
      </p>
      <p style=\"margin-left: 20px;\">
        <code>log10(k) = 23.39172 - 148.5733 x + 422.1917 x^2 - 653.6664 x^3 + 607.0402 x^4 - 346.152 x^5 + 118.4276 x^6 - 22.2781 x^7 + 1.770187 x^8</code>,
        where <code>x = log10(T)</code>, <code>T</code> is in kelvin, and <code>k</code> is in W/(m.K).
      </p>
      <p>
        The source equation and data range are 4–300 K, with a stated curve-fit error of 2% relative
        to the data. Evaluation is held at the 4 K and 300 K endpoint values outside this range.
        A warning is issued when either boundary leaves the source range; endpoint holding is an
        engineering safeguard, not source data outside the stated range.
      </p>
      <p>
        By default, heat flow follows steady one-dimensional Fourier conduction with
        temperature-dependent conductivity: Q = A/length * integral(k(T), T_b, T_a).
        The integral is evaluated by composite Simpson quadrature over the endpoint-held
        correlation. The public k_Al1100 remains the midpoint diagnostic; k_effective is the
        interval average used in conductance.
      </p>
      <p style=\"margin-left: 20px;\">
        <code>Q_flow = (k_effective * A / length) * (port_a.T - port_b.T)</code>
      </p>
      <p>
        where <code>A = width * thickness</code> is the cross-sectional area.
        Setting useIntegratedConductivity=false selects the midpoint approximation. Its error
        depends on the temperature interval (about 1.42% for 100 to 300 K).
      </p>
      <p><b>Reference:</b> NIST Cryogenics Technologies Group — Material Properties: 1100 Aluminum (Thermal Conductivity).</p>
      <p><br></p>
    </body></html>"));
end Al_Conductor_1100;
