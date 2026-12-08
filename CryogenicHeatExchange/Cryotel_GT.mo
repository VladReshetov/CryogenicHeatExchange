within CryogenicHeatExchange;

model Cryotel_GT
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  // Parameters
  parameter SI.Temperature T_start = 293.15 "Initial temperature used for start value at the thermal port (K)";
  parameter SI.Temperature initial_temperature = T_start "Deprecated alias for T_start (kept for backward-compatible parameterization)" annotation(
    Dialog(enable = false));
  parameter SI.Temperature T_shutdown = 320 "Temperature above which cooling is clamped to a constant value (K)";
  parameter SI.Temperature T_minCurve = 37.5 "Minimum temperature for which the polynomial cooling curve is applied (K)";
  parameter SI.HeatFlowRate Q_coolingHighT = 20 "Maximum cooling heat flow when enabled (W). Positive heat flow is absorbed by the cooler.";
  parameter Boolean onOff_default = true "Default enable state used if onOff input is left unconnected";
  // Numerical protection (prevents polynomial overflow for extreme/unphysical temperatures)
  parameter SI.Temperature T_evalMin = 1.0 "Lower clamp for internal polynomial evaluation temperature (K)";
  parameter SI.Temperature T_evalMax = 1000.0 "Upper clamp for internal polynomial evaluation temperature (K)";
  // Polynomial coefficients for cooling heat flow as a function of temperature
  //
  // The cooling curve is defined by a 6th order polynomial in T (K) over:
  //   T_minCurve <= T <= T_shutdown
  //
  // Outside the curve range:
  //   - For T < T_minCurve: cooling is set to 0 W (curve not valid)
  //   - For T > T_shutdown: cooling is set to Q_coolingHighT
  //
  // IMPORTANT (sign convention):
  //   HeatPort sign convention: Positive port.Q_flow flows INTO this component.
  //   A cryocooler removing heat from the attached cold stage therefore imposes
  //   a POSITIVE port.Q_flow when enabled (the cooler absorbs heat).
  parameter Real a6 = -3.45405316397915E-12 "Polynomial coefficient for T^6";
  parameter Real a5 = 3.25659006659186E-09 "Polynomial coefficient for T^5";
  parameter Real a4 = -1.22193653902546E-06 "Polynomial coefficient for T^4";
  parameter Real a3 = 2.30264128692295E-04 "Polynomial coefficient for T^3";
  parameter Real a2 = -2.35072748195463E-02 "Polynomial coefficient for T^2";
  parameter Real a1 = 1.57694293491676E+00 "Polynomial coefficient for T^1";
  parameter Real a0 = -3.61308456851331E+01 "Polynomial coefficient for T^0";
  // Public Variables (accessible for initialization)
  SI.Temperature T(start = T_start, displayUnit = "K") "Temperature at the cooler heat port (K)";
  // Ports
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port annotation(
    Placement(transformation(extent = {{90, -10}, {110, 10}}, rotation = 0)));
  // Inputs
  Modelica.Blocks.Interfaces.BooleanInput onOff(start = true) "Enable signal: true = cooler enabled, false = disabled" annotation(
    Placement(transformation(extent = {{-140, -20}, {-100, 20}}, rotation = 0)));
protected
  // Internal helper variables
  Boolean onOff_internal(start = onOff_default) "Effective enable signal (uses default if input is not connected)";
  SI.Temperature T_eval "Clamped temperature used internally for polynomial evaluation (K)";
  SI.HeatFlowRate Q_cooling_poly "Polynomial cooling heat flow (W) (may be outside limits before clamping)";
  SI.HeatFlowRate Q_cooling_cmd "Commanded cooling heat flow (clamped, non-negative) (W)";
  SI.HeatFlowRate Q_flow_command "Commanded heat flow rate assigned to port.Q_flow (W). Positive = heat absorbed by cooler.";
equation
// Parameter sanity checks (runtime, to catch invalid GUI/script setups)
  assert(noEvent(Q_coolingHighT >= 0), "Invalid parameterization: Q_coolingHighT must be >= 0.", AssertionLevel.error);
  assert(noEvent(T_evalMax > T_evalMin), "Invalid parameterization: T_evalMax must be > T_evalMin.", AssertionLevel.error);
  assert(noEvent(T_shutdown >= T_minCurve), "Invalid parameterization: T_shutdown must be >= T_minCurve.", AssertionLevel.error);
