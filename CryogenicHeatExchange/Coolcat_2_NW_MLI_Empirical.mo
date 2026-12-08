// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

model Coolcat_2_NW_MLI_Empirical
  "Coolcat 2 NW: calibrated lumped-parameter MLI heat-transfer model"

  import Modelica.Units.SI;
  extends Modelica.Thermal.HeatTransfer.Interfaces.Element1D;

  parameter Integer N(min = 1) = 20 "Number of aluminized reflector foils";
  parameter SI.Area A(min = 0, displayUnit = "m2") = 1
    "Effective blanket surface area";
  parameter Integer n(min = 1) = N "Legacy alias for N";
  parameter SI.Area SurfaceArea(min = 0, displayUnit = "m2") = A
    "Legacy alias for A";
  parameter Real f_D(min = 0) = 1.0
    "Design allowance factor (1.0 = nominal)";
  parameter Boolean useExactCalibration = true
    "Compute B, C, and R from three catalogue flux thresholds";

  parameter SI.HeatFlux B_nom = 0.391 "Rounded bypass coefficient";
  parameter SI.HeatFlux C_nom = 2.372 "Rounded conduction coefficient";
  parameter SI.HeatFlux R_nom = 4.091 "Rounded interlayer radiation coefficient";

  parameter SI.HeatFlux B(fixed = false) "Active bypass coefficient";
  parameter SI.HeatFlux C(fixed = false) "Active conduction coefficient";
  parameter SI.HeatFlux R(fixed = false) "Active interlayer radiation coefficient";

protected
  constant Real dT2_ref = 300.0^2 - 77.0^2;
  constant Real dT4_ref = 300.0^4 - 77.0^4;
  constant Real a_cal = (77.0^2 - 4.2^2) / dT2_ref;
  constant Real b_cal = (77.0^4 - 4.2^4) / dT4_ref;

public
  SI.Temperature T_h "Temperature at port_a";
  SI.Temperature T_c "Temperature at port_b";
  SI.HeatFlux q_c "Spacer and contact conduction heat flux";
  SI.HeatFlux q_r "Interlayer radiation heat flux";
  SI.HeatFlux q_b "Effective bypass heat flux";
  SI.HeatFlux q_nom "Signed nominal total heat flux from port_a to port_b";
  SI.HeatFlux q_flux "Nonnegative heat-flux magnitude";
  SI.Temperature T_hot "Hot-side temperature diagnostic";
  SI.Temperature T_cold "Cold-side temperature diagnostic";
  SI.Temperature T_hot_pow "Nonnegative hot-side temperature diagnostic";
  SI.Temperature T_cold_pow "Nonnegative cold-side temperature diagnostic";
  SI.TemperatureDifference dT_abs "Absolute boundary temperature difference";
  SI.HeatFlux F = q_flux "Legacy alias for q_flux";

initial equation
  if useExactCalibration then
    C = 10.0 * (0.020 - b_cal * 1.00) / (a_cal - b_cal);
    R = (1.00 - 0.55 - C * (1.0 / 10.0 - 1.0 / 40.0))
      / (1.0 / 11.0 - 1.0 / 41.0);
    B = 1.00 - C / 10.0 - R / 11.0;
  else
    B = B_nom;
    C = C_nom;
    R = R_nom;
  end if;

