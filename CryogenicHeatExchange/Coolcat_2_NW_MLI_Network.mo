within CryogenicHeatExchange;

model Coolcat_2_NW_MLI_Network "MLI model as an explicit multilayer radiation + spacer-conduction network"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter Integer n(min = 2) = 10 "Number of layers";
  parameter Modelica.Units.SI.Area SurfaceArea(displayUnit = "m2") = 1 "Outside surface area";
  parameter Modelica.Units.SI.Temperature initial_temperature(displayUnit = "K") = 293.15;
  parameter Boolean use_variable_properties = true "If true, evaluate eps(T) and dg(T) from actual adjacent-layer temperatures";
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a annotation(
    Placement(visible = true, transformation(origin = {-80, 0}, extent = {{-26, -26}, {26, 26}}, rotation = 0), iconTransformation(origin = {-112, 0}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b annotation(
    Placement(visible = true, transformation(origin = {80, 0}, extent = {{-26, -26}, {26, 26}}, rotation = 0), iconTransformation(origin = {112, -2}, extent = {{-12, -12}, {12, 12}}, rotation = 0)));
protected
  // -------------------------------------------------------------------------
  // Material models
  // -------------------------------------------------------------------------
  // Hemispherical emissivity fit for double-sided aluminized polyester.
  // User-provided coefficients:
  //   eps(T) = a + b*T + c*T^2  (T in K)
  parameter Real eps_a = 0.012 "Emissivity fit intercept";
  parameter Real eps_b = 4.5e-5 "Emissivity fit linear coefficient (1/K)";
  parameter Real eps_c = 7.0e-8 "Emissivity fit quadratic coefficient (1/K^2)";
  // Spacer conduction between layers is modeled as an effective heat-transfer
  // coefficient dg(T) [W/(m2.K)] (per unit area). For convenience we express a
  // base coefficient dg_base(T) and scale by n to preserve historical behavior:
  //   dg(T) = dg_base(T) * n
  //
  // dg_base(T) is modeled as a power law in temperature:
  //   dg_base(T) = dg_k * T^dg_m
  // where T is the mean temperature of the layer pair.
  parameter Real dg_k = 1.5164793257680264e-6 "dg_base(T)=dg_k*T^dg_m; units: W/(m2.K)/K^dg_m";
  parameter Real dg_m = 1.3233333333333333 "dg_base temperature exponent";
  // Numerics / safety clamps
  parameter SI.Temperature T_eps_ref = initial_temperature "Reference temperature when use_variable_properties=false";
  parameter Real eps_min(min = 0, max = 1) = 1e-6 "Lower clamp for emissivity";
  parameter Real eps_max(min = 0, max = 1) = 0.999999 "Upper clamp for emissivity";
  // Emissivity used by the simplified (constant-property) mode.
  final parameter Real emissivity_ref = min(eps_max, max(eps_min, eps_a + eps_b*T_eps_ref + eps_c*T_eps_ref*T_eps_ref)) "Emissivity coefficient (evaluated at T_eps_ref)";
  parameter Modelica.Units.SI.HeatCapacity CL = 0.0224*SurfaceArea*1300 "Heat capacity of individual layer";
  parameter Real Gr_ref(unit = "m2") = SurfaceArea*emissivity_ref/(2 - emissivity_ref) "Net radiation conductance in constant-property mode (see docu)";
  // dg_base evaluated at representative temperature (constant-property mode only).
  final parameter SI.CoefficientOfHeatTransfer dg_base_ref = dg_k*(T_eps_ref^dg_m) "Base dg at T_eps_ref";
  parameter SI.CoefficientOfHeatTransfer dg_ref = dg_base_ref*n "Effective dg between layers (constant-property mode only)";
  Modelica.Thermal.HeatTransfer.Components.HeatCapacitor FoilSheet[n](each C = CL, each T(start = initial_temperature));
  // Variable-property mode: one combined gap model per layer pair.
  CryogenicHeatExchange.MLI_Gap_RadCond gap[n - 1](each SurfaceArea = SurfaceArea, each n_layers = n, each eps_a = eps_a, each eps_b = eps_b, each eps_c = eps_c, each eps_min = eps_min, each eps_max = eps_max, each dg_k = dg_k, each dg_m = dg_m) if use_variable_properties;
  // Constant-property mode (legacy)
  Modelica.Thermal.HeatTransfer.Components.BodyRadiation RadiativeLink[n - 1](each Gr = Gr_ref) if not use_variable_properties;
  Modelica.Thermal.HeatTransfer.Components.ThermalConductor spacer[n - 1](each G = dg_ref*SurfaceArea) if not use_variable_properties;
equation
  assert(noEvent(n >= 2), "Coolcat_2_NW_MLI_Network: parameter n must be >= 2 because the model contains n-1 inter-layer gaps.");
  for i in 1:n loop
    if i == 1 then
      connect(port_a, FoilSheet[i].port);
    end if;
    if i > 1 then
      if use_variable_properties then
        connect(FoilSheet[i - 1].port, gap[i - 1].port_a);
        connect(gap[i - 1].port_b, FoilSheet[i].port);
      else
        connect(FoilSheet[i - 1].port, RadiativeLink[i - 1].port_a);
        connect(FoilSheet[i - 1].port, spacer[i - 1].port_a);
        connect(RadiativeLink[i - 1].port_b, FoilSheet[i].port);
        connect(spacer[i - 1].port_b, FoilSheet[i].port);
      end if;
    end if;
    if i == n then
      connect(FoilSheet[i].port, port_b);
    end if;
  end for;
  annotation(
    Placement(visible = true, transformation(origin = {40.4949, 65.01690000000001}, extent = {{-12, -12}, {12, 12}}, rotation = 0)),
    Diagram,
    Documentation(info = "<html>
<p>This model represents a multilayer insulation blanket as a one-dimensional stack of lumped foil layers coupled by parallel radiation and spacer-conduction paths. Use it when the temperatures of the individual layers and their thermal storage should be represented explicitly rather than collapsed into a single steady-state heat-leak relation.</p>
<h4>Model</h4>
<p>The stack contains <code>n</code> foil heat capacities in series, with <code>n - 1</code> identical inter-layer gaps. Each foil is modeled as a lumped heat capacitor with heat capacity <code>CL</code>. The first foil is connected to <code>port_a</code> and the last foil to <code>port_b</code>.</p>
<p>In variable-property mode, each gap evaluates its properties at the arithmetic mean of the adjacent foil temperatures. For gap <code>i</code>, with temperatures <code>T_i</code> and <code>T_(i+1)</code>:</p>
<pre>
T_mean = (T_i + T_(i+1)) / 2
eps(T_mean) = clamp(eps_a + eps_b*T_mean + eps_c*T_mean^2, eps_min, eps_max)
Gr(T_mean) = SurfaceArea*eps(T_mean) / (2 - eps(T_mean))
dg_base(T_mean) = dg_k*max(1e-12 K, T_mean)^dg_m
G_cond(T_mean) = SurfaceArea*n*dg_base(T_mean)
Q_i = G_cond(T_mean)*(T_i - T_(i+1))
      + Gr(T_mean)*sigma*(T_i^4 - T_(i+1)^4)
</pre>
<p>The conductive and radiative terms act in parallel across each gap. Radiation assumes two identical gray surfaces with view factor equal to one. The total heat transfer and layer temperatures emerge from the series network and the foil heat-capacity dynamics.</p>
<p>When <code>use_variable_properties = false</code>, emissivity and spacer conductance are held at values evaluated at <code>T_eps_ref</code>. The model then uses a <code>BodyRadiation</code> element and a <code>ThermalConductor</code> in parallel for each gap.</p>
<h4>Connectors and key parameters</h4>
<ul>
<li><code>port_a</code> connects to the first foil layer and <code>port_b</code> connects to the last foil layer. Heat flows from port_a toward port_b when the port_a-side layer is hotter.</li>
<li><code>n</code> is the number of foil layers; there are <code>n - 1</code> gaps. The spacer coefficient in each gap is scaled by <code>n</code>.</li>
<li><code>SurfaceArea</code> is the common area used for each gap and for the default layer heat capacity.</li>
<li><code>initial_temperature</code> sets the starting temperature attribute of every foil layer. It is also the default reference temperature for constant-property mode.</li>
<li><code>use_variable_properties</code> selects temperature-dependent gap properties or the constant-property network.</li>
<li><code>eps_a</code>, <code>eps_b</code>, and <code>eps_c</code> define the dimensionless emissivity polynomial, with temperature in kelvin. <code>eps_min</code> and <code>eps_max</code> bound the evaluated emissivity.</li>
<li><code>dg_k</code> and <code>dg_m</code> define the effective spacer-conduction power law. The base coefficient has units of W/(m<sup>2</sup>.K); it is multiplied by <code>n</code> and the gap area.</li>
<li><code>CL</code> is the heat capacity of each foil layer. Its default is <code>0.0224*SurfaceArea*1300</code>.</li>
</ul>
<h4>Validity range</h4>
<p>The model requires at least two layers and asserts when <code>n &lt; 2</code>. Variable-property gaps clamp emissivity to the configured bounds, use a small positive temperature floor in the spacer power law, and issue a warning if either gap temperature is below zero kelvin.</p>
<h4>References</h4>
<p>Performance context: RUAG Space GmbH, <i>Thermal Insulation Products</i>, footer identifier 05/14, p. 9, Coolcat 2 NW. The catalogue presents heat-flux entries with greater-than signs; they are thresholds rather than exact measured predictions.</p>
<h4>See also</h4>
<ul>
<li><a href='modelica://CryogenicHeatExchange.MLI_Gap_RadCond'>MLI_Gap_RadCond</a> for the temperature-dependent combined radiation and spacer-conduction gap element.</li>
<li><a href='modelica://CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical'>Coolcat_2_NW_MLI_Empirical</a> for a compact empirical heat-flux model.</li>
</ul>
</html>"),
    experiment(StartTime = 0, StopTime = 10000, Tolerance = 1e-06, Interval = 20),
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-69.5, 50.56}, lineColor = {52, 152, 219}, extent = {{-75, 75}, {200, 0}}, textString = "%name"), Rectangle(origin = {-19.7445, 19.0476}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-42.0441, 38.3275}, {42.0441, -38.3275}}), Rectangle(origin = {-9.29152, 6.73635}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-42.5087, 41.5796}, {42.5087, -41.5796}}), Rectangle(origin = {3.83275, -9.63995}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-43.3217, 45.18}, {43.3217, -45.18}}), Rectangle(origin = {19.1638, -25.5517}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-42.8571, 42.5087}, {42.8571, -42.5087}}), Rectangle(origin = {-33.3333, 33.5656}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-40.0697, 38.2114}, {40.0697, -38.2114}}), Text(origin = {-2.84, -42.26}, lineColor = {52, 152, 219}, extent = {{-60, 60}, {75, -75}}, textString = "S=%SurfaceArea"), Text(origin = {13.16, -62.26}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, extent = {{-53.89, 93}, {24.12, 59}}, textString = "n=%n")}));
end Coolcat_2_NW_MLI_Network;