// Optional input handling (robust if input is left unconnected)
//
// OpenModelica restriction:
//   cardinality() must appear only in the condition of an if-equation/statement
//   (or in an assert()).
  if cardinality(onOff) == 0 then
    onOff_internal = onOff_default;
  else
    onOff_internal = onOff;
  end if;
// Port connection handling
//
// If the port is left unconnected, provide a benign standalone behavior:
//   - hold the port temperature at T_start
//   - do not exchange heat
  if cardinality(port) == 0 then
    port.T = T_start;
    port.Q_flow = 0.0;
    T = port.T;
    T_eval = min(max(T, T_evalMin), T_evalMax);
    Q_cooling_poly = 0.0;
    Q_cooling_cmd = 0.0;
    Q_flow_command = 0.0;
  else
// The port temperature is the model temperature (algebraic assignment).
    T = port.T;
// Clamp evaluation temperature for numerical robustness.
    T_eval = min(max(T, T_evalMin), T_evalMax);
// Cooling curve (heat flow absorbed by cooler), evaluated from coefficients.
// Use Horner form for improved numerical robustness.
    Q_cooling_poly = ((((((a6*T_eval + a5)*T_eval + a4)*T_eval + a3)*T_eval + a2)*T_eval + a1)*T_eval + a0);
// Cooling command logic:
// - Disabled: Q_cooling_cmd = 0
// - Enabled:
//   - T > T_shutdown: clamp to Q_coolingHighT
//   - T_minCurve <= T <= T_shutdown: use polynomial, clamped to [0, Q_coolingHighT]
//   - T < T_minCurve: 0 (curve not valid below this temperature)
    if onOff_internal then
      Q_cooling_cmd = if noEvent(T > T_shutdown) then Q_coolingHighT else if noEvent(T >= T_minCurve) then max(0.0, min(Q_coolingHighT, Q_cooling_poly)) else 0.0;
    else
      Q_cooling_cmd = 0.0;
    end if;
// Apply commanded heat flow at the heat port:
// Positive port.Q_flow means heat is absorbed by the cooler from the connected node.
    Q_flow_command = Q_cooling_cmd;
    port.Q_flow = Q_flow_command;
  end if;
// Basic sanity checks
//
// 1) Cooling command must never be negative (by construction, but keep assertion).
  assert(noEvent(Q_cooling_cmd >= 0), "Internal error: negative cooling heat flow computed.", AssertionLevel.error);
// 2) The commanded heat flow must not exceed configured maximum.
  assert(noEvent(Q_flow_command <= Q_coolingHighT + 1e-6), "Internal error: commanded heat flow exceeds configured maximum.", AssertionLevel.error);
