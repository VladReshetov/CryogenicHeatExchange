within CryogenicHeatExchange;

model MLI_Gap_RadCond "Combined radiation + spacer conduction link for MLI gaps with temperature-dependent properties"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;
  extends Element1D;
  // ---------------------------------------------------------------------------
  // Geometry / stacking
  // ---------------------------------------------------------------------------
  parameter SI.Area SurfaceArea(min = 0, displayUnit = "m2") = 1 "Gap surface area (m2)";
  parameter Integer n_layers(min = 1) = 10 "Total number of foil layers in the stack (used for historical dg scaling)";
  // ---------------------------------------------------------------------------
  // Emissivity model (double-sided aluminized polyester)
  // ---------------------------------------------------------------------------
  parameter Real eps_a = 0.012 "Emissivity fit intercept";
  parameter Real eps_b = 4.5e-5 "Emissivity fit linear coefficient (1/K)";
  parameter Real eps_c = 7.0e-8 "Emissivity fit quadratic coefficient (1/K^2)";
  parameter Real eps_min(min = 0, max = 1) = 1e-6 "Lower clamp for emissivity";
  parameter Real eps_max(min = 0, max = 1) = 0.999999 "Upper clamp for emissivity";
  // ---------------------------------------------------------------------------
  // Spacer conduction model
  // ---------------------------------------------------------------------------
  // dg_base(T) = dg_k * T^dg_m   [W/(m2.K)]
  // dg(T)      = n_layers * dg_base(T)
  parameter Real dg_k = 1.5164793257680264e-6 "dg_base(T)=dg_k*T^dg_m; units: W/(m2.K)/K^dg_m";
  parameter Real dg_m = 1.3233333333333333 "dg_base temperature exponent";
protected
  SI.Temperature T1 = port_a.T;
  SI.Temperature T2 = port_b.T;
  SI.Temperature T_mean;
  Real eps_raw;
  Real eps;
  SI.Area Gr;
  SI.CoefficientOfHeatTransfer dg_base;
  SI.CoefficientOfHeatTransfer dg;
  SI.ThermalConductance G_cond;
equation
// Use the mean temperature of the pair for property evaluation.
  T_mean = 0.5*(T1 + T2);
// Warn if negative Kelvin temperatures appear.
  assert(noEvent(T1 >= 0 and T2 >= 0), "MLI_Gap_RadCond: port temperatures are negative (Kelvin). Check your connections/units.", AssertionLevel.warning);
// Emissivity polynomial + clamp.
  eps_raw = eps_a + eps_b*T_mean + eps_c*T_mean*T_mean;
  eps = min(eps_max, max(eps_min, eps_raw));
// Radiation link (two identical surfaces, view factor ~ 1):
//   Gr = A*eps/(2-eps)
  Gr = SurfaceArea*eps/(2 - eps);
// Spacer conduction link.
// Clamp T_mean away from zero to avoid pow() issues when dg_m is non-integer.
  dg_base = dg_k*(max(1e-12, T_mean)^dg_m);
  dg = dg_base*n_layers;
  G_cond = dg*SurfaceArea;
// Net heat flow from port_a to port_b.
  Q_flow = G_cond*(T1 - T2) + Gr*Modelica.Constants.sigma*(T1^4 - T2^4);
  annotation(
    Documentation(info = "<html><head></head><body><p dir=\"ltr\" data-path-to-node=\"0\" style=\"font-family: Google Sans Text, sans-serif !important; line-height: 1.15 !important; margin-top: 0px !important; margin-left: 0px !important; margin-right: 0px !important;\"><code data-path-to-node=\"0\" data-index-in-node=\"0\" style=\"font-family: Google Sans Text, sans-serif !important; line-height: 1.15 !important; margin-top: 0px !important; margin-left: 0px !important; margin-right: 0px !important;\">MLI_Gap_RadCond</code> is a Modelica 1D thermal heat-transfer component (<code data-path-to-node=\"0\" data-index-in-node=\"66\" style=\"font-family: Google Sans Text, sans-serif !important; line-height: 1.15 !important; margin-top: 0px !important; margin-left: 0px !important; margin-right: 0px !important;\">extends Element1D</code>) that models combined <b data-path-to-node=\"0\" data-index-in-node=\"106\" style=\"font-family: Google Sans Text, sans-serif !important; line-height: 1.15 !important; margin-top: 0px !important; margin-left: 0px !important; margin-right: 0px !important;\">radiative</b> and <b data-path-to-node=\"0\" data-index-in-node=\"120\" style=\"font-family: Google Sans Text, sans-serif !important; line-height: 1.15 !important; margin-top: 0px !important; margin-left: 0px !important; margin-right: 0px !important;\">spacer-conductive</b> heat transfer across a single gap between two adjacent foil layers in a Multilayer Insulation (MLI) blanket.</p><p><!--StartFragment--><!--EndFragment--></p><p dir=\"ltr\" data-path-to-node=\"1\" style=\"font-family: Google Sans Text, sans-serif !important; line-height: 1.15 !important; margin-top: 0px !important; margin-left: 0px !important; margin-right: 0px !important;\">Specifically, when <code data-path-to-node=\"1\" data-index-in-node=\"19\" style=\"font-family: Google Sans Text, sans-serif !important; line-height: 1.15 !important; margin-top: 0px !important; margin-left: 0px !important; margin-right: 0px !important;\">use_variable_properties = true</code> in <code data-path-to-node=\"1\" data-index-in-node=\"53\" style=\"font-family: Google Sans Text, sans-serif !important; line-height: 1.15 !important; margin-top: 0px !important; margin-left: 0px !important; margin-right: 0px !important;\">Coolcat_2_NW_MLI_Network</code>, this model replaces the fixed-property <code data-path-to-node=\"1\" data-index-in-node=\"118\" style=\"font-family: Google Sans Text, sans-serif !important; line-height: 1.15 !important; margin-top: 0px !important; margin-left: 0px !important; margin-right: 0px !important;\">BodyRadiation</code> and <code data-path-to-node=\"1\" data-index-in-node=\"136\" style=\"font-family: Google Sans Text, sans-serif !important; line-height: 1.15 !important; margin-top: 0px !important; margin-left: 0px !important; margin-right: 0px !important;\">ThermalConductor</code> pair for each of the <span class=\"math-inline\" data-math=\"n - 1\" data-index-in-node=\"174\" style=\"font-family: Google Sans Text, sans-serif !important; line-height: 1.15 !important; margin-top: 0px !important; margin-left: 0px !important; margin-right: 0px !important;\">n - 1</span>&nbsp;inter-layer gaps and dynamically updates thermal properties at every simulation step based on the local gap temperature.</p>
      <p>
        The net heat flow is:
        <code>Q = G_cond(T_mean) * (T1 - T2) + Gr(T_mean) * sigma * (T1^4 - T2^4)</code>
      </p>
      <p>
        with <code>T_mean = (T1+T2)/2</code>, <code>eps(T)=a+bT+cT^2</code>,
        <code>Gr = A*eps/(2-eps)</code>, and <code>G_cond = (n_layers * dg_k*T_mean^dg_m) * A</code>.
      </p>
    </body></html>"));
end MLI_Gap_RadCond;