equation
  assert(noEvent(n >= 1),
    "Coolcat_2_NW_MLI_Empirical: n must be >= 1.", AssertionLevel.error);
  assert(noEvent(SurfaceArea > 0),
    "Coolcat_2_NW_MLI_Empirical: SurfaceArea must be > 0.", AssertionLevel.error);
  assert(noEvent(f_D >= 0),
    "Coolcat_2_NW_MLI_Empirical: f_D must be >= 0.", AssertionLevel.error);
  assert(noEvent(B >= 0 and C >= 0 and R >= 0),
    "Coolcat_2_NW_MLI_Empirical: calibrated coefficients must be nonnegative.", AssertionLevel.error);

  T_h = port_a.T;
  T_c = port_b.T;
  T_hot = noEvent(max(T_h, T_c));
  T_cold = noEvent(min(T_h, T_c));
  T_hot_pow = noEvent(max(0, T_hot));
  T_cold_pow = noEvent(max(0, T_cold));
  dT_abs = abs(T_h - T_c);

  q_c = (C / n) * ((T_h^2 - T_c^2) / dT2_ref);
  q_r = (R / (n + 1)) * ((T_h^4 - T_c^4) / dT4_ref);
  q_b = B * ((T_h^4 - T_c^4) / dT4_ref);
  q_nom = q_c + q_r + q_b;
  q_flux = noEvent(abs(q_nom));
  Q_flow = f_D * SurfaceArea * q_nom;

  annotation(
    Placement(visible = true, transformation(origin = {40.4949, 65.01690000000001}, extent = {{-12, -12}, {12, 12}}, rotation = 0)),
    Diagram,
    Documentation(info = "<html>
<h4>Overview</h4>
<p>
  <code>Coolcat_2_NW_MLI_Empirical</code> is a steady-state, lumped-parameter heat-transfer component for
  multi-layer insulation blankets made from <b>RUAG Space / Beyond Gravity Coolcat 2 NW</b>:
  double-sided aluminized polyester reflector foils alternating with binder-free non-woven polyester spacers.
  In the equations below, <code>n</code> corresponds to reflector count <i>N</i>, and
  <code>SurfaceArea</code> corresponds to effective blanket area <i>A</i>.
</p>

<h4>Physical Formulation</h4>
<p>
  The signed nominal heat flux <i>q</i><sub>nom</sub> (W/m<sup>2</sup>) between boundary temperatures
  <i>T</i><sub>h</sub> = <code>port_a.T</code> and <i>T</i><sub>c</sub> = <code>port_b.T</code> is the sum
  of three parallel heat-transfer mechanisms:
</p>
<ul>
  <li><b>Spacer and contact conduction (<i>q</i><sub>c</sub>):</b> scales inversely with reflector count (1/<i>N</i>) and with the squared-temperature difference, consistent with effective spacer conductivity proportional to temperature.</li>
  <li><b>Interlayer radiation (<i>q</i><sub>r</sub>):</b> scales inversely with the number of radiative gaps (<i>N</i> + 1) and with the fourth-power temperature difference, assuming constant surface emissivity.</li>
  <li><b>Effective bypass contribution (<i>q</i><sub>b</sub>):</b> represents weakly layer-dependent edge, seam, compression, and test-system losses using fourth-power temperature scaling.</li>
</ul>
<pre>
q_c = (C / n) * ((T_h^2 - T_c^2) / (300^2 - 77^2))
q_r = (R / (n + 1)) * ((T_h^4 - T_c^4) / (300^4 - 77^4))
q_b = B * ((T_h^4 - T_c^4) / (300^4 - 77^4))
q_nom = q_c + q_r + q_b
Q_flow = f_D * SurfaceArea * q_nom
</pre>
<p>
  <code>Q_flow</code> is signed positive from <code>port_a</code> to <code>port_b</code> and is antisymmetric
  when the boundary temperatures are exchanged. <code>q_flux</code> and its legacy alias <code>F</code> are
  nonnegative magnitudes. The design allowance <code>f_D</code> scales heat flow without changing the nominal
  heat-flux diagnostics.
</p>

<h4>Calibration</h4>
<p>
  With <code>useExactCalibration = true</code>, coefficients <i>B</i>, <i>C</i>, and <i>R</i> are solved at
  initialization to reproduce three numeric thresholds without coefficient-rounding drift. The manufacturer's
  catalogue prints these values with a greater-than sign; this provisional calibration treats the thresholds as
  equality targets and does not claim exact agreement with the unreported measured fluxes:
</p>
<ul>
  <li>300 K to 77 K, 10 reflectors: &gt; 1.00 W/m<sup>2</sup></li>
  <li>300 K to 77 K, 40 reflectors: &gt; 0.55 W/m<sup>2</sup></li>
  <li>77 K to approximately 4 K, 10 reflectors: &gt; 0.02 W/m<sup>2</sup> (the calculation uses 4.2 K)</li>
</ul>
<p>
  With <code>useExactCalibration = false</code>, the rounded provisional values are used:
  <i>B</i> = 0.391 W/m<sup>2</sup>, <i>C</i> = 2.372 W/m<sup>2</sup>, and
  <i>R</i> = 4.091 W/m<sup>2</sup>.
</p>

<h4>Assumptions and Validity Envelope</h4>
<ul>
  <li><b>Reflector count:</b> calibrated/validated over <i>N</i> = 10 to 40 reflector foils; spacers are not counted.</li>
  <li><b>Installed density:</b> assumes the nominal reference density of approximately 3333.3 m<sup>-1</sup> (3 mm installation space per 10 reflectors); compression effects are not modeled.</li>
  <li><b>Vacuum regime:</b> assumes high vacuum comparable to catalogue conditions; residual-gas conduction is omitted.</li>
  <li><b>Quasi-steady response:</b> foil and spacer thermal capacitance is neglected; connect external <code>HeatCapacitor</code> components to represent transient cooldown lag.</li>
  <li><b>Known threshold comparison:</b> at 20 reflectors, the warm-stage prediction is approximately 0.704 W/m<sup>2</sup>, which is 0.046 W/m<sup>2</sup> (6.1% of the printed threshold) below the catalogue's &gt; 0.750 W/m<sup>2</sup> entry. The actual measured flux is not specified.</li>
</ul>

<h4>Reference</h4>
<p><b>Reference:</b> RUAG Space GmbH, <i>Thermal Insulation Products</i>, product catalogue, footer identifier 05/14 (May 2014; PDF metadata creation date 3 June 2014), p. 9, <i>Coolcat 2 NW</i> (Insulation Performance). The catalogue gives heat fluxes as greater-than thresholds, measured under laboratory vacuum below 1 &times; 10<sup>-3</sup> Pa, and recommends a sizing factor of 1.3-1.5 for good design, installation, and vacuum. The thresholds are provisionally treated as equality targets in the calibration described in <i>RUAG MLI REPORT.md</i>, <i>Physics-Based Interpolation of Coolcat 2 NW Multi-Layer Insulation Heat-Flux Data</i> (3 December 2026).</p>
</html>"),
    experiment(StartTime = 0, StopTime = 10000, Tolerance = 1e-6, Interval = 20),
    Icon(
      coordinateSystem(initialScale = 0.1),
      graphics = {
        Text(origin = {4.49659, 2.55701}, lineColor = {52, 152, 219}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "%name"),
        Rectangle(origin = {-19.7445, 19.0476}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-42.0441, 38.3275}, {42.0441, -38.3275}}),
        Rectangle(origin = {-9.29152, 6.73635}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-42.5087, 41.5796}, {42.5087, -41.5796}}),
        Rectangle(origin = {3.83275, -9.63995}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-43.3217, 45.18}, {43.3217, -45.18}}),
        Rectangle(origin = {19.1638, -25.5517}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-42.8571, 42.5087}, {42.8571, -42.5087}}),
        Rectangle(origin = {-33.3333, 33.5656}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, extent = {{-40.0697, 38.2114}, {40.0697, -38.2114}}),
        Text(origin = {39.16, -50.26}, lineColor = {52, 152, 219}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "S=%SurfaceArea", fontSize = 100),
        Text(origin = {39.16, -24.2615}, lineColor = {52, 152, 219}, extent = {{-53.89, 93}, {54.12, 83}}, textString = "n=%n", fontSize = 100)
      }
    )
  );
end Coolcat_2_NW_MLI_Empirical;