// 3) Numerical robustness guard: warn if the port temperature is far outside expected range.
  assert(noEvent((T >= 0) and (T <= 2000)), "Cryotel_GT: port temperature is outside a physically reasonable range (0..2000 K).", AssertionLevel.warning);
  annotation(
    Documentation(info = "<html><head></head><body><p>
        This model represents a simplified thermal interface for the CryoTel® GT cryocooler.
        The cooler is controlled by a Boolean enable signal and imposes a heat flow rate at a
        single thermal port as a function of the port temperature.
      </p>

      <p>
        <b>Important sign convention:</b> In Modelica heat transfer, positive
        <code>port.Q_flow</code> flows <i>into</i> the component. A cryocooler removing
        heat from the connected cold stage therefore applies a <b>positive</b>
        <code>port.Q_flow</code> when enabled (the cooler absorbs heat from the node).
      </p>

      <p><b>Control logic</b></p>
      <ul>
        <li><b>Disabled</b> (<code>onOff = false</code>): <code>port.Q_flow = 0</code>.</li>
        <li><b>Enabled</b> (<code>onOff = true</code>): the model removes heat from the connected thermal node by absorbing heat at the port (<code>port.Q_flow &gt;= 0</code>).</li>
        <li>For <code>T &gt; T_shutdown</code>: cooling is clamped to <code>Q_coolingHighT</code>.</li>
        <li>For <code>T_minCurve ≤ T ≤ T_shutdown</code>: a 6th-order polynomial is used and clamped to <code>[0, Q_coolingHighT]</code>.</li>
        <li>For <code>T &lt; T_minCurve</code>: cooling is set to 0 W (curve not valid below this temperature).</li>
      </ul>

      <p><b>Implementation notes</b></p>
      <ul>
        <li>
          If <code>onOff</code> is left unconnected, a default value
          (<code>onOff_default</code>) is used to avoid underdetermined initialization.
        </li>
        <li>
          If <code>port</code> is left unconnected, the model enforces <code>port.T = T_start</code>
          and <code>port.Q_flow = 0</code> to provide a benign standalone behavior.
        </li>
        <li>
          The internal polynomial evaluation uses a clamped temperature
          (<code>T_eval</code>) and Horner form to improve numerical robustness.
        </li>
        <li>
          OpenModelica requires <code>cardinality()</code> to appear only in the condition of an
          <code>if</code>-equation/statement (or in an <code>assert</code>), therefore optional
          connector logic is implemented using <code>if</code>-equations.
        </li>
        <li>
          <b>Compiler warning fix:</b> The HTML entity for \"less-than-or-equal\" is
          <code>&amp;le;</code>. A previous version used <code>\le;</code> inside this documentation
          string, which introduces an invalid Modelica escape sequence (<code>\l</code>) and triggers
          an OpenModelica lexer warning. This model uses the correct HTML entity.
        </li>
      </ul>
      <p><b>Reference:</b> <br><br></p><p>Sunpower, Inc. (AMETEK), <i>CryoTel® GT and GTLT Stirling Cryocoolers: Specification &amp; Performance Curve</i>, Athens, OH. <a href=\"https://www.sunpowerinc.com/Cryocoolers-Products/CryoTel-Cryocoolers-Products/CryoTel-GT-and-GTLT\">Product page</a>. Additional operating and research references:</p>
      <ol>
        <li>Sunpower, Inc., <i>Installation and Operation Manual for the CryoTel® GT Cryocooler and Gen II Controller</i>, Rev. 8, Athens, OH, 2016; see also <i>CryoTel® Family Free-Piston Stirling Cryocoolers Operating Instructions</i>, Version 5, 2010.</li>
        <li>Sunpower, Inc., <i>CryoTel® Cryocoolers Integral Series Product Brochure</i>, 2021.</li>
        <li>Kotsubo, V., et al., <i>The GTLT cryocooler, a low temperature variant of CryoTel® GT</i>, <i>IOP Conference Series: Materials Science and Engineering</i>, vol. 1240, no. 1, 2022, 012126. DOI: <a href=\"https://doi.org/10.1088/1757-899X/1240/1/012126\">10.1088/1757-899X/1240/1/012126</a>.</li>
        <li>McKinley, I. M., Johnson, D. L., and Rodriguez, J. I., <i>Thermal Vacuum Performance and Characterization Testing of the Sunpower CryoTel GT Cryocooler</i>, <i>Cryocoolers 24</i>, International Cryocooler Conference, 2026, pp. 179-188. <a href=\"https://cryocooler.org/resources/Documents/C24/179.pdf\">Paper</a>.</li>
      </ol>
      <p><br></p>
      </body></html>"),
    Diagram(coordinateSystem(initialScale = 0.1), graphics = {Rectangle(fillColor = {159, 159, 223}, pattern = LinePattern.None, fillPattern = FillPattern.Backward, extent = {{-100, 100}, {100, -101}}), Line(points = {{-52, 0}, {56, 0}}, color = {191, 0, 0}, thickness = 0.5), Text(extent = {{0, 0}, {-100, -100}}, textString = "K"), Polygon(lineColor = {191, 0, 0}, fillColor = {191, 0, 0}, fillPattern = FillPattern.Solid, points = {{52, -20}, {52, 20}, {90, 0}, {52, -20}})}),
    Icon(coordinateSystem(extent = {{-100, -100}, {100, 100}}, preserveAspectRatio = true, initialScale = 0.1, grid = {2, 2}), graphics = {Rectangle(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Text(textColor = {52, 152, 219}, extent = {{-121, 162}, {119, 102}}, textString = "%name"), Text(origin = {-12, -24}, textColor = {52, 152, 219}, extent = {{0, 0}, {-82, -78}}, textString = "GT"), Line(points = {{0, -60}, {0, 60}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, -30}, {52, 30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{-52, 30}, {52, -30}}, color = {52, 152, 219}, thickness = 6), Line(points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 180, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 60, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 240, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 120, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {12, 47}}, color = {52, 152, 219}, thickness = 4), Line(rotation = 300, points = {{0, 35}, {-12, 47}}, color = {52, 152, 219}, thickness = 4)}),
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6, Interval = 0.002));
end Cryotel_GT;
